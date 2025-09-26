import 'package:flutter/material.dart';
// import 'package:tabib/screens/home/Profilescreen.dart';
import 'package:tabib/screens/home/userscreen.dart';
import 'package:tabib/screens/home/user_medicine_view.dart';
import 'package:tabib/screens/blood_donation/blood_donation_screen.dart';
import 'package:tabib/screens/home/lab_report_screen.dart';
import 'package:tabib/screens/home/AI Symptom Checker.dart';
import 'package:tabib/screens/patient/my_appointments_screen.dart';
import '../../core/theme/app_colors.dart';
import 'dart:math' as Math;
import 'dart:async';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _fabController;
  late Animation<double> _fabScale;

  final List<Widget> _screens = [
    const HomeContent(),
    const LabReportScreen(title: 'Lab Report Reader'),
    SymptomCheckerApp(),
    const userscreen(),
  ];

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _fabScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _fabController, curve: Curves.elasticOut),
    );
    _fabController.forward();
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.1, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: _screens[_selectedIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.surfaceColor.withOpacity(0.8),
              AppColors.surfaceColor,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, -10),
              spreadRadius: 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (index) {
              setState(() => _selectedIndex = index);
              _fabController.reset();
              _fabController.forward();
            },
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedItemColor: const Color(0xFF0891B2),
            unselectedItemColor: AppColors.textColor.withOpacity(0.5),
            selectedFontSize: 12,
            unselectedFontSize: 11,
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded),
                activeIcon: Icon(Icons.home),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.description_rounded),
                activeIcon: Icon(Icons.description),
                label: 'Lab Reports',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.medical_services_rounded),
                activeIcon: Icon(Icons.medical_services),
                label: 'Symptom Checker',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_rounded),
                activeIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _animationController;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _pulseAnimation;
  int _currentPage = 0;
  Timer? _autoScrollTimer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.95);
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic),
    ));
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    _animationController.forward();
    
    // Start auto-scroll timer
    _startAutoScroll();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    _animationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted) {
        final nextPage = (_currentPage + 1) % 3; // Assuming 3 banners
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
  }

  void _restartAutoScroll() {
    _stopAutoScroll();
    _startAutoScroll();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    
    final List<Map<String, String>> banners = [
      {
        'image': 'assets/images/banner1.png',
        'title': 'Health Solutions',
        'subtitle': 'Complete care',
        'gradient': '0xFF0B7285,0xFF0891B2'
      },
      {
        'image': 'assets/images/banner2.png',
        'title': 'Blood Donation',
        'subtitle': 'Save lives',
        'gradient': '0xFF0891B2,0xFF0E7490'
      },
      {
        'image': 'assets/images/banner3.png',
        'title': 'Expert Care',
        'subtitle': 'Professional assistance',
        'gradient': '0xFF0E7490,0xFF0B7285'
      },
    ];

    final List<Map<String, dynamic>> services = [
      {
        'icon': Icons.local_pharmacy_rounded,
        'title': 'Purchase Medicine',
        'subtitle': 'Order tablets, syrups, and more with fast delivery',
        'color': const Color(0xFF0891B2),
        'lightColor': const Color(0xFF0891B2).withOpacity(0.08),
        'badge': 'Popular',
        'onTap': () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const UserMedicineView()));
        },
      },
      {
        'icon': Icons.bloodtype_rounded,
        'title': 'Blood Donation',
        'subtitle': 'Donate or request blood easily and save lives',
        'color': const Color(0xFFE11D48),
        'lightColor': const Color(0xFFE11D48).withOpacity(0.08),
        'badge': 'Urgent',
        'onTap': () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const BloodDonationScreen()));
        },
      },
      {
        'icon': Icons.medical_services_rounded,
        'title': 'Book Doctor Appointment',
        'subtitle': 'Find and book doctors quickly with ease',
        'color': const Color(0xFF0E7490),
        'lightColor': const Color(0xFF0E7490).withOpacity(0.08),
        'badge': 'New',
        'onTap': () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const MyAppointmentsScreen()));
        },
      },
      // {
      //   'icon': Icons.monitor_heart_rounded,
      //   'title': 'Blood Sugar Checkup',
      //   'subtitle': 'Track and manage sugar levels effectively',
      //   'color': const Color(0xFF059669),
      //   'lightColor': const Color(0xFF059669).withOpacity(0.08),
      //   'badge': null,
      //   'onTap': () {
      //     // Add your navigation logic here
      //   },
      // },
    ];

    final List<Map<String, dynamic>> quickActions = [
      {
        'icon': Icons.local_pharmacy_rounded,
        'title': 'Medicine',
        'color': const Color(0xFF0891B2),
        'onTap': () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const UserMedicineView()));
        },
      },
      {
        'icon': Icons.bloodtype_rounded,
        'title': 'Blood Donation',
        'color': const Color(0xFFE11D48),
        'onTap': () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const BloodDonationScreen()));
        },
      },
      {
        'icon': Icons.video_call_rounded,
        'title': 'Video Consult',
        'color': const Color(0xFF0E7490),
        'onTap': () {
          // Add video consultation navigation
        },
      },
      {
        'icon': Icons.medical_services_rounded,
        'title': 'Doctor Appointment',
        'color': const Color(0xFF059669),
        'onTap': () {
           Navigator.push(context,
              MaterialPageRoute(builder: (_) => MyAppointmentsScreen()));
        },
      },
      {
        'icon': Icons.psychology_rounded,
        'title': 'Symptom Checker',
        'color': const Color(0xFF7C3AED),
        'onTap': () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => SymptomCheckerApp()));
        },
      },
      {
        'icon': Icons.description_rounded,
        'title': 'Lab Report Reader',
        'color': const Color(0xFFF59E0B),
        'onTap': () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const LabReportScreen(title: 'Lab Report Reader')));
        },
      },
    ];

    return SafeArea(
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [


              // Ultra Enhanced Image Carousel - MOVED UP
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 280,
                  child: Stack(
                    children: [
                      // Main Carousel
                      PageView.builder(
                        controller: _pageController,
                        itemCount: banners.length,
                        onPageChanged: (index) {
                          setState(() {
                            _currentPage = index;
                          });
                          // Restart auto-scroll timer when user manually changes page
                          _restartAutoScroll();
                        },
                        itemBuilder: (_, index) {
                          return AnimatedBuilder(
                            animation: _pageController,
                            builder: (context, child) {
                              double value = 1.0;
                              double opacity = 1.0;
                              double rotation = 0.0;
                              
                              if (_pageController.position.haveDimensions) {
                                value = _pageController.page! - index;
                                opacity = (1 - (value.abs() * 0.4)).clamp(0.6, 1.0);
                                rotation = value * 0.1;
                                value = (1 - (value.abs() * 0.2)).clamp(0.8, 1.0);
                              }
                              
                              return Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()
                                  ..setEntry(3, 2, 0.001)
                                  ..rotateY(rotation)
                                  ..scale(value),
                                child: Opacity(
                                  opacity: opacity,
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(32),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF0891B2).withOpacity(0.3),
                                          blurRadius: 30,
                                          offset: const Offset(0, 20),
                                          spreadRadius: -10,
                                        ),
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 10,
                                          offset: const Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(32),
                                      child: Stack(
                                        children: [
                                          // Background Image - Now Larger
                                          Positioned.fill(
                                            child: Container(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [
                                                    const Color(0xFF0B7285),
                                                    const Color(0xFF0891B2),
                                                    const Color(0xFF0E7490),
                                                  ],
                                                ),
                                              ),
                                              child: Image.asset(
                                                banners[index]['image']!,
                                                fit: BoxFit.cover,
                                                alignment: Alignment.center,
                                                width: double.infinity,
                                                height: double.infinity,
                                                errorBuilder: (context, error, stackTrace) {
                                                  return Container(
                                                    decoration: BoxDecoration(
                                                      gradient: LinearGradient(
                                                        begin: Alignment.topLeft,
                                                        end: Alignment.bottomRight,
                                                        colors: [
                                                          const Color(0xFF0B7285),
                                                          const Color(0xFF0891B2),
                                                        ],
                                                      ),
                                                    ),
                                                    child: Stack(
                                                      children: [
                                                        CustomPaint(
                                                          size: Size.infinite,
                                                          painter: MedicalPatternPainter(),
                                                        ),
                                                        // Large medical icon as focal point
                                                        Center(
                                                          child: Container(
                                                            padding: const EdgeInsets.all(40),
                                                            decoration: BoxDecoration(
                                                              color: Colors.white.withOpacity(0.15),
                                                              shape: BoxShape.circle,
                                                            ),
                                                            child: Icon(
                                                              index == 0 ? Icons.health_and_safety_rounded :
                                                              index == 1 ? Icons.bloodtype_rounded :
                                                              Icons.medical_services_rounded,
                                                              color: Colors.white.withOpacity(0.8),
                                                              size: 60,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                          ),
                                          
                                          // Subtle gradient overlay for text readability
                                          Positioned.fill(
                                            child: Container(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    Colors.transparent,
                                                    Colors.black.withOpacity(0.2),
                                                    Colors.black.withOpacity(0.5),
                                                  ],
                                                  stops: const [0.0, 0.6, 1.0],
                                                ),
                                              ),
                                            ),
                                          ),
                                          
                                          // Floating Elements Animation - Smaller and subtle
                                          ...List.generate(3, (i) {
                                            return AnimatedBuilder(
                                              animation: _pulseController,
                                              builder: (context, child) {
                                                return Positioned(
                                                  top: 30 + (i * 25) + (_pulseAnimation.value * 8),
                                                  right: 15 + (i * 12),
                                                  child: Transform.rotate(
                                                    angle: _pulseController.value * 1.5,
                                                    child: Container(
                                                      width: 6 + (i * 2),
                                                      height: 6 + (i * 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.white.withOpacity(0.2 - (i * 0.05)),
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                            );
                                          }),
                                          
                                          // Compact Main Content
                                          Positioned(
                                            bottom: 20,
                                            left: 24,
                                            right: 24,
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                // Compact Category Badge
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                      horizontal: 12, vertical: 6),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white.withOpacity(0.25),
                                                    borderRadius: BorderRadius.circular(20),
                                                    border: Border.all(
                                                      color: Colors.white.withOpacity(0.4),
                                                      width: 1,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Container(
                                                        width: 4,
                                                        height: 4,
                                                        decoration: BoxDecoration(
                                                          color: Colors.white,
                                                          borderRadius: BorderRadius.circular(2),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        'Healthcare',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(height: 12),
                                                
                                                // Compact Title - Only 2-3 words
                                                Text(
                                                  banners[index]['title']!,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 22,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: -0.5,
                                                    height: 1.1,
                                                    shadows: [
                                                      Shadow(
                                                        color: Colors.black26,
                                                        offset: Offset(0, 1),
                                                        blurRadius: 2,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                
                                                // Compact Subtitle
                                                Text(
                                                  banners[index]['subtitle']!,
                                                  style: TextStyle(
                                                    color: Colors.white.withOpacity(0.9),
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          
                                          // Small Top Corner Icon
                                          Positioned(
                                            top: 20,
                                            right: 20,
                                            child: Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withOpacity(0.2),
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: Colors.white.withOpacity(0.3),
                                                ),
                                              ),
                                              child: Icon(
                                                index == 0 ? Icons.health_and_safety_rounded :
                                                index == 1 ? Icons.bloodtype_rounded :
                                                Icons.medical_services_rounded,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // Premium 3D Page Indicators
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: banners.asMap().entries.map((entry) {
                      bool isActive = _currentPage == entry.key;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOutCubic,
                        width: isActive ? 32 : 12,
                        height: 12,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: isActive
                              ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    const Color(0xFF0891B2),
                                    const Color(0xFF0B7285),
                                  ],
                                )
                              : null,
                          color: !isActive
                              ? const Color(0xFF0891B2).withOpacity(0.2)
                              : null,
                          boxShadow: isActive ? [
                            BoxShadow(
                              color: const Color(0xFF0891B2).withOpacity(0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ] : null,
                        ),
                        child: isActive ? Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                        ) : null,
                      );
                    }).toList(),
                  ),
                ),
              ),

              // Quick Actions Row - SCROLLABLE HORIZONTAL
              SliverToBoxAdapter(
                child: Container(
                  height: 100,
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: quickActions.length,
                    itemBuilder: (context, index) {
                      Map<String, dynamic> action = quickActions[index];
                      return TweenAnimationBuilder(
                        duration: Duration(milliseconds: 800 + (index * 200)),
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        builder: (context, double value, child) {
                          return Transform.scale(
                            scale: value,
                            child: GestureDetector(
                              onTap: action['onTap'],
                              child: Container(
                                width: 85,
                                margin: const EdgeInsets.only(right: 16),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            action['color'],
                                            action['color'].withOpacity(0.8),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: [
                                          BoxShadow(
                                            color: action['color'].withOpacity(0.3),
                                            blurRadius: 12,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: Icon(
                                        action['icon'],
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      action['title'],
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textColor.withOpacity(0.7),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              // Services Section Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Our Services',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textColor,
                              letterSpacing: -0.5,
                            ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF0891B2).withOpacity(0.1),
                              const Color(0xFF0B7285).withOpacity(0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'View All',
                          style: TextStyle(
                            color: const Color(0xFF0891B2),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // Enhanced Service Cards
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      return TweenAnimationBuilder(
                        duration: Duration(milliseconds: 800 + (index * 200)),
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        builder: (context, double value, child) {
                          return Transform.translate(
                            offset: Offset(0, (1 - value) * 50),
                            child: Opacity(
                              opacity: value,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                child: GestureDetector(
                                  onTap: services[index]['onTap'],
                                  child: Container(
                                    padding: const EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      color: services[index]['lightColor'],
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: services[index]['color'].withOpacity(0.15),
                                        width: 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: services[index]['color'].withOpacity(0.08),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                          spreadRadius: -8,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(18),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                services[index]['color'],
                                                services[index]['color'].withOpacity(0.8),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(18),
                                            boxShadow: [
                                              BoxShadow(
                                                color: services[index]['color'].withOpacity(0.3),
                                                blurRadius: 12,
                                                offset: const Offset(0, 6),
                                              ),
                                            ],
                                          ),
                                          child: Icon(
                                            services[index]['icon'],
                                            color: Colors.white,
                                            size: 26,
                                          ),
                                        ),
                                        const SizedBox(width: 20),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      services[index]['title'],
                                                      style: const TextStyle(
                                                        fontSize: 17,
                                                        fontWeight: FontWeight.w700,
                                                        letterSpacing: -0.3,
                                                      ),
                                                    ),
                                                  ),
                                                  if (services[index]['badge'] != null)
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(
                                                          horizontal: 8, vertical: 4),
                                                      decoration: BoxDecoration(
                                                        gradient: LinearGradient(
                                                          colors: [
                                                            services[index]['color'],
                                                            services[index]['color'].withOpacity(0.8),
                                                          ],
                                                        ),
                                                        borderRadius: BorderRadius.circular(12),
                                                      ),
                                                      child: Text(
                                                        services[index]['badge'],
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                services[index]['subtitle'],
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: AppColors.textColor.withOpacity(0.6),
                                                  fontWeight: FontWeight.w400,
                                                  height: 1.4,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                services[index]['color'].withOpacity(0.15),
                                                services[index]['color'].withOpacity(0.05),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Icon(
                                            Icons.arrow_forward_ios_rounded,
                                            size: 16,
                                            color: services[index]['color'],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                    childCount: services.length,
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }
}

class GeometricPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    // Draw geometric patterns
    final path = Path();
    
    // Create circular patterns
    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(size.width * 0.8 + i * 30, size.height * 0.2 + i * 20),
        15 + i * 5,
        paint,
      );
    }
    
    // Create diagonal lines
    for (int i = 0; i < 5; i++) {
      canvas.drawLine(
        Offset(size.width * 0.6 + i * 20, 0),
        Offset(size.width * 0.4 + i * 20, size.height * 0.3),
        paint,
      );
    }
    
    // Create dots pattern
    paint.style = PaintingStyle.fill;
    for (int i = 0; i < 8; i++) {
      for (int j = 0; j < 4; j++) {
        canvas.drawCircle(
          Offset(size.width * 0.1 + i * 15, size.height * 0.7 + j * 15),
          2,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class MedicalPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.fill;

    // Draw medical cross patterns
    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 3; j++) {
        double x = size.width * 0.1 + i * size.width * 0.2;
        double y = size.height * 0.1 + j * size.height * 0.3;
        
        // Draw cross
        canvas.drawLine(
          Offset(x - 8, y),
          Offset(x + 8, y),
          paint,
        );
        canvas.drawLine(
          Offset(x, y - 8),
          Offset(x, y + 8),
          paint,
        );
      }
    }

    // Draw heartbeat line pattern
    final path = Path();
    double centerY = size.height * 0.6;
    path.moveTo(0, centerY);
    
    for (double x = 0; x < size.width; x += 40) {
      path.lineTo(x + 10, centerY);
      path.lineTo(x + 15, centerY - 20);
      path.lineTo(x + 20, centerY + 30);
      path.lineTo(x + 25, centerY - 15);
      path.lineTo(x + 35, centerY);
    }
    
    canvas.drawPath(path, paint);

    // Draw pill/capsule shapes
    for (int i = 0; i < 6; i++) {
      double x = size.width * 0.7 + (i % 2) * 60;
      double y = size.height * 0.2 + (i / 2) * 80;
      
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: 30, height: 15),
          const Radius.circular(7.5),
        ),
        fillPaint,
      );
    }

    // Draw DNA helix pattern
    paint.strokeWidth = 1.5;
    for (double t = 0; t < size.height; t += 5) {
      double x1 = size.width * 0.85 + 15 * Math.sin(t * 0.02);
      double x2 = size.width * 0.85 + 15 * Math.sin(t * 0.02 + Math.pi);
      
      canvas.drawCircle(Offset(x1, t), 2, fillPaint);
      canvas.drawCircle(Offset(x2, t), 2, fillPaint);
      
      if ((t / 10).floor() % 4 == 0) {
        canvas.drawLine(Offset(x1, t), Offset(x2, t), paint);
      }
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}