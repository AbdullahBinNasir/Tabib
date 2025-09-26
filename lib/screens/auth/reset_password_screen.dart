import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_input_field.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _resetEmailSent = false;

  // Color scheme constants
  static const Color primaryBlue = Color(0xFF0B7285);
  static const Color secondaryBlue = Color(0xFF0891B2);
  static const Color backgroundColor = Color(0xFFF8FFFE);
  static const Color headingTextColor = Color(0xFF0E7490);
  static const Color secondaryTextColor = Color(0xFF64748B);
  static const Color errorColor = Color(0xFFDC2626);

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleResetPassword() async {
    if (_formKey.currentState!.validate()) {
      final success = await context.read<AuthProvider>().resetPassword(
            _emailController.text.trim(),
          );

      if (success && mounted) {
        setState(() {
          _resetEmailSent = true;
        });
      }
    }
  }

  Widget _buildProfileIcon() {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        color: primaryBlue,
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background circles for decoration
          Positioned(
            top: 15,
            right: 20,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: backgroundColor.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            top: 25,
            left: 15,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: backgroundColor.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: 20,
            left: 25,
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: backgroundColor.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
            ),
          ),
          // Main profile icon
          Icon(
            Icons.person,
            size: 50,
            color: backgroundColor,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: headingTextColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Forgot Password?',
          style: TextStyle(
            color: headingTextColor,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),
                Center(
                  child: _buildProfileIcon(),
                ).animate().fadeIn().scale(),
                const SizedBox(height: 48),
                Text(
                  _resetEmailSent
                      ? 'Check Your Email'
                      : 'Enter the email address\nassociated with your account',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: headingTextColor,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn().slideY(begin: -0.2),
                const SizedBox(height: 16),
                Text(
                  _resetEmailSent
                      ? 'We have sent a password reset link to your email address. Please check your inbox and follow the instructions.'
                      : 'We will email you a link to reset\nyour password',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: secondaryTextColor,
                        height: 1.4,
                      ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn().slideY(
                      begin: -0.2,
                      delay: const Duration(milliseconds: 200),
                    ),
                const SizedBox(height: 48),
                if (!_resetEmailSent) ...[                  
                  CustomInputField(
                    label: '',
                    hint: 'Enter your email address',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your email';
                      }
                      if (!value.contains('@')) {
                        return 'Please enter a valid email';
                      }
                      return null;
                    },
                  ).animate().fadeIn().slideX(
                        begin: -0.2,
                        delay: const Duration(milliseconds: 400),
                      ),
                  const SizedBox(height: 32),
                  Consumer<AuthProvider>(
                    builder: (context, authProvider, _) {
                      if (authProvider.error != null) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: errorColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: errorColor.withOpacity(0.3)),
                            ),
                            child: Text(
                              authProvider.error!,
                              style: const TextStyle(color: errorColor),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: _handleResetPassword,
                      child: Consumer<AuthProvider>(
                        builder: (context, authProvider, child) {
                          return authProvider.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Send',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                );
                        },
                      ),
                    ),
                  ).animate().fadeIn().slideY(
                        begin: 0.2,
                        delay: const Duration(milliseconds: 600),
                      ),
                ] else ...[                  
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Back to Login',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ).animate().fadeIn().scale(
                        delay: const Duration(milliseconds: 400),
                      ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _resetEmailSent = false;
                        _emailController.clear();
                      });
                    },
                    child: Text(
                      'Try different email',
                      style: TextStyle(
                        color: secondaryBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ).animate().fadeIn().slideY(
                        begin: 0.2,
                        delay: const Duration(milliseconds: 600),
                      ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}