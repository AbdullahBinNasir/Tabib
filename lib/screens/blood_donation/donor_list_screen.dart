import 'package:flutter/material.dart';
import '../../services/donor_service.dart';

class DonorListScreen extends StatefulWidget {
  const DonorListScreen({super.key});

  @override
  State<DonorListScreen> createState() => _DonorListScreenState();
}

class _DonorListScreenState extends State<DonorListScreen> {
  String? _selectedBloodGroup = 'All';
  String? _selectedGender = 'All';
  String? _selectedCity = 'All';
  List<Map<String, dynamic>> _donors = [];
  bool _isLoading = true;
  final DonorService _donorService = DonorService();

  // Tabib Color Scheme
  static const Color primaryBlue = Color(0xFF0B7285);
  static const Color primaryBlueLight = Color(0xFF0891B2);
  static const Color background = Color(0xFFF8FFFE);
  static const Color headingText = Color(0xFF0E7490);
  static const Color secondaryText = Color(0xFF64748B);
  static const Color cardBackground = Colors.white;
  static const Color dividerColor = Color(0xFFE2E8F0);

  final List<String> _bloodGroups = [
    'All', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
  ];
  final List<String> _genders = ['All', 'Male', 'Female', 'Other'];
  final List<String> _cities = ['All', 'Karachi', 'Lahore', 'Islamabad'];

  @override
  void initState() {
    super.initState();
    _fetchDonors();
  }

