import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tabib/services/revenue_service.dart';
import 'package:tabib/models/revenue_model.dart';
import 'package:tabib/models/doctor_revenue_model.dart';
import 'dart:async';

class AdminRevenueDashboard extends StatefulWidget {
  const AdminRevenueDashboard({super.key});

  @override
  State<AdminRevenueDashboard> createState() => _AdminRevenueDashboardState();
}

class _AdminRevenueDashboardState extends State<AdminRevenueDashboard> {
  final RevenueService _revenueService = RevenueService();
  final _dateFormat = DateFormat('MMM dd, yyyy');

  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );

  bool _isLoading = true;
  Map<String, dynamic> _adminSummary = {};
  Map<String, dynamic> _adminDoctorSummary = {};
  List<Map<String, dynamic>> _pharmacyList = [];
  List<Map<String, dynamic>> _doctorList = [];
  List<RevenueRecord> _recentRevenue = [];
  List<DoctorRevenueRecord> _recentDoctorRevenue = [];
  StreamSubscription<QuerySnapshot>? _revenueSubscription;
  StreamSubscription<QuerySnapshot>? _pharmacySubscription;
  StreamSubscription<QuerySnapshot>? _doctorRevenueSubscription;
  StreamSubscription<QuerySnapshot>? _doctorSubscription;

  @override
  void initState() {
    super.initState();
    _loadAdminData();
    _setupRealtimeListeners();
  }

  @override
  void dispose() {
    _revenueSubscription?.cancel();
    _pharmacySubscription?.cancel();
    _doctorRevenueSubscription?.cancel();
    _doctorSubscription?.cancel();
    super.dispose();
  }

  void _setupRealtimeListeners() {
    // Listen to revenue changes in real-time
    _revenueSubscription = FirebaseFirestore.instance
        .collection('revenue')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            _recentRevenue =
                snapshot.docs.map((doc) {
                  return RevenueRecord.fromJson(doc.data(), doc.id);
                }).toList();
            _loadAdminData();
          }
        });

    // Listen to pharmacy revenue changes
    _pharmacySubscription = FirebaseFirestore.instance
        .collection('pharmacies')
        .where('revenue.total', isGreaterThan: 0)
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            _pharmacyList =
                snapshot.docs.map((doc) {
                  final data = doc.data();
                  return {
                    'id': doc.id,
                    'name': data['name'] ?? 'Unknown Pharmacy',
                    'revenue': data['revenue'] ?? {},
                  };
                }).toList();
            setState(() {});
          }
        });

    // Listen to doctor revenue changes in real-time
    _doctorRevenueSubscription = FirebaseFirestore.instance
        .collection('doctor_revenue')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            _recentDoctorRevenue =
                snapshot.docs.map((doc) {
                  return DoctorRevenueRecord.fromJson(doc.data(), doc.id);
                }).toList();
            _loadAdminData();
          }
        });

    // Listen to doctor revenue changes
    _doctorSubscription = FirebaseFirestore.instance
        .collection('doctors')
        .where('revenue.total', isGreaterThan: 0)
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            _doctorList =
                snapshot.docs.map((doc) {
                  final data = doc.data();
                  return {
                    'id': doc.id,
                    'name': data['name'] ?? 'Unknown Doctor',
                    'revenue': data['revenue'] ?? {},
                  };
                }).toList();
            setState(() {});
          }
        });
  }

  Future<void> _loadAdminData() async {
    setState(() => _isLoading = true);

    try {
      final summary = await _revenueService.getAdminRevenueSummary();
      final doctorSummary =
          await _revenueService.getAdminDoctorRevenueSummary();
      setState(() {
        _adminSummary = summary;
        _adminDoctorSummary = doctorSummary;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading admin data: $e');
      setState(() {
        _adminSummary = {
          'totalRevenue': 0.0,
          'totalPaid': 0.0,
          'pendingAmount': 0.0,
        };
        _adminDoctorSummary = {
          'totalRevenue': 0.0,
          'totalPaid': 0.0,
          'pendingAmount': 0.0,
        };
        _isLoading = false;
      });
    }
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
      _loadAdminData();
    }
  }

  Future<void> _markAsPaid(String revenueId, String pharmacyId) async {
    try {
      await _revenueService.markAsPaidToAdmin(revenueId, pharmacyId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment marked as paid successfully!'),
            backgroundColor: Colors.green[300],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error marking payment: $e'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
  }

  Future<void> _markDoctorRevenueAsPaid(
    String revenueId,
    String doctorId,
  ) async {
    try {
      await _revenueService.markDoctorRevenueAsPaidToAdmin(revenueId, doctorId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Doctor payment marked as paid successfully!'),
            backgroundColor: Colors.green[300],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error marking doctor payment: $e'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
  }

  Widget _buildRevenueCard(
    String title,
    double amount,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 16),
          SizedBox(height: 4),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 2),
          Text(title, style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
        ],
      ),
    );
  }

  Widget _buildPharmacyCard(Map<String, dynamic> pharmacy) {
    final revenue = pharmacy['revenue'] ?? {};
    final total = (revenue['total'] ?? 0).toDouble();
    final pending = (revenue['pendingAmount'] ?? 0).toDouble();
    final adminCommission = total * 0.15;

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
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
                pharmacy['name'] ?? 'Unknown Pharmacy',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: pending > 0 ? Colors.orange[500] : Colors.green[500],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  pending > 0 ? 'PENDING' : 'PAID',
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
                    _buildInfoItem(
                      'Total Revenue',
                      '\$${total.toStringAsFixed(2)}',
                    ),
                    _buildInfoItem(
                      'Admin Commission (15%)',
                      '\$${adminCommission.toStringAsFixed(2)}',
                    ),
                  ],
                ),
              ),
              SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoItem(
                      'Pending Payment',
                      '\$${pending.toStringAsFixed(2)}',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorCard(Map<String, dynamic> doctor) {
    final revenue = doctor['revenue'] ?? {};
    final total = (revenue['total'] ?? 0).toDouble();
    final pending = (revenue['pendingAmount'] ?? 0).toDouble();
    final adminCommission = total * 0.20; // 20% commission for doctors

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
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
              Row(
                children: [
                  Icon(
                    Icons.medical_services,
                    color: Colors.blue[600],
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    doctor['name'] ?? 'Unknown Doctor',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                ],
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: pending > 0 ? Colors.orange[500] : Colors.green[500],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  pending > 0 ? 'PENDING' : 'PAID',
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
                    _buildInfoItem(
                      'Total Revenue',
                      '\$${total.toStringAsFixed(2)}',
                    ),
                    _buildInfoItem(
                      'Admin Commission (20%)',
                      '\$${adminCommission.toStringAsFixed(2)}',
                    ),
                  ],
                ),
              ),
              SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoItem(
                      'Pending Payment',
                      '\$${pending.toStringAsFixed(2)}',
                    ),
                  ],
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
              color: Colors.grey[700],
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueChart() {
    if (_recentRevenue.isEmpty) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.bar_chart, size: 48, color: Color(0xFF64748B)),
              SizedBox(height: 16),
              Text(
                'No revenue data available',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    // Group revenue by day for the last 7 days
    final now = DateTime.now();
    final dailyRevenue = <DateTime, double>{};

    for (int i = 6; i >= 0; i--) {
      final date = DateTime(now.year, now.month, now.day - i);
      dailyRevenue[date] = 0.0;
    }

    for (final record in _recentRevenue) {
      final day = DateTime(
        record.timestamp.year,
        record.timestamp.month,
        record.timestamp.day,
      );
      if (dailyRevenue.containsKey(day)) {
        dailyRevenue[day] = dailyRevenue[day]! + record.adminShare;
      }
    }

    final maxRevenue =
        dailyRevenue.values.isNotEmpty
            ? dailyRevenue.values.reduce((a, b) => a > b ? a : b)
            : 100.0;

    return Container(
      height: 200,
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
          Text(
            'Daily Admin Commission (Last 7 Days)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 16),
          Expanded(
            child: BarChart(
              BarChartData(
                maxY: maxRevenue * 1.2,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '\$${value.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF64748B),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < dailyRevenue.keys.length) {
                          final date = dailyRevenue.keys.elementAt(index);
                          return Text(
                            DateFormat('MMM dd').format(date),
                            style: TextStyle(
                              fontSize: 10,
                              color: Color(0xFF64748B),
                            ),
                          );
                        }
                        return Text('');
                      },
                    ),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups:
                    dailyRevenue.entries.map((entry) {
                      final index = dailyRevenue.keys.toList().indexOf(
                        entry.key,
                      );
                      return BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: entry.value,
                            color: Color(0xFF8B5CF6),
                            width: 16,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      );
                    }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFAFAFA),
      appBar: AppBar(
        title: Text(
          'Admin Revenue Dashboard',
          style: TextStyle(
            color: Color(0xFF0E7490),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 2,
        shadowColor: Colors.grey.withOpacity(0.3),
        actions: [
          IconButton(
            icon: Icon(Icons.date_range, color: Color(0xFF0B7285)),
            onPressed: _selectDateRange,
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: Color(0xFF0B7285)),
            onPressed: _loadAdminData,
          ),
        ],
      ),
      body:
          _isLoading
              ? Center(
                child: CircularProgressIndicator(color: Color(0xFF0B7285)),
              )
              : SingleChildScrollView(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date Range Display - More compact
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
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
                          Icon(
                            Icons.calendar_today,
                            color: Color(0xFF0B7285),
                            size: 18,
                          ),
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
                            icon: Icon(
                              Icons.edit,
                              size: 16,
                              color: Color(0xFF0B7285),
                            ),
                            label: Text(
                              'Change',
                              style: TextStyle(
                                color: Color(0xFF0B7285),
                                fontSize: 12,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size(0, 0),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 16),

                    // Revenue Summary Cards
                    Row(
                      children: [
                        Expanded(
                          child: _buildRevenueCard(
                            'Pharmacy Revenue',
                            (_adminSummary['totalRevenue'] ?? 0).toDouble(),
                            Color(0xFF10B981),
                            Icons.local_pharmacy,
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: _buildRevenueCard(
                            'Doctor Revenue',
                            (_adminDoctorSummary['totalRevenue'] ?? 0)
                                .toDouble(),
                            Color(0xFF3B82F6),
                            Icons.medical_services,
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: _buildRevenueCard(
                            'Total Admin Commission',
                            ((_adminSummary['totalRevenue'] ?? 0) +
                                    (_adminDoctorSummary['totalRevenue'] ?? 0))
                                .toDouble(),
                            Color(0xFF8B5CF6),
                            Icons.account_balance_wallet,
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: _buildRevenueCard(
                            'Pending Payments',
                            ((_adminSummary['pendingAmount'] ?? 0) +
                                    (_adminDoctorSummary['pendingAmount'] ?? 0))
                                .toDouble(),
                            Color(0xFFF59E0B),
                            Icons.schedule,
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 16),

                    // Revenue Chart
                    _buildRevenueChart(),

                    SizedBox(height: 16),

                    // Pharmacy Performance
                    Text(
                      'Pharmacy Performance',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),

                    SizedBox(height: 16),

                    _pharmacyList.isEmpty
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
                                  Icons.local_pharmacy,
                                  size: 64,
                                  color: Color(0xFF64748B),
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'No pharmacy revenue data available',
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
                          children:
                              _pharmacyList.map((pharmacy) {
                                return _buildPharmacyCard(pharmacy);
                              }).toList(),
                        ),

                    SizedBox(height: 16),

                    // Doctor Performance
                    Text(
                      'Doctor Performance',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),

                    SizedBox(height: 16),

                    _doctorList.isEmpty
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
                                  Icons.medical_services,
                                  size: 64,
                                  color: Color(0xFF64748B),
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'No doctor revenue data available',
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
                          children:
                              _doctorList.map((doctor) {
                                return _buildDoctorCard(doctor);
                              }).toList(),
                        ),

                    SizedBox(height: 16),

                    // Recent Revenue Records
                    Text(
                      'Recent Revenue Records',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),

                    SizedBox(height: 16),

                    _recentRevenue.isEmpty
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
                                  Icons.receipt_long,
                                  size: 64,
                                  color: Color(0xFF64748B),
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'No recent revenue records',
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        : Container(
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
                          child: ListView.builder(
                            shrinkWrap: true,
                            physics: NeverScrollableScrollPhysics(),
                            itemCount: _recentRevenue.take(10).length,
                            itemBuilder: (context, index) {
                              final record = _recentRevenue[index];
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      record.isPaidToAdmin
                                          ? Colors.green[100]
                                          : Colors.orange[100],
                                  child: Icon(
                                    record.isPaidToAdmin
                                        ? Icons.check_circle
                                        : Icons.schedule,
                                    color:
                                        record.isPaidToAdmin
                                            ? Colors.green[600]
                                            : Colors.orange[600],
                                  ),
                                ),
                                title: Text(
                                  'Order #${record.orderId.substring(0, 8)}...',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0E7490),
                                  ),
                                ),
                                subtitle: Text(
                                  'Admin Commission: \$${record.adminShare.toStringAsFixed(2)}',
                                  style: TextStyle(color: Color(0xFF64748B)),
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '\$${record.amount.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0E7490),
                                      ),
                                    ),
                                    Text(
                                      _dateFormat.format(record.timestamp),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                                onTap:
                                    !record.isPaidToAdmin
                                        ? () => _markAsPaid(
                                          record.id,
                                          record.pharmacyId,
                                        )
                                        : null,
                              );
                            },
                          ),
                        ),

                    SizedBox(height: 16),

                    // Recent Doctor Revenue Records
                    Text(
                      'Recent Doctor Revenue Records',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),

                    SizedBox(height: 16),

                    _recentDoctorRevenue.isEmpty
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
                                  Icons.medical_services,
                                  size: 64,
                                  color: Color(0xFF64748B),
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'No recent doctor revenue records',
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        : Container(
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
                          child: ListView.builder(
                            shrinkWrap: true,
                            physics: NeverScrollableScrollPhysics(),
                            itemCount: _recentDoctorRevenue.take(10).length,
                            itemBuilder: (context, index) {
                              final record = _recentDoctorRevenue[index];
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      record.isPaidToAdmin
                                          ? Colors.green[100]
                                          : Colors.orange[100],
                                  child: Icon(
                                    record.isPaidToAdmin
                                        ? Icons.check_circle
                                        : Icons.schedule,
                                    color:
                                        record.isPaidToAdmin
                                            ? Colors.green[600]
                                            : Colors.orange[600],
                                  ),
                                ),
                                title: Text(
                                  'Dr. ${record.doctorName}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0E7490),
                                  ),
                                ),
                                subtitle: Text(
                                  'Admin Commission: \$${record.adminShare.toStringAsFixed(2)}',
                                  style: TextStyle(color: Color(0xFF64748B)),
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '\$${record.doctorFee.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0E7490),
                                      ),
                                    ),
                                    Text(
                                      _dateFormat.format(record.timestamp),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                                onTap:
                                    !record.isPaidToAdmin
                                        ? () => _markDoctorRevenueAsPaid(
                                          record.id,
                                          record.doctorId,
                                        )
                                        : null,
                              );
                            },
                          ),
                        ),
                  ],
                ),
              ),
    );
  }
}
