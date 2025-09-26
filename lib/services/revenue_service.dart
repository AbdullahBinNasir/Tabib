import 'dart:core';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tabib/models/revenue_model.dart';
import 'package:tabib/models/doctor_revenue_model.dart';
import 'package:flutter/material.dart';

class RevenueService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create a new revenue record when an order is completed
  Future<void> createRevenueRecord({
    required String pharmacyId,
    required String orderId,
    required double amount,
    double adminCommission = 15.0, // Default 15% commission
  }) async {
    try {
      // Ensure pharmacy document exists
      await _ensurePharmacyExists(pharmacyId);

      final docRef = _firestore.collection('revenue').doc();
      final record = RevenueRecord(
        id: docRef.id,
        pharmacyId: pharmacyId,
        orderId: orderId,
        amount: amount,
        adminCommission: adminCommission,
      );

      await docRef.set(record.toJson());

      // Update pharmacy's total revenue (both total and admin's share)
      await _updatePharmacyRevenue(
        pharmacyId,
        record.amount,
        record.adminShare,
      );

      // Update admin's total revenue
      await _updateAdminRevenue(record.adminShare);
    } catch (e) {
      throw Exception('Failed to create revenue record: $e');
    }
  }

  Future<RevenueSummary> getPharmacyRevenueSummary(
    String pharmacyId, {
    DateTimeRange? dateRange,
  }) async {
    try {
      // Query only by pharmacyId to avoid composite index requirement
      Query query = _firestore
          .collection('revenue')
          .where('pharmacyId', isEqualTo: pharmacyId);

      final snapshot = await query.get();

      double totalRevenue = 0;
      double totalAdminShare = 0;
      final dailyRevenue = <DateTime, double>{};
      final monthlyRevenue = <DateTime, double>{};

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final record = RevenueRecord.fromJson(data, doc.id);

        // Client-side date filtering if dateRange is provided
        if (dateRange != null) {
          final recordDate = record.timestamp;
          if (recordDate.isBefore(dateRange.start) ||
              recordDate.isAfter(dateRange.end)) {
            continue; // Skip records outside date range
          }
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
        final month = DateTime(record.timestamp.year, record.timestamp.month);
        monthlyRevenue[month] = (monthlyRevenue[month] ?? 0) + record.amount;
      }

      return RevenueSummary(
        totalRevenue: totalRevenue,
        totalAdminShare: totalAdminShare,
        totalPharmacyEarnings: totalRevenue - totalAdminShare,
        dailyRevenue: dailyRevenue,
        monthlyRevenue: monthlyRevenue,
      );
    } catch (e) {
      throw Exception('Failed to get revenue summary: $e');
    }
  }

  // Get admin's total revenue from all pharmacies
  Future<Map<String, dynamic>> getAdminRevenueSummary() async {
    try {
      final snapshot =
          await _firestore.collection('admin_revenue').doc('total').get();

      if (!snapshot.exists) {
        return {'totalRevenue': 0.0, 'totalPaid': 0.0, 'pendingAmount': 0.0};
      }

      final data = snapshot.data()!;
      return {
        'totalRevenue': (data['totalRevenue'] ?? 0).toDouble(),
        'totalPaid': (data['totalPaid'] ?? 0).toDouble(),
        'pendingAmount': (data['pendingAmount'] ?? 0).toDouble(),
      };
    } catch (e) {
      throw Exception('Failed to get admin revenue summary: $e');
    }
  }

  // Mark admin's share as paid
  Future<void> markAsPaidToAdmin(String revenueId, String pharmacyId) async {
    final batch = _firestore.batch();
    final revenueRef = _firestore.collection('revenue').doc(revenueId);

    // Get the revenue record
    final doc = await revenueRef.get();
    if (!doc.exists) throw Exception('Revenue record not found');

    final record = RevenueRecord.fromJson(doc.data()!, doc.id);

    // Update the revenue record
    batch.update(revenueRef, {
      'isPaidToAdmin': true,
      'paymentDate': FieldValue.serverTimestamp(),
    });

    // Update admin's total paid amount
    final adminRef = _firestore.collection('admin_revenue').doc('total');
    batch.set(adminRef, {
      'totalPaid': FieldValue.increment(record.adminShare),
      'pendingAmount': FieldValue.increment(-record.adminShare),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Update pharmacy's paid amount
    final pharmacyRef = _firestore.collection('pharmacies').doc(pharmacyId);
    batch.update(pharmacyRef, {
      'revenue.paidToAdmin': FieldValue.increment(record.adminShare),
      'revenue.pendingAmount': FieldValue.increment(-record.adminShare),
    });

    await batch.commit();
  }

  // Ensure pharmacy document exists with proper structure
  Future<void> _ensurePharmacyExists(String pharmacyId) async {
    final docRef = _firestore.collection('pharmacies').doc(pharmacyId);
    final doc = await docRef.get();

    if (!doc.exists) {
      // Create pharmacy document if it doesn't exist
      await docRef.set({
        'name': 'Tabib Pharmacy', // Default name, can be updated later
        'revenue': {'total': 0.0, 'pendingAmount': 0.0, 'paidToAdmin': 0.0},
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // Helper methods
  Future<void> _updatePharmacyRevenue(
    String pharmacyId,
    double totalAmount,
    double adminShare,
  ) async {
    final docRef = _firestore.collection('pharmacies').doc(pharmacyId);

    await docRef.set({
      'revenue': {
        'total': FieldValue.increment(totalAmount),
        'pendingAmount': FieldValue.increment(
          adminShare,
        ), // Only admin share is pending
        'lastUpdated': FieldValue.serverTimestamp(),
      },
    }, SetOptions(merge: true));
  }

  Future<void> _updateAdminRevenue(double amount) async {
    final docRef = _firestore.collection('admin_revenue').doc('total');

    await docRef.set({
      'totalRevenue': FieldValue.increment(amount),
      'pendingAmount': FieldValue.increment(amount),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ========== DOCTOR REVENUE METHODS ==========

  // Create a new doctor revenue record when an appointment is completed
  Future<void> createDoctorRevenueRecord({
    required String doctorId,
    required String doctorName,
    required String appointmentId,
    required double doctorFee,
    double adminCommission = 20.0, // Default 20% commission for doctors
  }) async {
    try {
      // Ensure doctor document exists
      await _ensureDoctorExists(doctorId, doctorName);

      final docRef = _firestore.collection('doctor_revenue').doc();
      final record = DoctorRevenueRecord(
        id: docRef.id,
        doctorId: doctorId,
        doctorName: doctorName,
        appointmentId: appointmentId,
        doctorFee: doctorFee,
        adminCommission: adminCommission,
      );

      await docRef.set(record.toJson());

      // Update doctor's total revenue
      await _updateDoctorRevenue(
        doctorId,
        record.doctorEarnings,
        record.adminShare,
      );

      // Update admin's total revenue from doctors
      await _updateAdminRevenueFromDoctors(record.adminShare);
    } catch (e) {
      throw Exception('Failed to create doctor revenue record: $e');
    }
  }

  // Get doctor's revenue summary
  Future<DoctorRevenueSummary> getDoctorRevenueSummary(
    String doctorId, {
    DateTimeRange? dateRange,
  }) async {
    try {
      Query query = _firestore
          .collection('doctor_revenue')
          .where('doctorId', isEqualTo: doctorId);

      final snapshot = await query.get();

      double totalRevenue = 0;
      double totalAdminShare = 0;
      final dailyRevenue = <DateTime, double>{};
      final monthlyRevenue = <DateTime, double>{};

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final record = DoctorRevenueRecord.fromJson(data, doc.id);

        // Client-side date filtering if dateRange is provided
        if (dateRange != null) {
          final recordDate = record.timestamp;
          if (recordDate.isBefore(dateRange.start) ||
              recordDate.isAfter(dateRange.end)) {
            continue; // Skip records outside date range
          }
        }

        totalRevenue += record.doctorFee;
        totalAdminShare += record.adminShare;

        // Group by day
        final day = DateTime(
          record.timestamp.year,
          record.timestamp.month,
          record.timestamp.day,
        );
        dailyRevenue[day] = (dailyRevenue[day] ?? 0) + record.doctorFee;

        // Group by month
        final month = DateTime(record.timestamp.year, record.timestamp.month);
        monthlyRevenue[month] = (monthlyRevenue[month] ?? 0) + record.doctorFee;
      }

      return DoctorRevenueSummary(
        totalRevenue: totalRevenue,
        totalAdminShare: totalAdminShare,
        totalDoctorEarnings: totalRevenue - totalAdminShare,
        dailyRevenue: dailyRevenue,
        monthlyRevenue: monthlyRevenue,
      );
    } catch (e) {
      throw Exception('Failed to get doctor revenue summary: $e');
    }
  }

  // Get all doctors revenue summary for admin
  Future<Map<String, dynamic>> getAdminDoctorRevenueSummary() async {
    try {
      final snapshot =
          await _firestore
              .collection('admin_doctor_revenue')
              .doc('total')
              .get();

      if (!snapshot.exists) {
        return {'totalRevenue': 0.0, 'totalPaid': 0.0, 'pendingAmount': 0.0};
      }

      final data = snapshot.data()!;
      return {
        'totalRevenue': (data['totalRevenue'] ?? 0).toDouble(),
        'totalPaid': (data['totalPaid'] ?? 0).toDouble(),
        'pendingAmount': (data['pendingAmount'] ?? 0).toDouble(),
      };
    } catch (e) {
      throw Exception('Failed to get admin doctor revenue summary: $e');
    }
  }

  // Get list of doctors with their revenue data
  Future<List<Map<String, dynamic>>> getDoctorsRevenueList() async {
    try {
      final snapshot =
          await _firestore
              .collection('doctors')
              .where('revenue.total', isGreaterThan: 0)
              .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name'] ?? 'Unknown Doctor',
          'revenue': data['revenue'] ?? {},
        };
      }).toList();
    } catch (e) {
      throw Exception('Failed to get doctors revenue list: $e');
    }
  }

  // Mark doctor's admin share as paid
  Future<void> markDoctorRevenueAsPaidToAdmin(
    String revenueId,
    String doctorId,
  ) async {
    final batch = _firestore.batch();
    final revenueRef = _firestore.collection('doctor_revenue').doc(revenueId);

    // Get the revenue record
    final doc = await revenueRef.get();
    if (!doc.exists) throw Exception('Doctor revenue record not found');

    final record = DoctorRevenueRecord.fromJson(doc.data()!, doc.id);

    // Update the revenue record
    batch.update(revenueRef, {
      'isPaidToAdmin': true,
      'paymentDate': FieldValue.serverTimestamp(),
    });

    // Update admin's total paid amount from doctors
    final adminRef = _firestore.collection('admin_doctor_revenue').doc('total');
    batch.set(adminRef, {
      'totalPaid': FieldValue.increment(record.adminShare),
      'pendingAmount': FieldValue.increment(-record.adminShare),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Update doctor's paid amount
    final doctorRef = _firestore.collection('doctors').doc(doctorId);
    batch.update(doctorRef, {
      'revenue.paidToAdmin': FieldValue.increment(record.adminShare),
      'revenue.pendingAmount': FieldValue.increment(-record.adminShare),
    });

    await batch.commit();
  }

  // Ensure doctor document exists with proper structure
  Future<void> _ensureDoctorExists(String doctorId, String doctorName) async {
    final docRef = _firestore.collection('doctors').doc(doctorId);
    final doc = await docRef.get();

    if (!doc.exists) {
      // Create doctor document if it doesn't exist
      await docRef.set({
        'name': doctorName,
        'revenue': {'total': 0.0, 'pendingAmount': 0.0, 'paidToAdmin': 0.0},
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // Helper methods for doctor revenue
  Future<void> _updateDoctorRevenue(
    String doctorId,
    double doctorEarnings,
    double adminShare,
  ) async {
    final docRef = _firestore.collection('doctors').doc(doctorId);

    await docRef.set({
      'revenue': {
        'total': FieldValue.increment(doctorEarnings + adminShare),
        'pendingAmount': FieldValue.increment(
          adminShare,
        ), // Only admin share is pending
        'lastUpdated': FieldValue.serverTimestamp(),
      },
    }, SetOptions(merge: true));
  }

  Future<void> _updateAdminRevenueFromDoctors(double amount) async {
    final docRef = _firestore.collection('admin_doctor_revenue').doc('total');

    await docRef.set({
      'totalRevenue': FieldValue.increment(amount),
      'pendingAmount': FieldValue.increment(amount),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