  Future<void> _fetchDonors() async {
    setState(() => _isLoading = true);
    try {
      _donors = await _donorService.getDonors(
        bloodGroup: _selectedBloodGroup == 'All' ? null : _selectedBloodGroup,
        gender: _selectedGender == 'All' ? null : _selectedGender,
        city: _selectedCity == 'All' ? null : _selectedCity,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error fetching donors: $e'),
            backgroundColor: Colors.red[400],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Find Blood Donors',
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
      body: Column(
        children: [
          // Enhanced Filter Section
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: cardBackground,
              boxShadow: [
                BoxShadow(
                  color: primaryBlue.withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.filter_list_rounded,
                        color: headingText,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Filter Donors',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: headingText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildEnhancedFilter(
                          'Blood Group',
                          _selectedBloodGroup,
                          _bloodGroups,
                          Icons.bloodtype_rounded,
                          (value) {
                            setState(() => _selectedBloodGroup = value);
                            _fetchDonors();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildEnhancedFilter(
                          'Gender',
                          _selectedGender,
                          _genders,
                          Icons.person_rounded,
                          (value) {
                            setState(() => _selectedGender = value);
                            _fetchDonors();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildEnhancedFilter(
                    'City',
                    _selectedCity,
                    _cities,
                    Icons.location_city_rounded,
                    (value) {
                      setState(() => _selectedCity = value);
                      _fetchDonors();
                    },
                  ),
                ],
              ),
            ),
          ),
          
          // Results Section
          Expanded(
            child: _isLoading
                ? _buildLoadingState()
                : _donors.isEmpty
                    ? _buildEmptyState()
                    : _buildDonorsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedFilter(
    String label,
    String? value,
    List<String> items,
    IconData icon,
    void Function(String?) onChanged,
  ) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonFormField<String>(
        initialValue: value ?? 'All',
        items: items
            .map((item) => DropdownMenuItem(
                  value: item,
                  child: Row(
                    children: [
                      if (item != 'All') ...[
                        Icon(icon, size: 16, color: secondaryText),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        item,
                        style: TextStyle(
                          fontSize: 14,
                          color: item == 'All' ? secondaryText : headingText,
                          fontWeight: item == 'All' ? FontWeight.normal : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ))
            .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: secondaryText, fontSize: 14),
          prefixIcon: Icon(icon, color: primaryBlue, size: 20),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: background,
        ),
        dropdownColor: cardBackground,
        icon: Icon(Icons.keyboard_arrow_down_rounded, color: primaryBlue),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(primaryBlue),
            strokeWidth: 3,
          ),
          const SizedBox(height: 16),
          Text(
            'Finding donors...',
            style: TextStyle(
              color: secondaryText,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(50),
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 48,
                color: primaryBlue,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Donors Found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: headingText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your filters to find more donors',
              style: TextStyle(
                fontSize: 14,
                color: secondaryText,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonorsList() {
    return Column(
      children: [
        // Results Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Text(
                '${_donors.length} donor${_donors.length != 1 ? 's' : ''} found',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: headingText,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.verified_user_rounded,
                size: 18,
                color: primaryBlue,
              ),
            ],
          ),
        ),
        
        // Donors List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            itemCount: _donors.length,
            itemBuilder: (context, index) {
              final donor = _donors[index];
              return _EnhancedDonorCard(
                name: donor['name'] ?? '',
                bloodGroup: donor['bloodGroup'] ?? '',
                city: donor['city'] ?? '',
                area: donor['area'] ?? '',
                age: donor['age']?.toString() ?? '',
                gender: donor['gender'] ?? '',
                onTap: () => _showDonorDetails(context, donor),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showDonorDetails(BuildContext context, Map<String, dynamic> donor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: cardBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) => SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.person_rounded,
                        color: primaryBlue,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Donor Details',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: headingText,
                            ),
                          ),
                          Text(
                            'Verified Profile',
                            style: TextStyle(
                              fontSize: 14,
                              color: primaryBlue,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 32),
                
                // Details Grid
                _buildDetailSection([
                  _buildDetailItem('Full Name', donor['name'] ?? '', Icons.person_rounded),
                  _buildDetailItem('Blood Group', donor['bloodGroup'] ?? '', Icons.bloodtype_rounded),
                ]),
                
                _buildDetailSection([
                  _buildDetailItem('Age', donor['age']?.toString() ?? '', Icons.cake_rounded),
                  _buildDetailItem('Gender', donor['gender'] ?? '', Icons.wc_rounded),
                ]),
                
                _buildDetailSection([
                  _buildDetailItem('City', donor['city'] ?? '', Icons.location_city_rounded),
                  _buildDetailItem('Area', donor['area'] ?? '', Icons.location_on_rounded),
                ]),
                
                _buildDetailSection([
                  _buildDetailItem('Phone', donor['phoneNumber'] ?? '', Icons.phone_rounded),
                  _buildDetailItem('Email', donor['email'] ?? '', Icons.email_rounded),
                ]),
                
                _buildDetailSection([
                  _buildDetailItem('Available Date', donor['availabilityDate'] ?? '', Icons.calendar_today_rounded),
                  _buildDetailItem('Time', donor['time'] ?? '', Icons.access_time_rounded),
                ]),
                
                const SizedBox(height: 32),
                
                // Contact Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      // TODO: Implement contact donor functionality
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.phone_rounded, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Contact Donor',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailSection(List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: dividerColor.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Expanded(child: children[0]),
          if (children.length > 1) ...[
            const SizedBox(width: 16),
            Expanded(child: children[1]),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: primaryBlue),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: secondaryText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value.isEmpty ? 'Not specified' : value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: value.isEmpty ? secondaryText : headingText,
          ),
        ),
      ],
    );
  }
}

class _EnhancedDonorCard extends StatelessWidget {
  final String name;
  final String bloodGroup;
  final String city;
  final String area;
  final String age;
  final String gender;
  final VoidCallback onTap;

  // Tabib Color Scheme
  static const Color primaryBlue = Color(0xFF0B7285);
  static const Color primaryBlueLight = Color(0xFF0891B2);
  static const Color background = Color(0xFFF8FFFE);
  static const Color headingText = Color(0xFF0E7490);
  static const Color secondaryText = Color(0xFF64748B);
  static const Color cardBackground = Colors.white;

  const _EnhancedDonorCard({
    required this.name,
    required this.bloodGroup,
    required this.city,
    required this.area,
    required this.age,
    required this.gender,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Blood Group Circle
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [primaryBlue, primaryBlueLight],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: primaryBlue.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      bloodGroup,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(width: 16),
                
                // Donor Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: headingText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            size: 16,
                            color: secondaryText,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              area.isNotEmpty ? '$area, $city' : city,
                              style: TextStyle(
                                fontSize: 14,
                                color: secondaryText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (age.isNotEmpty || gender.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (age.isNotEmpty) ...[
                              Icon(
                                Icons.cake_rounded,
                                size: 14,
                                color: secondaryText,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$age years',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: secondaryText,
                                ),
                              ),
                            ],
                            if (age.isNotEmpty && gender.isNotEmpty) ...[
                              const SizedBox(width: 12),
                              Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: secondaryText,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            if (gender.isNotEmpty) ...[
                              Icon(
                                gender.toLowerCase() == 'male' 
                                  ? Icons.male_rounded 
                                  : gender.toLowerCase() == 'female'
                                    ? Icons.female_rounded
                                    : Icons.person_rounded,
                                size: 14,
                                color: secondaryText,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                gender,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: secondaryText,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                
                // Arrow
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}