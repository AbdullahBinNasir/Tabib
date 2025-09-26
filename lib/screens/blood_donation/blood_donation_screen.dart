import 'package:flutter/material.dart';
import 'donor_form_screen.dart';
import 'blood_request_form_screen.dart';

class BloodDonationScreen extends StatefulWidget {
  const BloodDonationScreen({super.key});

  @override
  State<BloodDonationScreen> createState() => _BloodDonationScreenState();
}

class _BloodDonationScreenState extends State<BloodDonationScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _heartController;
  
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _heartAnimation;

  // Brand Colors
  static const Color primaryBlue = Color(0xFF0B7285);
  static const Color primaryBlueDark = Color(0xFF0891B2);
  static const Color backgroundColor = Color(0xFFF8FFFE);
  static const Color headingColor = Color(0xFF0E7490);
  static const Color secondaryTextColor = Color(0xFF64748B);

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  void _initAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic));

    _heartController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    _heartAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _heartController, curve: Curves.easeInOut),
    );

    _fadeController.forward();
    _slideController.forward();
    _heartController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _heartController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenHeight < 700;
    
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Blood Donation',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        backgroundColor: primaryBlue,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                backgroundColor,
                Colors.cyan.shade50.withOpacity(0.3),
                Colors.blue.shade50.withOpacity(0.2),
              ],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: screenHeight - MediaQuery.of(context).padding.top,
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.05, // 5% of screen width
                    vertical: isSmallScreen ? 16 : 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(isSmallScreen),
                      SizedBox(height: isSmallScreen ? 24 : 32),
                      SlideTransition(
                        position: _slideAnimation,
                        child: _buildOptionCards(screenWidth, isSmallScreen),
                      ),
                      SizedBox(height: isSmallScreen ? 16 : 24),
                      _buildFooterText(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isSmallScreen) {
    return Column(
      children: [
        SizedBox(height: isSmallScreen ? 16 : 24),
        
        // Animated Logo
        AnimatedBuilder(
          animation: _heartAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _heartAnimation.value,
              child: Container(
                width: isSmallScreen ? 70 : 90,
                height: isSmallScreen ? 70 : 90,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [primaryBlue, primaryBlueDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: primaryBlue.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.bloodtype,
                  color: Colors.white,
                  size: isSmallScreen ? 35 : 45,
                ),
              ),
            );
          },
        ),
        
        SizedBox(height: isSmallScreen ? 16 : 24),
        
        // Subtitle
        Text(
          'Save Lives with Tabib',
          style: TextStyle(
            fontSize: isSmallScreen ? 20 : 24,
            fontWeight: FontWeight.bold,
            color: headingColor,
          ),
          textAlign: TextAlign.center,
        ),
        
        SizedBox(height: isSmallScreen ? 8 : 12),
        
        Text(
          'Every drop counts in making a difference',
          style: TextStyle(
            fontSize: isSmallScreen ? 14 : 16,
            color: secondaryTextColor.withOpacity(0.8),
            fontWeight: FontWeight.w400,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildOptionCards(double screenWidth, bool isSmallScreen) {
    return Column(
      children: [
        _AnimatedOptionCard(
          title: 'Become a Donor',
          description: 'Register yourself as a blood donor and save lives',
          icon: Icons.favorite,
          gradient: const LinearGradient(
            colors: [primaryBlue, primaryBlueDark],
          ),
          delay: 200,
          screenWidth: screenWidth,
          isSmallScreen: isSmallScreen,
          onTap: () => _navigateTo(context, const DonorFormScreen()),
        ),
        
        SizedBox(height: isSmallScreen ? 12 : 16),
        
        // _AnimatedOptionCard(
        //   title: 'Find Donors',
        //   description: 'Search and connect with blood donors near you',
        //   icon: Icons.search,
        //   gradient: LinearGradient(
        //     colors: [Colors.teal.shade600, Colors.teal.shade700],
        //   ),
        //   delay: 400,
        //   screenWidth: screenWidth,
        //   isSmallScreen: isSmallScreen,
        //   onTap: () => _navigateTo(context, const DonorListScreen()),
        // ),
        
        SizedBox(height: isSmallScreen ? 12 : 16),
        
        _AnimatedOptionCard(
          title: 'Request Blood',
          description: 'Submit an urgent blood request to our network',
          icon: Icons.bloodtype,
          gradient: LinearGradient(
            colors: [Colors.red.shade600, Colors.red.shade700],
          ),
          delay: 600,
          screenWidth: screenWidth,
          isSmallScreen: isSmallScreen,
          onTap: () => _navigateTo(context, const BloodRequestFormScreen()),
        ),
      ],
    );
  }

  Widget _buildFooterText() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: primaryBlue.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: primaryBlue,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your contribution can save up to 3 lives. Join our community of heroes today!',
              style: TextStyle(
                color: headingColor,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateTo(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubic;
          
          var tween = Tween(begin: begin, end: end).chain(
            CurveTween(curve: curve),
          );
          
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }
}

class _AnimatedOptionCard extends StatefulWidget {
  final String title;
  final String description;
  final IconData icon;
  final Gradient gradient;
  final int delay;
  final double screenWidth;
  final bool isSmallScreen;
  final VoidCallback onTap;

  const _AnimatedOptionCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.gradient,
    required this.delay,
    required this.screenWidth,
    required this.isSmallScreen,
    required this.onTap,
  });

  @override
  State<_AnimatedOptionCard> createState() => _AnimatedOptionCardState();
}

class _AnimatedOptionCardState extends State<_AnimatedOptionCard>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _scaleController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.3, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeInOut,
    ));

    // Delayed animation start
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _slideController.forward();
    });
  }

  @override
  void dispose() {
    _slideController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
    _scaleController.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    _scaleController.reverse();
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
    _scaleController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: GestureDetector(
          onTapDown: _handleTapDown,
          onTapUp: _handleTapUp,
          onTapCancel: _handleTapCancel,
          onTap: widget.onTap,
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(
              minHeight: widget.isSmallScreen ? 100 : 120,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(widget.isSmallScreen ? 16 : 20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(_isPressed ? 0.15 : 0.08),
                  blurRadius: _isPressed ? 8 : 15,
                  offset: Offset(0, _isPressed ? 4 : 8),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(widget.isSmallScreen ? 16 : 20),
              child: Row(
                children: [
                  // Icon Container with Gradient
                  Container(
                    width: widget.isSmallScreen ? 60 : 70,
                    height: widget.isSmallScreen ? 60 : 70,
                    decoration: BoxDecoration(
                      gradient: widget.gradient,
                      borderRadius: BorderRadius.circular(widget.isSmallScreen ? 16 : 20),
                      boxShadow: [
                        BoxShadow(
                          color: widget.gradient.colors.first.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      widget.icon,
                      color: Colors.white,
                      size: widget.isSmallScreen ? 28 : 35,
                    ),
                  ),
                  
                  SizedBox(width: widget.isSmallScreen ? 16 : 20),
                  
                  // Text Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.title,
                          style: TextStyle(
                            fontSize: widget.isSmallScreen ? 18 : 20,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0E7490),
                          ),
                        ),
                        SizedBox(height: widget.isSmallScreen ? 4 : 6),
                        Text(
                          widget.description,
                          style: TextStyle(
                            fontSize: widget.isSmallScreen ? 14 : 15,
                            color: const Color(0xFF64748B),
                            fontWeight: FontWeight.w400,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Arrow Icon
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: widget.gradient.colors.first.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.arrow_forward_ios,
                      color: widget.gradient.colors.first,
                      size: widget.isSmallScreen ? 16 : 18,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Extension for responsive design
extension ResponsiveExtension on BuildContext {
  double get screenWidth => MediaQuery.of(this).size.width;
  double get screenHeight => MediaQuery.of(this).size.height;
  
  bool get isSmallScreen => screenHeight < 700;
  bool get isLargeScreen => screenWidth > 600;
  
  EdgeInsets get responsivePadding => EdgeInsets.symmetric(
    horizontal: screenWidth * 0.05,
    vertical: isSmallScreen ? 16 : 24,
  );
}