import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../../widgets/custom_input_field.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CreateUserScreen extends StatefulWidget {
  static const List<String> occupations = [
    'Heart Specialist',
    'Neuro Surgeon',
    'Child Specialist',
    'Pulmonologist',
  ];

  const CreateUserScreen({super.key});

  @override
  State<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends State<CreateUserScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _ageController = TextEditingController();
  final _roleController = TextEditingController();
  final _doctorFeeController = TextEditingController();
  String? _selectedOccupation;

  File? _profilePictureFile;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _ageController.dispose();
    _roleController.dispose();
    _doctorFeeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _profilePictureFile = File(pickedFile.path);
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final name = _nameController.text.trim();
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      final age = _ageController.text;
      final occupation = _selectedOccupation;
      final role = _roleController.text;
      final doctorFeeText = _doctorFeeController.text.trim();
      final doctorFee = double.tryParse(doctorFeeText);

      print('Creating user with data:');
      print('Name: $name');
      print('Email: $email');
      print('Age: $age');
      print('Occupation: $occupation');
      print('Role: $role');

      // Create user in Firebase Auth
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        throw Exception('Failed to create user');
      }

      // Create user document in Firestore
      await _firestore.collection('users').doc(user.uid).set({
        'fullName': name,
        'email': email,
        'age': int.tryParse(age) ?? 0,
        'occupation': occupation ?? '',
        'role': role,
        if (role.toLowerCase() == 'doctor' && doctorFee != null)
          'doctorFee': doctorFee,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': 'admin',
      });

      print('User created successfully with UID: ${user.uid}');
      print('✅ Role saved as: $role'); // Debug
      print('✅ Role type: ${role.runtimeType}'); // Debug

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('User "$name" created successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        // Clear form and go back
        _clearForm();
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      print('Firebase Auth Error: ${e.message}');
      String errorMessage = 'Failed to create user';

      switch (e.code) {
        case 'email-already-in-use':
          errorMessage = 'Email is already registered';
          break;
        case 'weak-password':
          errorMessage = 'Password is too weak';
          break;
        case 'invalid-email':
          errorMessage = 'Invalid email address';
          break;
        default:
          errorMessage = e.message ?? 'Failed to create user';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      print('General Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _clearForm() {
    _nameController.clear();
    _emailController.clear();
    _passwordController.clear();
    _ageController.clear();
    _roleController.clear();
    _doctorFeeController.clear();
    setState(() {
      _selectedOccupation = null;
      _profilePictureFile = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create New User'),
        backgroundColor: AppColors.primaryColor,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profile Picture Preview
                Center(
                  child: CircleAvatar(
                    radius: 60,
                    backgroundImage:
                        _profilePictureFile != null
                            ? FileImage(_profilePictureFile!)
                            : null,
                    backgroundColor: Colors.grey.shade300,
                    child:
                        _profilePictureFile == null
                            ? Icon(
                              Icons.person,
                              size: 60,
                              color: Colors.grey.shade700,
                            )
                            : null,
                  ),
                ),
                const SizedBox(height: 12),
                // Pick Image Button
                ElevatedButton(
                  onPressed: _pickImage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Pick Profile Picture'),
                ),
                const SizedBox(height: 16),

                CustomInputField(
                  label: 'Full Name',
                  hint: 'Enter full name',
                  controller: _nameController,
                  validator:
                      (value) =>
                          value?.isEmpty == true
                              ? 'Please enter full name'
                              : null,
                ),
                CustomInputField(
                  label: 'Email',
                  hint: 'Enter email',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value?.isEmpty == true) return 'Please enter email';
                    if (!value!.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
                CustomInputField(
                  label: 'Password',
                  hint: 'Enter password',
                  controller: _passwordController,
                  isPassword: true,
                  validator:
                      (value) =>
                          value?.isEmpty == true
                              ? 'Please enter password'
                              : null,
                ),
                CustomInputField(
                  label: 'Age',
                  hint: 'Enter age',
                  controller: _ageController,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value?.isEmpty == true) return 'Please enter age';
                    if (int.tryParse(value!) == null) {
                      return 'Please enter a valid age';
                    }
                    return null;
                  },
                ),

                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Occupation',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedOccupation,
                        items:
                            CreateUserScreen.occupations
                                .map(
                                  (occupation) => DropdownMenuItem(
                                    value: occupation,
                                    child: Text(occupation),
                                  ),
                                )
                                .toList(),
                        onChanged:
                            (value) =>
                                setState(() => _selectedOccupation = value),
                        decoration: InputDecoration(
                          hintText: 'Select Occupation',
                          border: const OutlineInputBorder(),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 15,
                          ),
                        ),
                        validator:
                            (value) =>
                                value == null
                                    ? 'Please select an occupation'
                                    : null,
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Role',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue:
                            _roleController.text.isNotEmpty
                                ? _roleController.text
                                : null,
                        items:
                            ['Doctor', 'Pharmacologist']
                                .map(
                                  (role) => DropdownMenuItem(
                                    value: role,
                                    child: Text(role),
                                  ),
                                )
                                .toList(),
                        onChanged: (value) {
                          setState(() {
                            _roleController.text = value!;
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Select Role',
                          border: const OutlineInputBorder(),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 15,
                          ),
                        ),
                        validator:
                            (value) =>
                                value == null || value.isEmpty
                                    ? 'Please select a role'
                                    : null,
                      ),
                    ],
                  ),
                ),

                if (_roleController.text.toLowerCase() == 'doctor')
                  CustomInputField(
                    label: 'Doctor Fee',
                    hint: 'Enter consultation fee',
                    controller: _doctorFeeController,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (_roleController.text.toLowerCase() != 'doctor') {
                        return null;
                      }
                      if (value == null || value.isEmpty) {
                        return 'Enter doctor fee';
                      }
                      final parsed = double.tryParse(value);
                      if (parsed == null || parsed < 0) {
                        return 'Enter a valid fee';
                      }
                      return null;
                    },
                  ),

                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child:
                      _isLoading
                          ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              ),
                              SizedBox(width: 12),
                              Text('Creating User...'),
                            ],
                          )
                          : const Text('Create User'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
