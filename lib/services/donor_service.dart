import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DonorService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Email service URL - env override + platform aware fallback
  static String get _emailServiceUrl {
    final fromEnv = dotenv.maybeGet('EMAIL_SERVICE_URL');
    if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;

    if (kIsWeb) return 'http://localhost:3001';
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:3001'; // Android emulator
      // For physical devices, set your machine IP in .env:
      // EMAIL_SERVICE_URL=http://YOUR_COMPUTER_IP:3001
    } catch (_) {
      // Platform not available (e.g., web), fallback below
    }
    return 'http://localhost:3001'; // Desktop/iOS simulator
  }

  // Send email notification with enhanced debugging
  Future<void> _sendEmailNotification(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    try {
      final fullUrl = '$_emailServiceUrl/$endpoint';
      print('🚀 === EMAIL NOTIFICATION START ===');
      print('📧 Full URL: $fullUrl');
      print('📧 Endpoint: $endpoint');
      print('📧 Request data: ${jsonEncode(data)}');

      // First check if email service is reachable
      print('🔍 Checking email service health...');
      try {
        final healthResponse = await http
            .get(
              Uri.parse('$_emailServiceUrl/health'),
              headers: {'Content-Type': 'application/json'},
            )
            .timeout(
              Duration(seconds: 8),
              onTimeout: () {
                print('⏰ Health check timed out (non-blocking)');
                return http.Response('timeout', 599);
              },
            );
        print('🏥 Health check status: ${healthResponse.statusCode}');
        if (healthResponse.statusCode != 200) {
          print(
            '⚠️ Email service health not OK (${healthResponse.statusCode}) — continuing anyway',
          );
        }
      } catch (hcErr) {
        print('⚠️ Health check failed (non-blocking): $hcErr');
      }

      // Now send the actual email
      print('📤 Sending email request...');
      final response = await http
          .post(
            Uri.parse(fullUrl),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(data),
          )
          .timeout(
            Duration(seconds: 15),
            onTimeout: () {
              print('⏰ Email request timed out after 15 seconds');
              throw Exception('Email request timeout');
            },
          );

      print('📧 Response status: ${response.statusCode}');
      print('📧 Response headers: ${response.headers}');
      print('📧 Response body: ${response.body}');

      if (response.statusCode == 200) {
        print('✅ Email sent successfully!');
        final responseData = jsonDecode(response.body);
        print('✅ Email response: $responseData');
      } else {
        print('❌ Email failed with status ${response.statusCode}');
        print('❌ Error response: ${response.body}');
        throw Exception(
          'Email service returned ${response.statusCode}: ${response.body}',
        );
      }
      print('🏁 === EMAIL NOTIFICATION END ===');
    } catch (e) {
      print('🚨 === EMAIL ERROR ===');
      print('❌ Email error: $e');
      print('❌ Email service URL: $_emailServiceUrl/$endpoint');
      print('❌ Error type: ${e.runtimeType}');
      if (e is http.ClientException) {
        print('❌ Client Exception - Email service might be down');
        print('❌ Make sure your email service is running on $_emailServiceUrl');
      }
      print('⚠️ Continuing despite email error...');
      print('🚨 === EMAIL ERROR END ===');
      // Re-throw to let caller know about the error
      rethrow;
    }
  }

  // Register as a donor
  Future<void> registerDonor({
    required String userId,
    required String name,
    required String email,
    required String bloodGroup,
    required int age,
    required String cnicNumber,
    required String phoneNumber,
    required String gender,
    required String city,
    required String area,
    required double bloodAmount,
    required double price,
    required String availabilityDate,
    required String time,
  }) async {
    try {
      print('🚀 === REGISTER DONOR START ===');
      print('👤 Registering donor: $name ($email)');

      // Save to Firestore
      print('💾 Saving to Firestore...');
      await _firestore.collection('donors').doc(userId).set({
        'userId': userId,
        'name': name,
        'email': email,
        'bloodGroup': bloodGroup,
        'age': age,
        'cnicNumber': cnicNumber,
        'phoneNumber': phoneNumber,
        'gender': gender,
        'city': city,
        'area': area,
        'bloodAmount': bloodAmount,
        'price': price,
        'availabilityDate': availabilityDate,
        'time': time,
        'status': 'pending',
        'isAvailable': true,
        'registeredAt': FieldValue.serverTimestamp(),
      });
      print('✅ Firestore save completed');

      // Send confirmation email
      print('📧 Sending confirmation email...');
      try {
        await _sendEmailNotification('send-donor-registration', {
          'donorData': {
            'name': name,
            'email': email,
            'bloodGroup': bloodGroup,
            'age': age,
            'city': city,
            'availabilityDate': availabilityDate,
            'time': time,
          },
        });
        print('✅ Confirmation email sent');
      } catch (emailErr) {
        // Don't fail registration if email service is unavailable
        print(
          '⚠️ Email send failed, but donor registered successfully: $emailErr',
        );
      }
      print('🎉 === REGISTER DONOR SUCCESS ===');
    } catch (e) {
      print('🚨 === REGISTER DONOR ERROR ===');
      print('❌ Error in registerDonor: $e');
      rethrow;
    }
  }

  // Get all donors with filters
  Future<List<Map<String, dynamic>>> getDonors({
    String? bloodGroup,
    String? gender,
    String? city,
    bool isAdmin = false,
  }) async {
    try {
      Query query = _firestore.collection('donors');

      if (!isAdmin) {
        query = query.where('isAvailable', isEqualTo: true);
        query = query.where(
          'status',
          isEqualTo: 'approved',
        ); // Only show approved donors
      }

      if (bloodGroup != null && bloodGroup != 'All') {
        query = query.where('bloodGroup', isEqualTo: bloodGroup);
      }
      if (gender != null && gender != 'All') {
        query = query.where('gender', isEqualTo: gender);
      }
      if (city != null && city != 'All') {
        query = query.where('city', isEqualTo: city);
      }

      final QuerySnapshot snapshot = await query.get();
      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  // Get donor details by ID
  Future<Map<String, dynamic>?> getDonorById(String donorId) async {
    try {
      final DocumentSnapshot doc =
          await _firestore.collection('donors').doc(donorId).get();
      return doc.data() as Map<String, dynamic>?;
    } catch (e) {
      rethrow;
    }
  }

  // Update donor availability
  Future<void> updateDonorAvailability(String donorId, bool isAvailable) async {
    try {
      await _firestore.collection('donors').doc(donorId).update({
        'isAvailable': isAvailable,
      });
    } catch (e) {
      rethrow;
    }
  }

  // Update donor status (approve/reject) - FIXED VERSION
  Future<void> updateDonorStatus(String donorId, String status) async {
    try {
      print('🚀 === UPDATE DONOR STATUS START ===');
      print('🔄 Donor ID: $donorId');
      print('🔄 New Status: $status');
      print('🔄 Timestamp: ${DateTime.now().toIso8601String()}');

      // First, get the donor data before updating
      print('📋 Step 1: Fetching donor data from Firestore...');
      final donorDoc = await _firestore.collection('donors').doc(donorId).get();

      if (!donorDoc.exists) {
        print('❌ ERROR: Donor document not found for ID: $donorId');
        throw Exception('Donor not found');
      }

      final donorData = donorDoc.data() as Map<String, dynamic>;
      print('✅ Step 1 Complete: Donor data retrieved');
      print('👤 Donor Name: ${donorData['name']}');
      print('📧 Donor Email: ${donorData['email']}');
      print('🩸 Blood Group: ${donorData['bloodGroup']}');
      print('📊 Current Status: ${donorData['status']}');

      // Validate required fields
      if (donorData['name'] == null || donorData['email'] == null) {
        throw Exception('Donor data incomplete - missing name or email');
      }

      // Update the donor status in Firestore
      print('📋 Step 2: Updating donor status in Firestore...');
      await _firestore.collection('donors').doc(donorId).update({
        'status': status,
        'statusUpdatedAt': FieldValue.serverTimestamp(),
        'bloodReceived': false, // Add blood receipt confirmation
        'bloodReceivedAt': null,
      });
      print('✅ Step 2 Complete: Firestore updated successfully');

      // Send status update email
      print('📋 Step 3: Sending status update email...');
      print('📧 Recipient: ${donorData['email']}');
      print('📧 Status: $status');

      final emailData = {
        'donorData': {
          'name': donorData['name'],
          'email': donorData['email'],
          'bloodGroup': donorData['bloodGroup'],
        },
        'status': status,
      };

      print('📧 Email payload prepared: ${jsonEncode(emailData)}');

      // Try to send email with retry logic
      int retryCount = 0;
      const maxRetries = 3;

      while (retryCount < maxRetries) {
        try {
          await _sendEmailNotification('send-donor-status-update', emailData);
          print('✅ Step 3 Complete: Email notification sent successfully');
          break;
        } catch (emailError) {
          retryCount++;
          print('⚠️ Email attempt $retryCount failed: $emailError');

          if (retryCount >= maxRetries) {
            print(
              '❌ All email attempts failed. Status updated but email not sent.',
            );
            // Don't throw here - status update was successful
            break;
          } else {
            print('🔄 Retrying email in 2 seconds...');
            await Future.delayed(Duration(seconds: 2));
          }
        }
      }

      print('🎉 === UPDATE DONOR STATUS SUCCESS ===');
    } catch (e) {
      print('🚨 === UPDATE DONOR STATUS ERROR ===');
      print('❌ Error in updateDonorStatus: $e');
      print('❌ Error type: ${e.runtimeType}');
      print('❌ Stack trace: ${StackTrace.current}');
      print('🚨 === UPDATE DONOR STATUS ERROR END ===');
      rethrow;
    }
  }

  // Test email connection
  Future<bool> testEmailConnection() async {
    try {
      print('🧪 Testing email service connection...');
      print('🧪 URL: $_emailServiceUrl/health');

      final response = await http
          .get(
            Uri.parse('$_emailServiceUrl/health'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(Duration(seconds: 5));

      print('🧪 Health check response: ${response.statusCode}');
      print('🧪 Health check body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Email service is healthy: $data');
        return true;
      }
      return false;
    } catch (e) {
      print('❌ Email connection test failed: $e');
      return false;
    }
  }

  // Send test email
  Future<void> sendTestEmail(String email) async {
    try {
      print('🧪 Sending test email to: $email');
      await _sendEmailNotification('test-email', {'email': email});
    } catch (e) {
      print('❌ Test email failed: $e');
      rethrow;
    }
  }

  // Get donor requests for admin (includes all statuses)
  Future<List<Map<String, dynamic>>> getDonorRequests() async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('donors')
          .orderBy('registeredAt', descending: true)
          .get();
      
      return snapshot.docs
          .map((doc) => {
                ...doc.data() as Map<String, dynamic>,
                'id': doc.id,
              })
          .toList();
    } catch (e) {
      print('❌ Error fetching donor requests: $e');
      rethrow;
    }
  }

  // Confirm blood receipt by blood manager
  Future<void> confirmBloodReceipt(String donorId) async {
    try {
      print('🚀 === CONFIRM BLOOD RECEIPT START ===');
      print('🩸 Donor ID: $donorId');
      
      // Update donor record to confirm blood receipt
      await _firestore.collection('donors').doc(donorId).update({
        'bloodReceived': true,
        'bloodReceivedAt': FieldValue.serverTimestamp(),
      });
      
      print('✅ Blood receipt confirmed successfully');
      print('🎉 === CONFIRM BLOOD RECEIPT SUCCESS ===');
    } catch (e) {
      print('🚨 === CONFIRM BLOOD RECEIPT ERROR ===');
      print('❌ Error confirming blood receipt: $e');
      rethrow;
    }
  }
}
