import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tabib/services/blood_inventory_service.dart';
import 'package:tabib/models/blood_inventory_model.dart';
import 'package:tabib/services/donor_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

class AdminBloodBankDashboard extends StatefulWidget {
  const AdminBloodBankDashboard({super.key});

  @override
  State<AdminBloodBankDashboard> createState() => _AdminBloodBankDashboardState();
}

class _AdminBloodBankDashboardState extends State<AdminBloodBankDashboard> {
  final BloodInventoryService _bloodService = BloodInventoryService();
  final DonorService _donorService = DonorService();
  final _dateFormat = DateFormat('MMM dd, yyyy');
  final _monthFormat = DateFormat('MMM yyyy');
  
  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );
  
  bool _isLoading = true;
  BloodInventory? _bloodInventory;
  BloodRevenueSummary? _revenueSummary;
  List<BloodTransaction> _recentTransactions = [];
  List<Map<String, dynamic>> _bloodRequests = [];
  List<Map<String, dynamic>> _donorRequests = [];
  List<String> _lowStockAlerts = [];
  
  StreamSubscription<DocumentSnapshot>? _inventorySubscription;
  StreamSubscription<QuerySnapshot>? _transactionsSubscription;
  StreamSubscription<QuerySnapshot>? _requestsSubscription;
  
  @override
  void initState() {
    super.initState();
    _loadData();
    _setupRealtimeListeners();
  }
  
  @override
  void dispose() {
    _inventorySubscription?.cancel();
    _transactionsSubscription?.cancel();
    _requestsSubscription?.cancel();
    super.dispose();
  }
  
  void _setupRealtimeListeners() {
    // Listen to blood inventory changes
    _inventorySubscription = FirebaseFirestore.instance
        .collection('blood_inventory')
        .doc('stock')
        .snapshots()
        .listen((snapshot) {
      if (mounted && snapshot.exists) {
        setState(() {
          _bloodInventory = BloodInventory.fromJson(snapshot.data()!);
          _lowStockAlerts = _getLowStockAlerts();
        });
      }
    });
    
    // Listen to blood transactions
    _transactionsSubscription = FirebaseFirestore.instance
        .collection('blood_transactions')
        .orderBy('timestamp', descending: true)
        .limit(20)
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        _recentTransactions = snapshot.docs.map((doc) {
          return BloodTransaction.fromJson(doc.data(), doc.id);
        }).toList();
        _loadRevenueData();
      }
    });
    
    // Listen to blood revenue collection for real-time updates
    FirebaseFirestore.instance
        .collection('blood_revenue')
        .doc('total')
        .snapshots()
        .listen((snapshot) {
      if (mounted && snapshot.exists) {
        _loadRevenueData(); // Refresh revenue data when blood_revenue collection changes
      }
    });
    
    // Listen to blood requests
    _requestsSubscription = FirebaseFirestore.instance
        .collection('blood_requests')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        _bloodRequests = snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();
        setState(() {});
        // Refresh revenue data when blood requests change (approvals affect revenue)
        _loadRevenueData();
      }
    });
  }
  
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      // Initialize blood inventory if not exists
      await _bloodService.initializeBloodInventory();
      
      // Load all data
      await Future.wait([
        _loadInventoryData(),
        _loadRevenueData(),
        _loadTransactionsData(),
        _loadRequestsData(),
        _loadDonorRequests(),
      ]);
      
      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading blood bank data: $e'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
  }
  
  Future<void> _loadInventoryData() async {
    _bloodInventory = await _bloodService.getBloodInventory();
    _lowStockAlerts = _getLowStockAlerts();
  }
  
  Future<void> _loadRevenueData() async {
    try {
      _revenueSummary = await _bloodService.getBloodRevenueSummary(
        startDate: _selectedDateRange.start,
        endDate: _selectedDateRange.end,
      );
      if (mounted) {
        setState(() {}); // Update UI with new revenue data
      }
    } catch (e) {
      print('Error loading revenue data: $e');
    }
  }
  
  Future<void> _loadTransactionsData() async {
    _recentTransactions = await _bloodService.getBloodTransactions(
      startDate: _selectedDateRange.start,
      endDate: _selectedDateRange.end,
    );
  }
  
  Future<void> _loadRequestsData() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('blood_requests')
        .orderBy('createdAt', descending: true)
        .get();
    
    _bloodRequests = snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList();
  }
  
  Future<void> _loadDonorRequests() async {
    _donorRequests = await _donorService.getDonorRequests();
  }
  
  List<String> _getLowStockAlerts() {
    if (_bloodInventory == null) return [];
    return _bloodInventory!.bloodGroups.entries
        .where((entry) => entry.value.available < 5.0)
        .map((entry) => entry.key)
        .toList();
  }
  
  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _selectedDateRange,
    );
    
    if (picked != null && picked != _selectedDateRange) {
      setState(() {
        _selectedDateRange = picked;
      });
      _loadRevenueData();
    }
  }
  
  Future<void> _approveBloodRequest(String requestId, Map<String, dynamic> requestData) async {
    try {
      final bloodGroup = requestData['bloodGroup'] as String;
      final amount = (requestData['amount'] as num).toDouble();
      final pricePerLiter = 200.0; // Default price per liter
      
      // Check availability
      final isAvailable = await _bloodService.checkBloodAvailability(bloodGroup, amount);
      
      if (!isAvailable) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Insufficient blood stock for $bloodGroup'),
            backgroundColor: Colors.red[300],
          ),
        );
        return;
      }
      
      // Remove blood from inventory and generate revenue
      await _bloodService.removeBloodFromInventory(
        bloodGroup: bloodGroup,
        amount: amount,
        requestId: requestId,
        pricePerLiter: pricePerLiter,
      );
      
      // Update request status
      await FirebaseFirestore.instance
          .collection('blood_requests')
          .doc(requestId)
          .update({'status': 'approved'});
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Blood request approved and stock updated!'),
            backgroundColor: Colors.green[300],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error approving blood request: $e'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
  }
  
  Future<void> _approveDonor(String donorId) async {
    try {
      // Update donor status to approved (but blood not yet received)
      await _donorService.updateDonorStatus(donorId, 'approved');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Donor approved! Please confirm blood receipt when blood is received.'),
            backgroundColor: Colors.green[300],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error approving donor: $e'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
  }
  
  Future<void> _confirmBloodReceipt(String donorId) async {
    try {
      // Confirm blood receipt
      await _donorService.confirmBloodReceipt(donorId);
      
      // Get donor data and add blood to inventory
      final donorData = await _donorService.getDonorById(donorId);
      if (donorData != null) {
        await _bloodService.addBloodToInventory(
          bloodGroup: donorData['bloodGroup'],
          amount: donorData['bloodAmount'].toDouble(),
          donorId: donorId,
          transactionId: donorId,
        );
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Blood receipt confirmed and inventory updated!'),
            backgroundColor: Colors.green[300],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error confirming blood receipt: $e'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
  }
  
  Future<void> _createTestBloodTransaction() async {
    try {
      // Create a test blood transaction to demonstrate revenue updates
      await FirebaseFirestore.instance.collection('blood_transactions').add({
        'type': 'request',
        'bloodGroup': 'O+',
        'amount': 2.0,
        'pricePerLiter': 200.0,
        'totalRevenue': 400.0,
        'timestamp': FieldValue.serverTimestamp(),
        'requestId': 'test_request_${DateTime.now().millisecondsSinceEpoch}',
      });
      
      // Update blood revenue total
      await FirebaseFirestore.instance.collection('blood_revenue').doc('total').set({
        'totalRevenue': FieldValue.increment(400.0),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Test blood transaction created! Revenue should update automatically.'),
            backgroundColor: Colors.green[300],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating test transaction: $e'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
  }
  
  
  Widget _buildInventoryCard() {
    if (_bloodInventory == null) {
      return Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Color(0xFF0B7285).withOpacity(0.1),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF0B7285), strokeWidth: 2),
        ),
      );
    }
    
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF0B7285).withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Blood Inventory',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              if (_lowStockAlerts.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.red[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${_lowStockAlerts.length} Low',
                    style: TextStyle(
                      color: Colors.red[700],
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
          
          SizedBox(height: 12),
          
          // Summary cards - More compact
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  'Available',
                  '${_bloodInventory!.totalBloodAvailable.toStringAsFixed(1)} L',
                  Color(0xFF10B981),
                  Icons.inventory,
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _buildSummaryCard(
                  'Reserved',
                  '${_bloodInventory!.totalBloodReserved.toStringAsFixed(1)} L',
                  Color(0xFFF59E0B),
                  Icons.schedule,
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _buildSummaryCard(
                  'Total Stock',
                  '${_bloodInventory!.totalBloodInStock.toStringAsFixed(1)} L',
                  Color(0xFF8B5CF6),
                  Icons.bloodtype,
                ),
              ),
            ],
          ),
          
          SizedBox(height: 16),
          
          // Blood groups grid - More compact
          SizedBox(
            height: 160, // Reduced height
            child: GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.0, // Square aspect ratio
              ),
              itemCount: BloodInventoryService.bloodGroups.length,
              itemBuilder: (context, index) {
                final bloodGroup = BloodInventoryService.bloodGroups[index];
                final stock = _bloodInventory!.bloodGroups[bloodGroup]!;
                final isLowStock = _lowStockAlerts.contains(bloodGroup);
                
                return Container(
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isLowStock ? Colors.red[50] : Colors.grey[50],
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isLowStock ? Colors.red[300]! : Colors.grey[300]!,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        bloodGroup,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isLowStock ? Colors.red[700] : Colors.grey[800],
                        ),
                      ),
                      SizedBox(height: 1),
                      Text(
                        '${stock.available.toStringAsFixed(1)} L',
                        style: TextStyle(
                          fontSize: 9,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSummaryCard(String title, String value, Color color, IconData icon) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 16),
          SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(
              fontSize: 10,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildRevenueCard() {
    if (_revenueSummary == null) {
      return Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Color(0xFF0B7285).withOpacity(0.1),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF0B7285), strokeWidth: 2),
        ),
      );
    }
    
    // Show default values if no revenue data
    final totalRevenue = _revenueSummary?.totalRevenue ?? 0.0;
    final totalBloodSold = _revenueSummary?.totalBloodSold ?? 0.0;
    
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF0B7285).withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Revenue Summary',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          
          SizedBox(height: 12),
          
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  'Total Revenue',
                  '\$${totalRevenue.toStringAsFixed(2)}',
                  Color(0xFF10B981),
                  Icons.attach_money,
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _buildSummaryCard(
                  'Blood Sold',
                  '${totalBloodSold.toStringAsFixed(1)} L',
                  Color(0xFF8B5CF6),
                  Icons.bloodtype,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildDonorCard(Map<String, dynamic> donor) {
    final status = donor['status'] ?? 'pending';
    final bloodReceived = donor['bloodReceived'] ?? false;
    final isApproved = status == 'approved' && !bloodReceived;
    
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF0B7285).withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                donor['name'] ?? 'Unknown',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isApproved ? Colors.orange[500] : _getStatusColor(status),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isApproved ? 'WAITING FOR BLOOD' : status.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          
          SizedBox(height: 12),
          
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoItem('Blood Group', donor['bloodGroup'] ?? 'Unknown'),
                    _buildInfoItem('Amount', '${donor['bloodAmount'] ?? 0} L'),
                  ],
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoItem('Phone', donor['phoneNumber'] ?? 'Not provided'),
                    _buildInfoItem('City', donor['city'] ?? 'Unknown'),
                  ],
                ),
              ),
            ],
          ),
          
          SizedBox(height: 12),
          
          if (isApproved)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _confirmBloodReceipt(donor['id']),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[500],
                      padding: EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      'Confirm Blood Received',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
  
  Widget _buildRequestCard(Map<String, dynamic> request) {
    final status = request['status'] ?? 'pending';
    final isPending = status == 'pending';
    
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF0B7285).withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                request['name'] ?? 'Unknown',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0E7490),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getStatusColor(status),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          
          SizedBox(height: 12),
          
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoItem('Blood Group', request['bloodGroup'] ?? 'Unknown'),
                    _buildInfoItem('Amount', '${request['amount'] ?? 0} L'),
                  ],
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoItem('Phone', request['phone'] ?? 'Not provided'),
                    _buildInfoItem('City', request['city'] ?? 'Unknown'),
                  ],
                ),
              ),
            ],
          ),
          
          SizedBox(height: 12),
          
          if (isPending)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _approveBloodRequest(request['id'], request),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[500],
                      padding: EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      'Approve',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('blood_requests')
                          .doc(request['id'])
                          .update({'status': 'rejected'});
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red[500],
                      padding: EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      'Reject',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
  
  Widget _buildInfoItem(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF0E7490),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
  
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green[500]!;
      case 'rejected':
        return Colors.red[500]!;
      case 'pending':
      default:
        return Colors.orange[500]!;
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFAFAFA),
      

