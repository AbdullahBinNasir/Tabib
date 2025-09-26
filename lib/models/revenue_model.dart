import 'package:cloud_firestore/cloud_firestore.dart';

class RevenueRecord {
  final String id;
  final String pharmacyId;
  final String orderId;
  final double amount;
  final double adminCommission; // Percentage of amount that goes to admin
  final double adminShare; // Calculated amount for admin
  final double pharmacyEarnings; // Amount after admin commission
  final DateTime timestamp;
  final bool isPaidToAdmin;
  final DateTime? paymentDate;

  RevenueRecord({
    required this.id,
    required this.pharmacyId,
    required this.orderId,
    required this.amount,
    this.adminCommission = 0.15, // 15% default commission
    double? adminShare,
    double? pharmacyEarnings,
    DateTime? timestamp,
    this.isPaidToAdmin = false,
    this.paymentDate,
  })  : adminShare = adminShare ?? (amount * adminCommission / 100),
        pharmacyEarnings = pharmacyEarnings ?? (amount * (100 - adminCommission) / 100),
        timestamp = timestamp ?? DateTime.now();

  // Convert model to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'pharmacyId': pharmacyId,
      'orderId': orderId,
      'amount': amount,
      'adminCommission': adminCommission,
      'adminShare': adminShare,
      'pharmacyEarnings': pharmacyEarnings,
      'timestamp': Timestamp.fromDate(timestamp),
      'isPaidToAdmin': isPaidToAdmin,
      'paymentDate': paymentDate != null ? Timestamp.fromDate(paymentDate!) : null,
    };
  }

  // Create model from Firestore document
  factory RevenueRecord.fromJson(Map<String, dynamic> json, String id) {
    return RevenueRecord(
      id: id,
      pharmacyId: json['pharmacyId'] ?? '',
      orderId: json['orderId'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      adminCommission: (json['adminCommission'] ?? 0).toDouble(),
      adminShare: (json['adminShare'] ?? 0).toDouble(),
      pharmacyEarnings: (json['pharmacyEarnings'] ?? 0).toDouble(),
      timestamp: (json['timestamp'] as Timestamp).toDate(),
      isPaidToAdmin: json['isPaidToAdmin'] ?? false,
      paymentDate: json['paymentDate'] != null ? (json['paymentDate'] as Timestamp).toDate() : null,
    );
  }
}

class RevenueSummary {
  final double totalRevenue;
  final double totalAdminShare;
  final double totalPharmacyEarnings;
  final Map<DateTime, double> dailyRevenue;
  final Map<DateTime, double> monthlyRevenue;

  RevenueSummary({
    required this.totalRevenue,
    required this.totalAdminShare,
    required this.totalPharmacyEarnings,
    required this.dailyRevenue,
    required this.monthlyRevenue,
  });
}
