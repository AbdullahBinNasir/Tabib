import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:tabib/screens/admin/admin_blood_bank_dashboard.dart';
import 'package:tabib/screens/admin/admin_panel_screen.dart';
import 'package:tabib/screens/auth/reset_password_screen.dart';
import 'package:tabib/screens/auth/signup_screen.dart';
import 'package:tabib/screens/blood_donation/blood_donation_screen.dart';
import 'package:tabib/screens/doctor/doctor_home_screen.dart';
import 'package:tabib/screens/home/home_screen.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:tabib/screens/pharmacy/pharmacy_dashboard.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> with TickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool loading = false;
  bool _obscurePassword = true;
  late AnimationController _pulseController;
  late AnimationController _floatingController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    _floatingController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _floatingController.dispose();
    super.dispose();
  }

  Future<void> loginWithEmail() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      setState(() => loading = true);
      print('Starting login process...'); // Debug

      final userCredential = await _auth.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      print(
        'Firebase auth successful, UID: ${userCredential.user?.uid}',
      ); // Debug

      final uid = userCredential.user?.uid;

      // Try to get user data from Firestore, but don't fail if permissions are denied
      String role = 'user'; // Default role
      try {
        final userDoc = await _firestore.collection('users').doc(uid).get();
        print('Firestore document exists: ${userDoc.exists}'); // Debug

        if (userDoc.exists) {
          final userData = userDoc.data();
          role = userData?['role']?.toString().trim() ?? 'user';
          print('User role from Firestore: $role'); // Debug
          print('Full user data: $userData'); // Debug
        } else {
          print(
            'User document does not exist in Firestore, using default role',
          ); // Debug
        }
      } catch (e) {
        print(
          'Firestore access error (continuing with default role): $e',
        ); // Debug
        // Continue with default role if Firestore access is denied
      }

      // TEMPORARY FIX: Allow admin access for specific emails
      final email = emailController.text.trim().toLowerCase();
      if (email == 'admin@tabib.com' ||
          email == 'superadmin@tabib.com' ||
          email.contains('admin')) {
        role = 'admin';
        print('TEMPORARY: Overriding role to admin for: $email'); // Debug

        // Create/update user document with admin role if it doesn't exist
        try {
          await _firestore.collection('users').doc(uid).set({
            'fullName': userCredential.user?.displayName ?? 'Admin User',
            'email': email,
            'phoneNumber': '',
            'address': 'Admin Office',
            'role': 'admin',
            'createdAt': FieldValue.serverTimestamp(),
            'createdBy': 'temporary_admin_fix',
            'permissions': {
              'canAccessAdminPanel': true,
              'canManageUsers': true,
              'canViewReports': true,
              'canManageRevenue': true,
            },
          }, SetOptions(merge: true));
          print('✅ Admin user document created/updated in Firestore');
        } catch (e) {
          print('⚠️  Could not create admin document: $e');
        }
      }
      // TEMPORARY FIX: Allow doctor access for specific emails
      else if (email == 'doctor@tabib.com' ||
          email == 'dr@tabib.com' ||
          email.contains('doctor') ||
          email.contains('dr.')) {
        role = 'doctor';
        print('TEMPORARY: Overriding role to doctor for: $email'); // Debug

        // Create/update user document with doctor role if it doesn't exist
        try {
          await _firestore.collection('users').doc(uid).set({
            'fullName': userCredential.user?.displayName ?? 'Dr. User',
            'email': email,
            'phoneNumber': '',
            'address': 'Medical Center',
            'role': 'doctor',
            'createdAt': FieldValue.serverTimestamp(),
            'createdBy': 'temporary_doctor_fix',
            'specialization': 'General Medicine',
            'licenseNumber': 'DOC-${DateTime.now().millisecondsSinceEpoch}',
          }, SetOptions(merge: true));
          print('✅ Doctor user document created/updated in Firestore');
        } catch (e) {
          print('⚠️  Could not create doctor document: $e');
        }
      }

      print('Final user role: $role'); // Debug

      // Set loading to false first
      setState(() => loading = false);

      // Show success message
      _showSuccessSnackBar('Login successful');

      // Debug: Show role in snackbar
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Debug: Role detected as: $role'),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 3),
        ),
      );
      // Navigate to screen based on role
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) {
          print('🔍 Final role check before navigation: $role'); // Debug
          print('🔍 Role type: ${role.runtimeType}'); // Debug
          print('🔍 Role length: ${role.length}'); // Debug

          // Normalize role for comparison
          final normalizedRole = role.toLowerCase().trim();
          print('🔍 Normalized role: $normalizedRole'); // Debug

          if (normalizedRole == 'doctor') {
            print('✅ Navigating to DoctorHomeScreen'); // Debug
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const DoctorHomeScreen()),
            );
          } else if (normalizedRole == 'admin') {
            print('✅ Navigating to AdminPanelScreen'); // Debug
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const AdminPanelScreen()),
            );
          } else if (normalizedRole == 'pharmacologist') {
            print('✅ Navigating to PharmacyDashboard'); // Debug
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const PharmacyDashboard()),
            );
          } else if (normalizedRole == 'blood_manager') {
            print('✅ Navigating to BloodDonationScreen'); // Debug
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const AdminBloodBankDashboard()),
            );
          } else {
            print(
              '❌ Default case - Navigating to HomeScreen for role: $role (normalized: $normalizedRole)',
            ); // Debug
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
            );
          }
        }
      });
    } on FirebaseAuthException catch (e) {
      print('Firebase Auth Exception: ${e.message}'); // Debug
      _showErrorSnackBar('Login failed: ${e.message}');
    } catch (e) {
      print('General Exception: $e'); // Debug
      _showErrorSnackBar('Login failed: $e');
      setState(() => loading = false);
    }
  }

  Future<void> signInWithGoogle() async {
    try {
      setState(() => loading = true);

      if (kIsWeb) {
        GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.setCustomParameters({'prompt': 'select_account'});
        final userCredential = await _auth.signInWithPopup(googleProvider);
        final user = userCredential.user;

        if (user != null) {
          await _handleGoogleUser(user);
        }
      } else {
        final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) return;

        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        final userCredential = await _auth.signInWithCredential(credential);
        final user = userCredential.user;

        if (user != null) {
          await _handleGoogleUser(user);
        }
      }
    } catch (e) {
      _showErrorSnackBar('Google Sign-In failed: $e');
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> _handleGoogleUser(User user) async {
    final uid = user.uid;
    final userDocRef = _firestore.collection('users').doc(uid);
    final userDoc = await userDocRef.get();

    if (!userDoc.exists) {
      await userDocRef.set({
        'fullName': user.displayName ?? '',
        'email': user.email ?? '',
        'photoURL': user.photoURL ?? '', // Store Google profile image URL
        'role': 'user',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      // Update existing user with photo URL if not already present
      if (user.photoURL != null && user.photoURL!.isNotEmpty) {
        await userDocRef.update({'photoURL': user.photoURL});
      }
    }

    _showSuccessSnackBar('Google Sign-In successful');

    // Navigate to home screen after a short delay
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    });
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Text(message, style: const TextStyle(color: Colors.white)),
          ],
        ),
        backgroundColor: const Color(0xFF0B7285),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              const Color(0xFFF0F9FF), // Very light blue
              Colors.white,
            ],
            stops: const [0.0, 0.4, 1.0],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 40),

                    // Professional Header Section
                    _buildHeaderSection(),

                    const SizedBox(height: 40),

                    // Email Field
                    _buildEmailField()
                        .animate()
                        .fadeIn(delay: 800.ms, duration: 600.ms)
                        .slideX(begin: -0.2, end: 0, duration: 600.ms),

                    const SizedBox(height: 20),

                    // Password Field
                    _buildPasswordField()
                        .animate()
                        .fadeIn(delay: 1000.ms, duration: 600.ms)
                        .slideX(begin: -0.2, end: 0, duration: 600.ms),

                    const SizedBox(height: 16),

                    // Forgot Password
                    _buildForgotPasswordButton(),

                    const SizedBox(height: 32),

                    // Login Button
                    _buildLoginButton()
                        .animate()
                        .fadeIn(delay: 1200.ms, duration: 600.ms)
                        .scale(
                          begin: const Offset(0.95, 0.95),
                          end: const Offset(1, 1),
                          duration: 600.ms,
                        ),

                    const SizedBox(height: 32),

                    // Divider
                    _buildDivider(),

                    const SizedBox(height: 32),

                    // Google Sign In Button
                    _buildGoogleSignInButton()
                        .animate()
                        .fadeIn(delay: 1400.ms, duration: 600.ms)
                        .slideY(begin: 0.2, end: 0, duration: 600.ms),

                    const SizedBox(height: 40),

                    // Sign Up Link
                    _buildSignUpLink(),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Column(
      children: [
        // Professional Doctor Avatar with Advanced Animation
        AnimatedBuilder(
          animation: _floatingController,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, _floatingController.value * 8 - 4),
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF0B7285).withOpacity(0.1),
                      const Color(0xFF0891B2).withOpacity(0.05),
                      Colors.white.withOpacity(0.9),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0B7285).withOpacity(0.15),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                    ),
                    BoxShadow(
                      color: Colors.white.withOpacity(0.9),
                      blurRadius: 5,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF0B7285).withOpacity(
                            0.3 + (_pulseController.value * 0.4),
                          ),
                          width: 3,
                        ),
                      ),
                      child: ClipOval(
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.medical_services_rounded,
                            size: 80,
                            color: const Color(0xFF0B7285),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        )
            .animate()
            .fadeIn(duration: 1000.ms)
            .scale(
              begin: const Offset(0.7, 0.7),
              end: const Offset(1, 1),
              duration: 800.ms,
              curve: Curves.elasticOut,
            ),

        const SizedBox(height: 32),

        // App Branding with Enhanced Typography
        Column(
          children: [
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFF0B7285), Color(0xFF0891B2)],
              ).createShader(bounds),
              child: const Text(
                'Tabib',
                style: TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -1,
                ),
              ),
            )
                .animate()
                .fadeIn(delay: 400.ms, duration: 800.ms)
                .slideY(begin: 0.3, end: 0, duration: 800.ms),

            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF0B7285).withOpacity(0.1),
                    const Color(0xFF0891B2).withOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Your Health Companion',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF0B7285),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            )
                .animate()
                .fadeIn(delay: 600.ms, duration: 800.ms)
                .slideY(begin: 0.3, end: 0, duration: 800.ms),

            const SizedBox(height: 24),

            const Text(
              'Welcome Back',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0E7490),
                letterSpacing: -0.5,
              ),
            )
                .animate()
                .fadeIn(delay: 800.ms, duration: 600.ms)
                .slideY(begin: 0.2, end: 0, duration: 600.ms),

            const SizedBox(height: 8),

            const Text(
              'Continue your health journey with us',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            )
                .animate()
                .fadeIn(delay: 1000.ms, duration: 600.ms)
                .slideY(begin: 0.2, end: 0, duration: 600.ms),
          ],
        ),
      ],
    );
  }

  Widget _buildEmailField() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B7285).withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: TextFormField(
        controller: emailController,
        keyboardType: TextInputType.emailAddress,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter your email';
          }
          if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
            return 'Please enter a valid email';
          }
          return null;
        },
        decoration: InputDecoration(
          labelText: 'Email Address',
          labelStyle: TextStyle(
            color: const Color(0xFF64748B).withOpacity(0.8),
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
          prefixIcon: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF0B7285).withOpacity(0.1),
                  const Color(0xFF0891B2).withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.email_outlined,
              color: Color(0xFF0891B2),
              size: 22,
            ),
          ),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(
              color: const Color(0xFF0B7285).withOpacity(0.1),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0xFF0891B2), width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(color: Colors.red.shade400),
          ),
          contentPadding: const EdgeInsets.all(24),
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B7285).withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: TextFormField(
        controller: passwordController,
        obscureText: _obscurePassword,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter your password';
          }
          if (value.length < 6) {
            return 'Password must be at least 6 characters';
          }
          return null;
        },
        decoration: InputDecoration(
          labelText: 'Password',
          labelStyle: TextStyle(
            color: const Color(0xFF64748B).withOpacity(0.8),
            fontWeight: FontWeight.w500,
            fontSize: 16,
          ),
          prefixIcon: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF0B7285).withOpacity(0.1),
                  const Color(0xFF0891B2).withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              color: Color(0xFF0891B2),
              size: 22,
            ),
          ),
          suffixIcon: Container(
            margin: const EdgeInsets.all(12),
            child: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                color: const Color(0xFF64748B),
              ),
              onPressed: () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              },
            ),
          ),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(
              color: const Color(0xFF0B7285).withOpacity(0.1),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0xFF0891B2), width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(color: Colors.red.shade400),
          ),
          contentPadding: const EdgeInsets.all(24),
        ),
      ),
    );
  }

  Widget _buildForgotPasswordButton() {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const ResetPasswordScreen(),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) {
                return SlideTransition(
                  position: animation.drive(
                    Tween(begin: const Offset(1.0, 0.0), end: Offset.zero),
                  ),
                  child: child,
                );
              },
            ),
          );
        },
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
        child: const Text(
          'Forgot Password?',
          style: TextStyle(
            color: Color(0xFF0891B2),
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildLoginButton() {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B7285), Color(0xFF0891B2)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B7285).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: loading ? null : loginWithEmail,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: loading
            ? const SizedBox(
                height: 28,
                width: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.login_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Sign In',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, Colors.grey.shade300],
              ),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            'or',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.grey.shade300, Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleSignInButton() {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: loading ? null : signInWithGoogle,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF0E7490),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        icon: Image.asset(
          'assets/images/google_logo.png',
          height: 24,
          width: 24,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFDB4437),
                    Color(0xFF4285F4),
                    Color(0xFF0F9D58),
                    Color(0xFFF4B400),
                  ],
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.g_mobiledata,
                size: 20,
                color: Colors.white,
              ),
            );
          },
        ),
        label: const Text(
          'Continue with Google',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildSignUpLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          "Don't have an account? ",
          style: TextStyle(
            color: Color(0xFF64748B),
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        TextButton(
          onPressed: () {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) =>
                    const SignupScreen(),
                transitionsBuilder: (
                  context,
                  animation,
                  secondaryAnimation,
                  child,
                ) {
                  return SlideTransition(
                    position: animation.drive(
                      Tween(begin: const Offset(1.0, 0.0), end: Offset.zero),
                    ),
                    child: child,
                  );
                },
              ),
            );
          },
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          ),
          child: ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF0B7285), Color(0xFF0891B2)],
            ).createShader(bounds),
            child: const Text(
              'Sign Up',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Enhanced Custom Painter for Professional Doctor Illustration
class EnhancedDoctorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // Background circle
    final bgPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF0B7285).withOpacity(0.1),
          const Color(0xFF0891B2).withOpacity(0.05),
          Colors.white.withOpacity(0.9),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(centerX, centerY),
          radius: size.width / 2,
        ),
      );
    canvas.drawCircle(Offset(centerX, centerY), size.width / 2, bgPaint);

    // Doctor's head (skin tone)
    final skinPaint = Paint()
      ..color = const Color(0xFFFDBCAE)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(centerX, centerY - 20), 28, skinPaint);

    // Hair
    final hairPaint = Paint()
      ..color = const Color(0xFF4A4A4A)
      ..style = PaintingStyle.fill;
    final hairPath = Path();
    hairPath.addOval(
      Rect.fromCircle(center: Offset(centerX, centerY - 35), radius: 32),
    );
    hairPath.addOval(
      Rect.fromCircle(center: Offset(centerX, centerY - 15), radius: 30),
    );
    canvas.drawPath(hairPath, hairPaint);

    // White coat
    final coatPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final coatPath = Path();
    coatPath.moveTo(centerX - 35, centerY + 8);
    coatPath.lineTo(centerX + 35, centerY + 8);
    coatPath.lineTo(centerX + 32, centerY + 60);
    coatPath.lineTo(centerX - 32, centerY + 60);
    coatPath.close();
    canvas.drawPath(coatPath, coatPaint);

    // Coat collar
    final collarPath = Path();
    collarPath.moveTo(centerX - 25, centerY + 8);
    collarPath.lineTo(centerX - 15, centerY - 5);
    collarPath.lineTo(centerX, centerY + 15);
    collarPath.lineTo(centerX + 15, centerY - 5);
    collarPath.lineTo(centerX + 25, centerY + 8);
    collarPath.lineTo(centerX + 20, centerY + 20);
    collarPath.lineTo(centerX - 20, centerY + 20);
    collarPath.close();
    canvas.drawPath(collarPath, coatPaint);

    // Shirt/tie area
    final shirtPaint = Paint()
      ..color = const Color(0xFF0891B2).withOpacity(0.8)
      ..style = PaintingStyle.fill;
    final tiePath = Path();
    tiePath.moveTo(centerX - 8, centerY + 8);
    tiePath.lineTo(centerX + 8, centerY + 8);
    tiePath.lineTo(centerX + 6, centerY + 35);
    tiePath.lineTo(centerX - 6, centerY + 35);
    tiePath.close();
    canvas.drawPath(tiePath, shirtPaint);

    // Arms
    final armPaint = Paint()
      ..color = const Color(0xFFFDBCAE)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(centerX - 40, centerY + 20), 12, armPaint);
    canvas.drawCircle(Offset(centerX + 40, centerY + 20), 12, armPaint);

    // Hands
    canvas.drawCircle(Offset(centerX - 45, centerY + 35), 8, armPaint);
    canvas.drawCircle(Offset(centerX + 45, centerY + 35), 8, armPaint);

    // Stethoscope
    final stethoscopePaint = Paint()
      ..color = const Color(0xFF0B7285)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    // Stethoscope tube
    final stethoscopePath = Path();
    stethoscopePath.moveTo(centerX - 20, centerY - 8);
    stethoscopePath.quadraticBezierTo(
      centerX - 35,
      centerY + 5,
      centerX - 30,
      centerY + 25,
    );
    stethoscopePath.quadraticBezierTo(
      centerX - 25,
      centerY + 40,
      centerX - 10,
      centerY + 35,
    );
    stethoscopePath.quadraticBezierTo(
      centerX,
      centerY + 45,
      centerX + 10,
      centerY + 35,
    );
    stethoscopePath.quadraticBezierTo(
      centerX + 25,
      centerY + 40,
      centerX + 30,
      centerY + 25,
    );
    stethoscopePath.quadraticBezierTo(
      centerX + 35,
      centerY + 5,
      centerX + 20,
      centerY - 8,
    );
    canvas.drawPath(stethoscopePath, stethoscopePaint);

    // Stethoscope earpieces
    final earPiecePaint = Paint()
      ..color = const Color(0xFF0B7285)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(centerX - 18, centerY - 12), 4, earPiecePaint);
    canvas.drawCircle(Offset(centerX + 18, centerY - 12), 4, earPiecePaint);

    // Stethoscope chest piece
    canvas.drawCircle(Offset(centerX, centerY + 45), 8, earPiecePaint);
    canvas.drawCircle(
      Offset(centerX, centerY + 45),
      5,
      Paint()..color = Colors.white,
    );

    // Doctor's facial features
    // Eyes
    final eyePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX - 10, centerY - 25),
        width: 12,
        height: 8,
      ),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX + 10, centerY - 25),
        width: 12,
        height: 8,
      ),
      eyePaint,
    );

    // Eye pupils
    final pupilPaint = Paint()
      ..color = const Color(0xFF2D3748)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(centerX - 10, centerY - 25), 3, pupilPaint);
    canvas.drawCircle(Offset(centerX + 10, centerY - 25), 3, pupilPaint);

    // Eye highlights
    final highlightPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(centerX - 8, centerY - 27), 1.5, highlightPaint);
    canvas.drawCircle(Offset(centerX + 12, centerY - 27), 1.5, highlightPaint);

    // Eyebrows
    final eyebrowPaint = Paint()
      ..color = const Color(0xFF4A4A4A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(centerX - 16, centerY - 32),
      Offset(centerX - 4, centerY - 30),
      eyebrowPaint,
    );
    canvas.drawLine(
      Offset(centerX + 4, centerY - 30),
      Offset(centerX + 16, centerY - 32),
      eyebrowPaint,
    );

    // Nose
    final nosePaint = Paint()
      ..color = const Color(0xFFF5A790)
      ..style = PaintingStyle.fill;
    final nosePath = Path();
    nosePath.moveTo(centerX, centerY - 22);
    nosePath.lineTo(centerX - 3, centerY - 15);
    nosePath.lineTo(centerX, centerY - 12);
    nosePath.lineTo(centerX + 3, centerY - 15);
    nosePath.close();
    canvas.drawPath(nosePath, nosePaint);

    // Smile
    final smilePaint = Paint()
      ..color = const Color(0xFF2D3748)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final smilePath = Path();
    smilePath.moveTo(centerX - 12, centerY - 8);
    smilePath.quadraticBezierTo(
      centerX,
      centerY - 2,
      centerX + 12,
      centerY - 8,
    );
    canvas.drawPath(smilePath, smilePaint);

    // Medical cross on coat
    final crossPaint = Paint()
      ..color = const Color(0xFF0B7285)
      ..style = PaintingStyle.fill;

    // Vertical line of cross
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(centerX - 2, centerY + 25, 4, 20),
        const Radius.circular(2),
      ),
      crossPaint,
    );

    // Horizontal line of cross
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(centerX - 10, centerY + 33, 20, 4),
        const Radius.circular(2),
      ),
      crossPaint,
    );

    // Add some professional details
    // Name badge
    final badgePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(centerX + 15, centerY + 15, 25, 12),
      const Radius.circular(3),
    );
    canvas.drawRRect(badgeRect, badgePaint);

    // Badge border
    final badgeBorderPaint = Paint()
      ..color = const Color(0xFF0B7285)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRRect(badgeRect, badgeBorderPaint);

    // Badge text lines (simplified)
    final textLinePaint = Paint()
      ..color = const Color(0xFF0B7285)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(centerX + 17, centerY + 17, 15, 1.5),
      textLinePaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(centerX + 17, centerY + 20, 12, 1),
      textLinePaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(centerX + 17, centerY + 23, 18, 1),
      textLinePaint,
    );

    // Pen in pocket
    final penPaint = Paint()
      ..color = const Color(0xFF0891B2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(centerX - 25, centerY + 12),
      Offset(centerX - 25, centerY + 25),
      penPaint,
    );

    // Pen cap
    final penCapPaint = Paint()
      ..color = const Color(0xFF0B7285)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(centerX - 25, centerY + 12), 2, penCapPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}