appBar: AppBar(
  title: Text('Blood Bank Dashboard'),
  actions: [
    IconButton(
      icon: Icon(Icons.date_range, color: Color(0xFF0B7285)),
      onPressed: _selectDateRange,
    ),
    IconButton(
      icon: Icon(Icons.refresh, color: Color(0xFF0B7285)),
      onPressed: _loadData,
    ),
    IconButton(
      icon: Icon(Icons.add_chart, color: Color(0xFF0B7285)),
      onPressed: _createTestBloodTransaction,
    ),
    // 👇 yahan logout button add karo
    IconButton(
      icon: Icon(Icons.logout, color: Colors.red),
      onPressed: () async {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          Navigator.of(context)
              .pushNamedAndRemoveUntil('/login', (route) => false);
        }
      },
    ),
  ],
),

      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: Color(0xFF0B7285),
              ),
            )
          : SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date Range Display - More compact
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today, color: Color(0xFF0B7285), size: 18),
                        SizedBox(width: 8),
                        Text(
                          '${_dateFormat.format(_selectedDateRange.start)} - ${_dateFormat.format(_selectedDateRange.end)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                        Spacer(),
                        TextButton.icon(
                          onPressed: _selectDateRange,
                          icon: Icon(Icons.edit, size: 16, color: Color(0xFF0B7285)),
                          label: Text('Change', style: TextStyle(color: Color(0xFF0B7285), fontSize: 12)),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size(0, 0),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  SizedBox(height: 16),
                  
                  // Inventory Card
                  _buildInventoryCard(),
                  
                  SizedBox(height: 16),
                  
                  // Revenue Card
                  _buildRevenueCard(),
                  
                  SizedBox(height: 16),
                  
                  // Approved Donors (Waiting for Blood Receipt Confirmation)
                  Text(
                    'Approved Donors - Waiting for Blood Receipt',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                  
                  SizedBox(height: 8),
                  
                  _donorRequests.isEmpty
                      ? Container(
                          padding: EdgeInsets.all(40),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  size: 64,
                                  color: Color(0xFF64748B),
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'No approved donors waiting for confirmation',
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Column(
                          children: _donorRequests
                              .where((donor) => donor['status'] == 'approved' && (donor['bloodReceived'] != true))
                              .take(10)
                              .map((donor) => _buildDonorCard(donor))
                              .toList(),
                        ),
                  
                  SizedBox(height: 24),
                  
                  // Blood Requests
                  Text(
                    'Blood Requests',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0E7490),
                    ),
                  ),
                  
                  SizedBox(height: 16),
                  
                  _bloodRequests.isEmpty
                      ? Container(
                          padding: EdgeInsets.all(40),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  size: 64,
                                  color: Color(0xFF64748B),
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'No blood requests found',
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Column(
                          children: _bloodRequests.take(10).map((request) {
                            return _buildRequestCard(request);
                          }).toList(),
                        ),
                ],
              ),
            ),
    );
  }
}
