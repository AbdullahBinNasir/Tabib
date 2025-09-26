import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart' as myAuth;
import 'order_page.dart'; // Ensure this file contains WebOrderReceiptPage

class CheckoutPage extends StatefulWidget {
  final List<Map<String, dynamic>> cartItems;
  final double total;

  const CheckoutPage({super.key, required this.cartItems, required this.total});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  bool _isLoading = false;

  static const Color primaryBlue = Color(0xFF0B7285);
  static const Color primaryBlueDark = Color(0xFF0891B2);
  static const Color backgroundColor = Color(0xFFF8FFFE);
  static const Color headingColor = Color(0xFF0E7490);
  static const Color secondaryTextColor = Color(0xFF64748B);

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _emailController.text = user?.email ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<myAuth.AuthProvider>(context, listen: false);
      if (authProvider.userProfile != null && authProvider.userProfile!['fullName'] != null) {
        _nameController.text = authProvider.userProfile!['fullName'];
      }
    });
  }

  Future<void> _submitOrder() async {
    if (widget.cartItems.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Empty Cart'),
          content: const Text('Please add items to your cart before placing an order.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('OK', style: TextStyle(color: primaryBlue)),
            ),
          ],
        ),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final user = FirebaseAuth.instance.currentUser;

      final orderData = {
        'userId': user?.uid ?? '',
        'name': _nameController.text.trim(),
        'email': user?.email ?? '',
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'total': widget.total,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'Order Placed',
        'items': widget.cartItems.map((item) {
          return {
            'name': item['name'] ?? '',
            'price': item['price'] ?? 0,
            'quantity': item['quantity'] ?? 1,
            'image': item['image'] ?? '',
          };
        }).toList(),
      };

      try {
        final docRef = await FirebaseFirestore.instance.collection('orders').add(orderData);
        final orderId = docRef.id;

        for (var item in widget.cartItems) {
          final medicineQuery = await FirebaseFirestore.instance
              .collection('medicines')
              .where('name', isEqualTo: item['name'])
              .limit(1)
              .get();

          if (medicineQuery.docs.isNotEmpty) {
            final docRef = medicineQuery.docs.first.reference;
            await FirebaseFirestore.instance.runTransaction((transaction) async {
              final snapshot = await transaction.get(docRef);
              final currentStock = snapshot['stock'] ?? 0;
              final orderedQty = item['quantity'] ?? 1;
              final newStock = currentStock - orderedQty;
              if (newStock < 0) {
                throw Exception('Not enough stock for ${item['name']}');
              }
              transaction.update(docRef, {'stock': newStock});
            });
          }
        }

        setState(() => _isLoading = false);

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('Order Placed!'),
            content: const Text('Your order was successfully placed!'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => WebOrderReceiptPage(
                        orderItems: widget.cartItems,
                        totalAmount: widget.total,
                        customerName: _nameController.text.trim(),
                        customerEmail: _emailController.text.trim(),
                        customerPhone: _phoneController.text.trim(),
                        shippingAddress: _addressController.text.trim(),
                        orderId: orderId,
                      ),
                    ),
                  );
                },
                child: Text('OK', style: TextStyle(color: primaryBlue)),
              ),
            ],
          ),
        );
      } catch (e) {
        setState(() => _isLoading = false);
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Order Failed'),
            content: Text('An error occurred:\n$e'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK', style: TextStyle(color: Colors.redAccent)),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text("Checkout", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: primaryBlue,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: ListView(
                children: [
                  Text("Enter Your Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: headingColor)),
                  const SizedBox(height: 12),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            labelText: 'Full Name',
                            labelStyle: TextStyle(color: secondaryTextColor),
                            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: primaryBlue)),
                            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: secondaryTextColor.withOpacity(0.5))),
                          ),
                          style: TextStyle(color: headingColor),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) return 'Name is required';
                            final regex = RegExp(r"^[a-zA-Z\s]+$");
                            if (!regex.hasMatch(value)) return 'Enter a valid name (only alphabets)';
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _emailController,
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText: 'Email',
                            labelStyle: TextStyle(color: secondaryTextColor),
                            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: primaryBlue)),
                            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: secondaryTextColor.withOpacity(0.5))),
                          ),
                          style: TextStyle(color: headingColor),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Email is required';
                            final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w]{2,4}$');
                            if (!regex.hasMatch(value)) return 'Enter a valid email address';
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: 'Phone Number',
                            labelStyle: TextStyle(color: secondaryTextColor),
                            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: primaryBlue)),
                            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: secondaryTextColor.withOpacity(0.5))),
                          ),
                          style: TextStyle(color: headingColor),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Phone number is required';
                            final regex = RegExp(r'^\d{11}$');
                            if (!regex.hasMatch(value)) return 'Enter a valid 11-digit phone number';
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _addressController,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Shipping Address',
                            labelStyle: TextStyle(color: secondaryTextColor),
                            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: primaryBlue)),
                            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: secondaryTextColor.withOpacity(0.5))),
                          ),
                          style: TextStyle(color: headingColor),
                          validator: (value) => value == null || value.isEmpty ? 'Address is required' : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text("Order Summary", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: headingColor)),
                  Divider(height: 16, color: secondaryTextColor.withOpacity(0.3)),
                  ...widget.cartItems.map((item) {
                    final name = item['name'] ?? '';
                    final qty = item['quantity'] ?? 1;
                    final price = item['price'] ?? 0;
                    final subtotal = price * qty;
                    final base64Image = item['image'];

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: base64Image != null && base64Image.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                base64Decode(base64Image),
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: primaryBlue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.shopping_cart, color: primaryBlue),
                            ),
                      title: Text(name, style: TextStyle(color: headingColor, fontWeight: FontWeight.w500)),
                      subtitle: Text("Qty: $qty", style: TextStyle(color: secondaryTextColor)),
                      trailing: Text("PKR:${subtotal.toStringAsFixed(2)}", style: TextStyle(color: headingColor, fontWeight: FontWeight.w600)),
                    );
                  }),
                  Divider(color: secondaryTextColor.withOpacity(0.3)),
                  Text("Total: PKR:${widget.total.toStringAsFixed(2)}", textAlign: TextAlign.end, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: headingColor)),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _submitOrder,
                    icon: const Icon(Icons.check_circle, color: Colors.white),
                    label: const Text("Confirm Order", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryBlue,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      minimumSize: const Size.fromHeight(50),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}