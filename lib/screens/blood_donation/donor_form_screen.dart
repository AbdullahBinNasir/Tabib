import 'package:flutter/material.dart';
import '../../services/donor_service.dart';

class DonorFormScreen extends StatefulWidget {
  const DonorFormScreen({super.key});

  @override
  State<DonorFormScreen> createState() => _DonorFormScreenState();
}

class _DonorFormScreenState extends State<DonorFormScreen> 
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final DonorService _donorService = DonorService();
  
  // Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _ageController = TextEditingController();
  final _cnicController = TextEditingController();
  final _cityController = TextEditingController();
  final _areaController = TextEditingController();
  final _bloodAmountController = TextEditingController();
  final _priceController = TextEditingController(text: '0');
  final _availabilityDateController = TextEditingController();
  final _timeController = TextEditingController();

  String? _selectedBloodGroup;
  String? _selectedGender;
  bool _isSubmitting = false;

  // Animation Controllers
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _heartController;
  
  // Animations
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _heartAnimation;

  // Brand Colors
  static const Color primaryBlue = Color(0xFF0B7285);
  static const Color primaryBlueDark = Color(0xFF0891B2);
  static const Color backgroundColor = Color(0xFFF8FFFE);
  static const Color headingColor = Color(0xFF0E7490);
  static const Color secondaryTextColor = Color(0xFF64748B);

  final List<String> _bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-',
  ];

  final List<String> _genders = ['Male', 'Female', 'Other'];

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  void _initAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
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
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _heartAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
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
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _ageController.dispose();
    _cnicController.dispose();
    _cityController.dispose();
    _areaController.dispose();
    _bloodAmountController.dispose();
    _priceController.dispose();
    _availabilityDateController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) {
      print('⚠️ Submit already in progress, ignoring duplicate click');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phoneNumber = _phoneController.text.trim();
    final age = int.tryParse(_ageController.text);
    final cnicNumber = _cnicController.text.trim();
    final city = _cityController.text.trim();
    final area = _areaController.text.trim();
    final bloodGroup = _selectedBloodGroup;
    final gender = _selectedGender;
    final bloodAmount = double.tryParse(_bloodAmountController.text);
    final price = double.tryParse(_priceController.text) ?? 0;
    final availabilityDate = _availabilityDateController.text;
    final time = _timeController.text;

    if (age == null || bloodGroup == null || gender == null || bloodAmount == null || bloodAmount <= 0) {
      _showSnackBar('Please fill all required fields correctly.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      print('🚀 Starting donor registration...');
      final userId = email;

      await _donorService.registerDonor(
        userId: userId,
        name: name,
        email: email,
        bloodGroup: bloodGroup,
        age: age,
        cnicNumber: cnicNumber,
        phoneNumber: phoneNumber,
        gender: gender,
        city: city,
        area: area,
        bloodAmount: bloodAmount,
        price: price,
        availabilityDate: availabilityDate,
        time: time,
      );

      print('✅ Donor registration completed successfully');
      _showSnackBar('Donor registered successfully!', isError: false);
      _showSuccessDialog();

    } catch (e) {
      print('❌ Error registering donor: $e');
      _showSnackBar('Error registering donor: ${e.toString()}', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _heartAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _heartAnimation.value,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.favorite,
                          color: Colors.white,
                          size: 40,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                const Text(
                  'Thank You!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your registration has been submitted successfully!\n\nYou\'re now part of the Tabib family. Check your email for further updates.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: primaryBlue,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Continue',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                backgroundColor,
                Colors.cyan.shade50.withOpacity(0.3),
              ],
            ),
          ),
          child: CustomScrollView(
            slivers: [
              _buildSliverAppBar(),
              SliverToBoxAdapter(
                child: SlideTransition(
                  position: _slideAnimation,
                  child: _buildFormContent(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      backgroundColor: primaryBlue,
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          'Become a Donor',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primaryBlue, primaryBlueDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                AnimatedBuilder(
                  animation: _heartAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _heartAnimation.value,
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.favorite,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                // Text(
                //   'Save Lives with Tabib',
                //   style: TextStyle(
                //     color: Colors.white.withOpacity(0.9),
                //     fontSize: 12,
                //     fontWeight: FontWeight.w400,
                //   ),
                // ),
              ],
            ),
          ),
        ),
      ),
      iconTheme: const IconThemeData(color: Colors.white),
    );
  }

  Widget _buildFormContent() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionHeader('Personal Information', Icons.person),
              const SizedBox(height: 16),
              _buildAnimatedInputField(_nameController, 'Full Name', 'Enter your full name', Icons.person_outline),
              _buildAnimatedInputField(_emailController, 'Email', 'Enter your email', Icons.email_outlined, keyboardType: TextInputType.emailAddress),
              _buildAnimatedInputField(_ageController, 'Age', 'Enter your age', Icons.cake_outlined, keyboardType: TextInputType.number),
              _buildAnimatedInputField(_cnicController, 'CNIC Number', 'Enter your CNIC number', Icons.credit_card),
              _buildAnimatedInputField(_phoneController, 'Phone Number', 'Enter your phone number', Icons.phone_outlined, keyboardType: TextInputType.phone),
              _buildAnimatedDropdown('Gender', _selectedGender, _genders, (value) => setState(() => _selectedGender = value), Icons.wc),
              
              const SizedBox(height: 32),
              _buildSectionHeader('Medical Information', Icons.medical_services),
              const SizedBox(height: 16),
              _buildAnimatedDropdown('Blood Group', _selectedBloodGroup, _bloodGroups, (value) => setState(() => _selectedBloodGroup = value), Icons.water_drop),
              _buildAnimatedInputField(_bloodAmountController, 'Blood Amount (Liters)', 'Enter amount in liters', Icons.opacity, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
              
              const SizedBox(height: 32),
              _buildSectionHeader('Location Information', Icons.location_on),
              const SizedBox(height: 16),
              _buildAnimatedInputField(_cityController, 'City', 'Enter your city', Icons.location_city),
              _buildAnimatedInputField(_areaController, 'Area', 'Enter your area', Icons.place),
              
              const SizedBox(height: 32),
              _buildSectionHeader('Availability & Pricing', Icons.schedule),
              const SizedBox(height: 16),
              _buildDatePicker(),
              _buildTimePicker(),
              _buildAnimatedInputField(_priceController, 'Price (Optional)', 'Enter price (default 0)', Icons.attach_money, keyboardType: TextInputType.number),
              
              const SizedBox(height: 40),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: primaryBlue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: primaryBlue, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: headingColor,
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedInputField(
    TextEditingController controller,
    String label,
    String hint,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        enabled: !_isSubmitting,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: primaryBlue),
          labelStyle: const TextStyle(color: headingColor, fontWeight: FontWeight.w500),
          hintStyle: TextStyle(color: secondaryTextColor.withOpacity(0.7)),
          filled: true,
          fillColor: backgroundColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primaryBlue, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
        ),
        validator: _getValidator(label, controller),
      ),
    );
  }

  Widget _buildAnimatedDropdown(
    String label,
    String? value,
    List<String> items,
    void Function(String?) onChanged,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        items: items.map((item) => DropdownMenuItem(
          value: item,
          child: Text(item, style: const TextStyle(color: headingColor)),
        )).toList(),
        onChanged: _isSubmitting ? null : onChanged,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: primaryBlue),
          labelStyle: const TextStyle(color: headingColor, fontWeight: FontWeight.w500),
          filled: true,
          fillColor: backgroundColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primaryBlue, width: 2),
          ),
        ),
        validator: (value) => value == null ? 'Please select ${label.toLowerCase()}' : null,
      ),
    );
  }

  Widget _buildDatePicker() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: GestureDetector(
        onTap: _isSubmitting ? null : () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: DateTime.now(),
            firstDate: DateTime.now(),
            lastDate: DateTime(2100),
            builder: (context, child) {
              return Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: const ColorScheme.light(
                    primary: primaryBlue,
                    onPrimary: Colors.white,
                    surface: backgroundColor,
                    onSurface: headingColor,
                  ),
                ),
                child: child!,
              );
            },
          );
          if (picked != null) {
            _availabilityDateController.text = picked.toIso8601String().split('T')[0];
            setState(() {});
          }
        },
        child: AbsorbPointer(
          child: TextFormField(
            controller: _availabilityDateController,
            decoration: InputDecoration(
              labelText: 'Availability Date',
              hintText: 'Select date',
              prefixIcon: const Icon(Icons.calendar_today, color: primaryBlue),
              labelStyle: const TextStyle(color: headingColor, fontWeight: FontWeight.w500),
              filled: true,
              fillColor: backgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primaryBlue, width: 2),
              ),
            ),
            validator: (value) => value == null || value.isEmpty ? 'Select a date' : null,
          ),
        ),
      ),
    );
  }

  Widget _buildTimePicker() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: GestureDetector(
        onTap: _isSubmitting ? null : () async {
          final picked = await showTimePicker(
            context: context,
            initialTime: TimeOfDay.now(),
            builder: (context, child) {
              return Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: const ColorScheme.light(
                    primary: primaryBlue,
                    onPrimary: Colors.white,
                    surface: backgroundColor,
                    onSurface: headingColor,
                  ),
                ),
                child: child!,
              );
            },
          );
          if (picked != null) {
            _timeController.text = picked.format(context);
            setState(() {});
          }
        },
        child: AbsorbPointer(
          child: TextFormField(
            controller: _timeController,
            decoration: InputDecoration(
              labelText: 'Time',
              hintText: 'Select time',
              prefixIcon: const Icon(Icons.access_time, color: primaryBlue),
              labelStyle: const TextStyle(color: headingColor, fontWeight: FontWeight.w500),
              filled: true,
              fillColor: backgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primaryBlue, width: 2),
              ),
            ),
            validator: (value) => value == null || value.isEmpty ? 'Select a time' : null,
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _isSubmitting 
              ? [secondaryTextColor.withOpacity(0.5), secondaryTextColor.withOpacity(0.5)]
              : [primaryBlue, primaryBlueDark],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: _isSubmitting ? [] : [
          BoxShadow(
            color: primaryBlue.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _handleSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isSubmitting
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  SizedBox(width: 16),
                  Text(
                    'Submitting...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite, color: Colors.white, size: 20),
                  SizedBox(width: 12),
                  Text(
                    'Register as Donor',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  String? Function(String?)? _getValidator(String label, TextEditingController controller) {
    switch (label) {
      case 'Full Name':
        return (value) => value?.isEmpty == true ? 'Please enter your name' : null;
      case 'Email':
        return (value) {
          if (value?.isEmpty == true) return 'Please enter your email';
          if (!value!.contains('@')) return 'Please enter a valid email';
          return null;
        };
      case 'Age':
        return (value) {
          if (value?.isEmpty == true) return 'Please enter your age';
          final age = int.tryParse(value!);
          if (age == null || age < 18) return 'You must be at least 18 years old';
          return null;
        };
      case 'Blood Amount (Liters)':
        return (value) {
          if (value?.isEmpty == true) return 'Please enter the amount';
          final amount = double.tryParse(value!);
          if (amount == null || amount <= 0) return 'Please enter a valid amount';
          return null;
        };
      case 'Price (Optional)':
        return (value) {
          if (value == null || value.isEmpty) return null;
          final price = double.tryParse(value);
          if (price == null || price < 0) return 'Enter a valid price';
          return null;
        };
      default:
        return (value) => value?.isEmpty == true ? 'Please enter your ${label.toLowerCase()}' : null;
    }
  }
}