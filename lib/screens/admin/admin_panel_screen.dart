import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'create_user_screen.dart';
import '../../services/donor_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'admin_revenue_dashboard.dart';
import 'admin_blood_bank_dashboard.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _donorRequests = [];
  List<Map<String, dynamic>> _bloodRequests = [];
  bool _isLoading = true;
  bool _isLoadingBlood = true;
  final DonorService _donorService = DonorService();
  
  final Set<String> _processingDonors = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchDonorRequests();
    _fetchBloodRequests();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Color(0xFFF8FFFE),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text(
            'Logout',
            style: TextStyle(
              color: Color(0xFF0E7490),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to logout?',
            style: TextStyle(color: Color(0xFF64748B)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Provider.of<AuthProvider>(context, listen: false).logout();
                Navigator.of(context).pushReplacementNamed('/login');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF0B7285),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text('Logout', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _fetchDonorRequests() async {
    setState(() => _isLoading = true);
    try {
      _donorRequests = await _donorService.getDonors(isAdmin: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error fetching donor requests'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
    setState(() => _isLoading = false);
  }

  Future<void> _updateRequestStatus(String donorId, String status) async {
    if (_processingDonors.contains(donorId)) return;

    setState(() => _processingDonors.add(donorId));

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${status == 'approved' ? 'Approving' : 'Rejecting'} donor...'),
          backgroundColor: status == 'approved' ? Colors.green[300] : Colors.red[300],
        ),
      );

      await _donorService.updateDonorStatus(donorId, status);
      await _fetchDonorRequests();

      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'approved' 
                ? 'Donor approved successfully!' 
                : 'Donor rejected successfully!'
            ),
            backgroundColor: status == 'approved' ? Colors.green[300] : Colors.red[300],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating status'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    } finally {
      setState(() => _processingDonors.remove(donorId));
    }
  }

  Future<void> _fetchBloodRequests() async {
    setState(() => _isLoadingBlood = true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('blood_requests')
          .orderBy('createdAt', descending: true)
          .get();
      _bloodRequests = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error fetching blood requests'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
    setState(() => _isLoadingBlood = false);
  }

  Future<void> _updateBloodRequestStatus(String requestId, String status) async {
    try {
      await FirebaseFirestore.instance
          .collection('blood_requests')
          .doc(requestId)
          .update({'status': status});
      await _fetchBloodRequests();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Blood request $status'),
            backgroundColor: status == 'approved' ? Colors.green[300] : Colors.red[300],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating status'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
  }

  Widget _buildDonorCard(Map<String, dynamic> request) {
    final donorId = request['userId'];
    final status = request['status'] ?? 'pending';
    final isProcessing = _processingDonors.contains(donorId);

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(20),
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
          // Header with name and status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  request['name'] ?? 'Unknown',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0E7490),
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _getStatusColor(status),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          
          SizedBox(height: 16),
          
          // Key information in a grid
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoItem('Blood Group', request['bloodGroup'] ?? 'Unknown'),
                    _buildInfoItem('Age', '${request['age'] ?? 'Unknown'}'),
                    _buildInfoItem('City', request['city'] ?? 'Unknown'),
                  ],
                ),
              ),
              SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoItem('Phone', request['phoneNumber'] ?? 'Not provided'),
                    _buildInfoItem('Amount', '${request['bloodAmount'] ?? 'Unknown'} L'),
                    _buildInfoItem('Price', 'Rs. ${request['price'] ?? 0}'),
                  ],
                ),
              ),
            ],
          ),
          
          SizedBox(height: 16),
          
          // Action buttons
          if (status == 'pending') ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: isProcessing ? null : () => _updateRequestStatus(donorId, 'approved'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[500],
                      padding: EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      isProcessing ? 'Processing...' : 'Approve',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isProcessing ? null : () => _updateRequestStatus(donorId, 'rejected'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red[500],
                      padding: EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      isProcessing ? 'Processing...' : 'Reject',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _getStatusColor(status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status == 'approved' ? 'Approved' : 'Rejected',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _getStatusColor(status),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF0E7490),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBloodRequestCard(Map<String, dynamic> request) {
    final status = request['status'] ?? 'pending';
    
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(20),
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
              Expanded(
                child: Text(
                  request['name'] ?? 'Unknown',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0E7490),
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _getStatusColor(status),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          
          SizedBox(height: 16),
          
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoItem('Blood Group', request['bloodGroup'] ?? 'Unknown'),
                    _buildInfoItem('Amount', '${request['amount'] ?? 'Unknown'} L'),
                    _buildInfoItem('City', request['city'] ?? 'Unknown'),
                  ],
                ),
              ),
              SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoItem('Phone', request['phone'] ?? 'Not provided'),
                    _buildInfoItem('CNIC', request['cnic'] ?? 'Not provided'),
                    _buildInfoItem('Email', request['email'] ?? 'Not provided'),
                  ],
                ),
              ),
            ],
          ),
          
          SizedBox(height: 16),
          
          if (status == 'pending') ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _updateBloodRequestStatus(request['id'], 'approved'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[500],
                      padding: EdgeInsets.symmetric(vertical: 12),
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
                    onPressed: () => _updateBloodRequestStatus(request['id'], 'rejected'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red[500],
                      padding: EdgeInsets.symmetric(vertical: 12),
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
          ] else ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _getStatusColor(status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status == 'approved' ? 'Approved' : 'Rejected',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _getStatusColor(status),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 10,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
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
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: Color(0xFFF8FFFE),
      appBar: AppBar(
        title: Text(
          'Admin Panel',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Color(0xFF0B7285),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              _fetchDonorRequests();
              _fetchBloodRequests();
            },
          ),
          IconButton(
            icon: Icon(Icons.logout, color: Colors.white),
            onPressed: _showLogoutDialog,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Donor Requests'),
            Tab(text: 'Blood Requests'),
            Tab(text: 'Revenue'),
            Tab(text: 'Blood Bank'),
          ],
        ),
      ),
      body: authProvider.isAdmin
          ? TabBarView(
              controller: _tabController,
              children: [
                // Donor Requests Tab
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Donor Requests',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0E7490),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const CreateUserScreen()),
                              );
                            },
                            icon: Icon(Icons.add, color: Colors.white),
                            label: Text('Add User', style: TextStyle(color: Colors.white)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF0891B2),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],
                      ),
                      
                      SizedBox(height: 20),
                      
                      // Stats Row
                      Row(
                        children: [
                          _buildStatCard('Total', _donorRequests.length, Color(0xFF0B7285)),
                          SizedBox(width: 12),
                          _buildStatCard('Pending', _donorRequests.where((d) => (d['status'] ?? 'pending') == 'pending').length, Colors.orange[500]!),
                          SizedBox(width: 12),
                          _buildStatCard('Approved', _donorRequests.where((d) => d['status'] == 'approved').length, Colors.green[500]!),
                          SizedBox(width: 12),
                          _buildStatCard('Rejected', _donorRequests.where((d) => d['status'] == 'rejected').length, Colors.red[500]!),
                        ],
                      ),
                      
                      SizedBox(height: 24),
                      
                      Expanded(
                        child: _isLoading
                            ? Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF0B7285),
                                ),
                              )
                            : _donorRequests.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.inbox_outlined,
                                          size: 64,
                                          color: Color(0xFF64748B),
                                        ),
                                        SizedBox(height: 16),
                                        Text(
                                          'No donor requests found',
                                          style: TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : ListView.builder(
                                    itemCount: _donorRequests.length,
                                    itemBuilder: (context, index) {
                                      return _buildDonorCard(_donorRequests[index]);
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
                
                // Blood Requests Tab
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Blood Requests',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0E7490),
                        ),
                      ),
                      
                      SizedBox(height: 24),
                      
                      Expanded(
                        child: _isLoadingBlood
                            ? Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF0B7285),
                                ),
                              )
                            : _bloodRequests.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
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
                                  )
                                : ListView.builder(
                                    itemCount: _bloodRequests.length,
                                    itemBuilder: (context, index) {
                                      return _buildBloodRequestCard(_bloodRequests[index]);
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
                
                // Revenue Tab
                const AdminRevenueDashboard(),
                
                // Blood Bank Tab
                const AdminBloodBankDashboard(),
              ],
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.block,
                    size: 64,
                    color: Colors.red[400],
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Access Denied',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.red[600],
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Admin privileges required',
                    style: TextStyle(
                      fontSize: 16,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}