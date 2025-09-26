import 'package:cloud_firestore/cloud_firestore.dart';

class DoctorRevenueRecord {
  final String id;
  final String doctorId;
  final String doctorName;
  final String appointmentId;
  final double doctorFee;
  final double adminCommission; // Percentage of doctor fee that goes to admin
  final double adminShare; // Calculated amount for admin
  final double doctorEarnings; // Amount after admin commission
  final DateTime timestamp;
  final bool isPaidToDoctor;
  final bool isPaidToAdmin;
  final DateTime? paymentDate;

  DoctorRevenueRecord({
    required this.id,
    required this.doctorId,
    required this.doctorName,
    required this.appointmentId,
    required this.doctorFee,
    this.adminCommission = 20.0, // 20% default commission for doctors
    double? adminShare,
    double? doctorEarnings,
    DateTime? timestamp,
    this.isPaidToDoctor = false,
    this.isPaidToAdmin = false,
    this.paymentDate,
  }) : adminShare = adminShare ?? (doctorFee * adminCommission / 100),
       doctorEarnings =
           doctorEarnings ?? (doctorFee * (100 - adminCommission) / 100),
       timestamp = timestamp ?? DateTime.now();

  // Convert model to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'doctorId': doctorId,
      'doctorName': doctorName,
      'appointmentId': appointmentId,
      'doctorFee': doctorFee,
      'adminCommission': adminCommission,
      'adminShare': adminShare,
      'doctorEarnings': doctorEarnings,
      'timestamp': Timestamp.fromDate(timestamp),
      'isPaidToDoctor': isPaidToDoctor,
      'isPaidToAdmin': isPaidToAdmin,
      'paymentDate':
          paymentDate != null ? Timestamp.fromDate(paymentDate!) : null,
    };
  }

  // Create model from Firestore document
  factory DoctorRevenueRecord.fromJson(Map<String, dynamic> json, String id) {
    return DoctorRevenueRecord(
      id: id,
      doctorId: json['doctorId'] ?? '',
      doctorName: json['doctorName'] ?? '',
      appointmentId: json['appointmentId'] ?? '',
      doctorFee: (json['doctorFee'] ?? 0).toDouble(),
      adminCommission: (json['adminCommission'] ?? 0).toDouble(),
      adminShare: (json['adminShare'] ?? 0).toDouble(),
      doctorEarnings: (json['doctorEarnings'] ?? 0).toDouble(),
      timestamp: (json['timestamp'] as Timestamp).toDate(),
      isPaidToDoctor: json['isPaidToDoctor'] ?? false,
      isPaidToAdmin: json['isPaidToAdmin'] ?? false,
      paymentDate:
          json['paymentDate'] != null
              ? (json['paymentDate'] as Timestamp).toDate()
              : null,
    );
  }
}

class DoctorRevenueSummary {
  final double totalRevenue;
  final double totalAdminShare;
  final double totalDoctorEarnings;
  final Map<DateTime, double> dailyRevenue;
  final Map<DateTime, double> monthlyRevenue;

  DoctorRevenueSummary({
    required this.totalRevenue,
    required this.totalAdminShare,
    required this.totalDoctorEarnings,
    required this.dailyRevenue,
    required this.monthlyRevenue,
  });
}

