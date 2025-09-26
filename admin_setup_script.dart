import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Admin Setup Script - Create Admin Users for Tabib HMS
/// 
/// This script helps create admin users in Firebase Auth and Firestore
/// Run this script to set up admin access for your application
class AdminSetupScript {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Create an admin user with email and password
  static Future<void> createAdminUser({
    required String email,
    required String password,
    required String fullName,
    String phoneNumber = '',
    String address = '',
  }) async {
    try {
      print('🔐 Creating admin user: $email');
      
      // Create user in Firebase Auth
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCredential.user?.uid;
      if (uid == null) {
        throw Exception('Failed to create user - no UID returned');
      }

      print('✅ Firebase Auth user created with UID: $uid');

      // Create admin profile in Firestore
      await _firestore.collection('users').doc(uid).set({
        'fullName': fullName,
        'email': email,
        'phoneNumber': phoneNumber,
        'address': address,
        'role': 'admin', // 🚨 IMPORTANT: Set role as 'admin'
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': 'admin_setup_script',
        'permissions': {
          'canAccessAdminPanel': true,
          'canManageUsers': true,
          'canViewReports': true,
          'canManageRevenue': true,
        }
      });

      print('✅ Admin profile created in Firestore');
      print('🎉 Admin user created successfully!');
      print('📧 Email: $email');
      print('🔑 Password: $password');
      print('👤 Role: admin');
      
    } catch (e) {
      print('❌ Error creating admin user: $e');
      rethrow;
    }
  }

  /// Update existing user to admin role
  static Future<void> makeUserAdmin(String uid) async {
    try {
      print('🔄 Converting user $uid to admin...');
      
      await _firestore.collection('users').doc(uid).update({
        'role': 'admin',
        'permissions': {
          'canAccessAdminPanel': true,
          'canManageUsers': true,
          'canViewReports': true,
          'canManageRevenue': true,
        },
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': 'admin_setup_script',
      });

      print('✅ User $uid is now an admin');
    } catch (e) {
      print('❌ Error updating user to admin: $e');
      rethrow;
    }
  }

  /// List all users and their roles
  static Future<void> listAllUsers() async {
    try {
      print('📋 Listing all users...');
      
      final snapshot = await _firestore.collection('users').get();
      
      if (snapshot.docs.isEmpty) {
        print('📭 No users found in database');
        return;
      }

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final role = data['role'] ?? 'user';
        final email = data['email'] ?? 'No email';
        final name = data['fullName'] ?? 'No name';
        
        String roleEmoji = role == 'admin' ? '👑' : 
                          role == 'doctor' ? '👨‍⚕️' : 
                          role == 'Pharmacologist' ? '💊' : '👤';
        
        print('$roleEmoji ${doc.id}: $name ($email) - Role: $role');
      }
    } catch (e) {
      print('❌ Error listing users: $e');
    }
  }

  /// Check if user exists and their role
  static Future<void> checkUserRole(String email) async {
    try {
      print('🔍 Checking role for email: $email');
      
      final snapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .get();
      
      if (snapshot.docs.isEmpty) {
        print('❌ No user found with email: $email');
        return;
      }

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final role = data['role'] ?? 'user';
        final name = data['fullName'] ?? 'No name';
        
        print('✅ User found:');
        print('   📧 Email: $email');
        print('   👤 Name: $name');
        print('   🏷️  Role: $role');
        print('   🆔 UID: ${doc.id}');
      }
    } catch (e) {
      print('❌ Error checking user role: $e');
    }
  }
}

/// Example usage and setup commands
void main() async {
  print('🚀 Tabib HMS Admin Setup Script');
  print('================================');
  
  // Initialize Firebase (you'll need to import your firebase_options.dart)
  // await Firebase.initializeApp();
  
  try {
    // Example 1: Create a new admin user
    await AdminSetupScript.createAdminUser(
      email: 'admin@tabib.com',
      password: 'Admin123!',
      fullName: 'System Administrator',
      phoneNumber: '+1234567890',
      address: 'Admin Office',
    );
    
    // Example 2: Create another admin user
    await AdminSetupScript.createAdminUser(
      email: 'superadmin@tabib.com', 
      password: 'SuperAdmin123!',
      fullName: 'Super Administrator',
    );
    
    // Example 3: List all users
    await AdminSetupScript.listAllUsers();
    
    // Example 4: Check specific user role
    await AdminSetupScript.checkUserRole('admin@tabib.com');
    
    print('🎉 Admin setup completed successfully!');
    
  } catch (e) {
    print('💥 Setup failed: $e');
  }
}

/// Quick Setup Instructions:
/// 
/// 1. **Run this script once** to create admin users
/// 2. **Use these credentials to login:**
///    - Email: admin@tabib.com
///    - Password: Admin123!
/// 
/// 3. **Alternative credentials:**
///    - Email: superadmin@tabib.com  
///    - Password: SuperAdmin123!
/// 
/// 4. **After running script:**
///    - Try logging in with admin credentials
///    - You should be redirected to admin panel
///    - The "Admin Access Required" error should be resolved
/// 
/// 5. **To make existing user admin:**
///    - Find their UID from Firebase Console
///    - Call: AdminSetupScript.makeUserAdmin('their_uid')
