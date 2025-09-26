import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:tabib/models/revenue_model.dart';
import 'package:tabib/providers/auth_provider.dart';
import 'package:tabib/services/revenue_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'dart:math';

class RevenueDashboardScreen extends StatefulWidget {
  const RevenueDashboardScreen({super.key});

  @override
  State<RevenueDashboardScreen> createState() => _RevenueDashboardScreenState();
}

class _RevenueDashboardScreenState extends State<RevenueDashboardScreen> {
  final RevenueService _revenueService = RevenueService();
  final _dateFormat = DateFormat('MMM dd, yyyy');
  final _monthFormat = DateFormat('MMM yyyy');
  
  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );
  
  bool _isLoading = true;
  RevenueSummary? _revenueSummary;
  StreamSubscription<QuerySnapshot>? _revenueSubscription;
  
  @override
  void initState() {
    super.initState();
    _loadRevenueData();
    _setupRealtimeListeners();
  }
  
  @override
  void dispose() {
    _revenueSubscription?.cancel();
    super.dispose();
  }
  
  void _setupRealtimeListeners() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.uid;
    
    if (userId != null) {
      // Listen to revenue changes in real-time
      _revenueSubscription = FirebaseFirestore.instance
          .collection('revenue')
          .where('pharmacyId', isEqualTo: userId)
          .snapshots()
          .listen((snapshot) {
        if (mounted) {
          _processRevenueSnapshot(snapshot.docs);
        }
      });
    }
  }
  
  void _processRevenueSnapshot(List<QueryDocumentSnapshot> docs) {
    try {
      double totalRevenue = 0;
      double totalAdminShare = 0;
      final dailyRevenue = <DateTime, double>{};
      final monthlyRevenue = <DateTime, double>{};
      
      for (var doc in docs) {
        final data = doc.data() as Map<String, dynamic>;
        final record = RevenueRecord.fromJson(data, doc.id);
        
        // Client-side date filtering if dateRange is provided
        final recordDate = record.timestamp;
        if (recordDate.isBefore(_selectedDateRange.start) || recordDate.isAfter(_selectedDateRange.end)) {
          continue; // Skip records outside date range
        }
        
        totalRevenue += record.amount;
        totalAdminShare += record.adminShare;
        
        // Group by day
        final day = DateTime(
          record.timestamp.year,
          record.timestamp.month,
          record.timestamp.day,
        );
        dailyRevenue[day] = (dailyRevenue[day] ?? 0) + record.amount;
        
        // Group by month
        final month = DateTime(
          record.timestamp.year,
          record.timestamp.month,
        );
        monthlyRevenue[month] = (monthlyRevenue[month] ?? 0) + record.amount;
      }
      
      setState(() {
        _revenueSummary = RevenueSummary(
          totalRevenue: totalRevenue,
          totalAdminShare: totalAdminShare,
          totalPharmacyEarnings: totalRevenue - totalAdminShare,
          dailyRevenue: dailyRevenue,
          monthlyRevenue: monthlyRevenue,
        );
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error processing revenue data: $e')),
        );
      }
    }
  }
  
  Future<void> _loadRevenueData() async {
    setState(() => _isLoading = true);
    
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.uid;
      
      if (userId != null) {
        final summary = await _revenueService.getPharmacyRevenueSummary(
          userId,
          dateRange: _selectedDateRange,
        );
        
        setState(() {
          _revenueSummary = summary;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading revenue data: $e')),
        );
      }
    }
  }
  
  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
      initialDateRange: _selectedDateRange,
    );
    
    if (picked != null && picked != _selectedDateRange) {
      setState(() {
        _selectedDateRange = picked;
      });
      // Refresh the real-time listener with new date range
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.uid;
      if (userId != null && mounted) {
        // Get current snapshot and reprocess with new date range
        final snapshot = await FirebaseFirestore.instance
            .collection('revenue')
            .where('pharmacyId', isEqualTo: userId)
            .get();
        _processRevenueSnapshot(snapshot.docs);
      }
    }
  }
  
  Future<void> _createTestRevenueData() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.uid;
      
      if (userId == null) return;
      
      // Create test revenue records for the last 30 days with realistic up/down patterns
      final now = DateTime.now();
      final random = Random();
      
      // Base revenue with realistic daily variations
      final baseAmounts = [120, 85, 200, 150, 95, 180, 220, 110, 160, 140, 
                          75, 190, 210, 130, 170, 100, 230, 155, 185, 125,
                          90, 175, 205, 145, 165, 115, 195, 135, 180, 110];
      
      for (int i = 0; i < 30; i++) {
        final date = now.subtract(Duration(days: i));
        // Add some randomness to base amounts for more realistic variation
        final baseAmount = baseAmounts[i % baseAmounts.length].toDouble();
        final variation = (random.nextDouble() - 0.5) * 40; // ±20 variation
        final amount = (baseAmount + variation).clamp(50.0, 300.0);
        
        // Create multiple orders per day for more realistic data
        final ordersPerDay = random.nextInt(3) + 1; // 1-3 orders per day
        
        for (int j = 0; j < ordersPerDay; j++) {
          final orderAmount = amount / ordersPerDay + (random.nextDouble() - 0.5) * 20;
          
          await FirebaseFirestore.instance.collection('revenue').add({
            'pharmacyId': userId,
            'orderId': 'test_order_${date.millisecondsSinceEpoch}_$j',
            'amount': orderAmount.clamp(20.0, 200.0),
            'adminShare': (orderAmount * 0.15).clamp(3.0, 30.0),
            'timestamp': Timestamp.fromDate(date.add(Duration(hours: j * 4))), // Spread orders throughout day
            'isPaidToAdmin': false,
          });
        }
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Realistic revenue data created with up/down variations!'),
            backgroundColor: Colors.green[300],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating test data: $e'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
  }
  
  Future<void> _clearTestData() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.uid;
      
      if (userId == null) return;
      
      // Delete all test revenue records
      final testRecords = await FirebaseFirestore.instance
          .collection('revenue')
          .where('pharmacyId', isEqualTo: userId)
          .where('orderId', isGreaterThan: 'test_order_')
          .get();
      
      for (var doc in testRecords.docs) {
        await doc.reference.delete();
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Test data cleared! Charts will show only real order data.'),
            backgroundColor: Colors.orange[300],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error clearing test data: $e'),
            backgroundColor: Colors.red[300],
          ),
        );
      }
    }
  }
  
  
  Widget _buildStatCard(String title, String value, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildRevenueChart() {
    if (_revenueSummary == null) return const SizedBox.shrink();
    
    final dailyData = _revenueSummary!.dailyRevenue.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    
    if (dailyData.isEmpty) {
      return Container(
        height: 300,
        padding: const EdgeInsets.all(16),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.trending_up,
                  size: 64,
                  color: Colors.grey[400],
                ),
                SizedBox(height: 16),
                Text(
                  'No revenue data available for the selected period',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8),
                Text(
                  'Orders will appear here once delivered',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }
    
    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Daily Revenue',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: LineChart(
                  LineChartData(
                    lineTouchData: LineTouchData(
                      enabled: true,
                      touchTooltipData: LineTouchTooltipData(
                        tooltipRoundedRadius: 8,
                        tooltipPadding: EdgeInsets.all(8),
                        getTooltipItems: (touchedSpots) {
                          return touchedSpots.map((touchedSpot) {
                            final index = touchedSpot.x.toInt();
                            if (index >= 0 && index < dailyData.length) {
                              final date = dailyData[index].key;
                              final value = dailyData[index].value;
                              return LineTooltipItem(
                                '\$${value.toStringAsFixed(2)}\n${DateFormat('MMM dd').format(date)}',
                                TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              );
                            }
                            return null;
                          }).toList();
                        },
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: true,
                      horizontalInterval: dailyData.map((e) => e.value).reduce((a, b) => a > b ? a : b) / 5,
                      verticalInterval: 1,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color: Colors.grey[200]!,
                          strokeWidth: 1,
                        );
                      },
                      getDrawingVerticalLine: (value) {
                        return FlLine(
                          color: Colors.grey[200]!,
                          strokeWidth: 1,
                        );
                      },
                    ),
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            if (value >= 0 && value < dailyData.length) {
                              final date = dailyData[value.toInt()].key;
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  DateFormat('MMM dd').format(date),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              );
                            }
                            return const Text('');
                          },
                          reservedSize: 30,
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              '\$${value.toInt()}',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[600],
                              ),
                            );
                          },
                          reservedSize: 40,
                        ),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: Border.all(color: Colors.grey[300]!, width: 1),
                    ),
                    minX: 0,
                    maxX: dailyData.length > 1 ? (dailyData.length - 1).toDouble() : 1,
                    minY: 0,
                    maxY: dailyData.map((e) => e.value).reduce((a, b) => a > b ? a : b) * 1.3,
                    lineBarsData: [
                      LineChartBarData(
                        spots: dailyData.asMap().entries.map((entry) {
                          return FlSpot(
                            entry.key.toDouble(),
                            entry.value.value,
                          );
                        }).toList(),
                        isCurved: true,
                        color: const Color(0xFF0B7285),
                        barWidth: 3,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, percent, barData, index) {
                            return FlDotCirclePainter(
                              radius: 4,
                              color: Color(0xFF0B7285),
                              strokeWidth: 2,
                              strokeColor: Colors.white,
                            );
                          },
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFF0B7285).withValues(alpha: 0.3),
                              Color(0xFF0B7285).withValues(alpha: 0.1),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildMonthlyChart() {
    if (_revenueSummary == null) return const SizedBox.shrink();
    
    final monthlyData = _revenueSummary!.monthlyRevenue.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    
    if (monthlyData.isEmpty) {
      return Container(
        height: 300,
        padding: const EdgeInsets.all(16),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.bar_chart,
                  size: 64,
                  color: Colors.grey[400],
                ),
                SizedBox(height: 16),
                Text(
                  'No monthly revenue data available',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8),
                Text(
                  'Monthly trends will appear here',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }
    
    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Monthly Revenue',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: monthlyData.map((e) => e.value).reduce((a, b) => a > b ? a : b) * 1.3,
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        tooltipRoundedRadius: 8,
                        tooltipPadding: const EdgeInsets.all(8),
                        tooltipMargin: 8,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          return BarTooltipItem(
                            '\$${rod.toY.toStringAsFixed(2)}\n${_monthFormat.format(monthlyData[groupIndex].key)}',
                            const TextStyle(color: Colors.white),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            if (value >= 0 && value < monthlyData.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  _monthFormat.format(monthlyData[value.toInt()].key).split(' ')[0],
                                  style: const TextStyle(fontSize: 10),
                                ),
                              );
                            }
                            return const Text('');
                          },
                          reservedSize: 30,
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              '\$${value.toInt()}',
                              style: const TextStyle(fontSize: 10),
                            );
                          },
                          reservedSize: 40,
                        ),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    gridData: const FlGridData(show: false),
                    barGroups: monthlyData.asMap().entries.map((entry) {
                      return BarChartGroupData(
                        x: entry.key,
                        barRods: [
                          BarChartRodData(
                            toY: entry.value.value,
                            color: const Color(0xFF0B7285),
                            width: 20,
                            borderRadius: BorderRadius.circular(4),
                            backDrawRodData: BackgroundBarChartRodData(
                              show: true,
                              toY: monthlyData
                                  .map((e) => e.value)
                                  .reduce((a, b) => a > b ? a : b) *
                                  1.2,
                              color: Colors.grey[200],
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Revenue Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range),
            onPressed: () => _selectDateRange(context),
          ),
          IconButton(
            icon: const Icon(Icons.add_chart),
            onPressed: _createTestRevenueData,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _clearTestData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      '${_dateFormat.format(_selectedDateRange.start)} - ${_dateFormat.format(_selectedDateRange.end)}',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  if (_revenueSummary != null) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              'Total Revenue',
                              '\$${_revenueSummary!.totalRevenue.toStringAsFixed(2)}',
                              const Color(0xFF0B7285),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildStatCard(
                              'Your Earnings',
                              '\$${_revenueSummary!.totalPharmacyEarnings.toStringAsFixed(2)}',
                              Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              'Admin Share',
                              '\$${_revenueSummary!.totalAdminShare.toStringAsFixed(2)}',
                              Colors.orange,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildStatCard(
                              'Total Orders',
                              _revenueSummary!.dailyRevenue.length.toString(),
                              Colors.purple,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildRevenueChart(),
                    _buildMonthlyChart(),
                  ],
                ],
              ),
            ),
    );
  }
}
