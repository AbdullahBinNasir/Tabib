import 'dart:convert'; // <- For base64 decode
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tabib/utils/downloader.dart';

class WebOrderReceiptPage extends StatelessWidget {
  final List<Map<String, dynamic>> orderItems;
  final double totalAmount;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String shippingAddress;
  final String orderId;

  const WebOrderReceiptPage({
    super.key,
    required this.orderItems,
    required this.totalAmount,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.shippingAddress,
    required this.orderId,
  });

  Future<void> _downloadPdf(BuildContext context) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final formattedDate = DateFormat('yyyy-MM-dd hh:mm a').format(now);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                "Pharmacy Receipt",
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text("Date: $formattedDate"),
              pw.Text("Customer Name: $customerName"),
              pw.Text("Email: $customerEmail"),
              pw.Text("Phone: $customerPhone"),
              pw.Text("Address: $shippingAddress"),
              pw.SizedBox(height: 20),
              pw.Text(
                "Order Items:",
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Table.fromTextArray(
                headers: ['Item', 'Quantity', 'Price'],
                data:
                    orderItems.map((item) {
                      final quantity = item['quantity'] ?? 1;
                      final price = item['price'] ?? 0;
                      final total = price * quantity;
                      return [
                        item['name'] ?? 'Unknown Item',
                        quantity.toString(),
                        'PKR:${total.toStringAsFixed(2)}',
                      ];
                    }).toList(),
              ),
              pw.SizedBox(height: 20),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  "Total Amount: PKR:${totalAmount.toStringAsFixed(2)}",
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Text("Thank you for shopping with us!"),
            ],
          );
        },
      ),
    );

    final bytes = await pdf.save();

    try {
      final filename =
          'order_receipt_${orderId}_${DateFormat('yyyyMMdd_HHmmss').format(now)}.pdf';
      final savedPathOrName = await saveFile(bytes, filename);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF saved: $savedPathOrName'),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  int getCurrentStep(String status) {
    switch (status) {
      case 'Order Placed':
        return 0;
      case 'Processing':
        return 1;
      case 'Shipped':
        return 2;
      case 'Delivered':
        return 3;
      default:
        return 0;
    }
  }

  Color _stepColor(BuildContext context, int step, int currentStep) {
    if (step < currentStep) return Colors.green;
    if (step == currentStep) return Colors.teal;
    return Colors.grey.shade400;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final formattedDate = DateFormat('yyyy-MM-dd hh:mm a').format(now);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Order Confirmation"),
        backgroundColor: Colors.teal,
        automaticallyImplyLeading: false,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('orders')
                .doc(orderId)
                .snapshots(),
        builder: (context, snapshot) {
          String orderStatus = 'Order Placed';
          if (snapshot.hasData && snapshot.data!.exists) {
            final data = snapshot.data!.data() as Map<String, dynamic>;
            orderStatus = data['status'] ?? 'Order Placed';
          }
          final currentStep = getCurrentStep(orderStatus);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "✅ Order Placed Successfully!",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Text(
                  "Date: $formattedDate",
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  "Name: $customerName",
                  style: const TextStyle(fontSize: 16),
                ),
                Text(
                  "Email: $customerEmail",
                  style: const TextStyle(fontSize: 16),
                ),
                Text(
                  "Phone: $customerPhone",
                  style: const TextStyle(fontSize: 16),
                ),
                Text(
                  "Address: $shippingAddress",
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 24),

                const Divider(),
                const Text(
                  "📦 Order Status",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: Theme.of(
                      context,
                    ).colorScheme.copyWith(primary: Colors.teal),
                  ),
                  child: Stepper(
                    physics: const NeverScrollableScrollPhysics(),
                    currentStep: currentStep,
                    controlsBuilder: (context, _) => const SizedBox.shrink(),
                    steps: [
                      Step(
                        title: Row(
                          children: [
                            Icon(
                              Icons.receipt_long,
                              color: _stepColor(context, 0, currentStep),
                            ),
                            const SizedBox(width: 8),
                            const Text("Order Placed"),
                          ],
                        ),
                        content: const Text("Your order has been placed."),
                        isActive: currentStep >= 0,
                        state:
                            currentStep > 0
                                ? StepState.complete
                                : StepState.indexed,
                      ),
                      Step(
                        title: Row(
                          children: [
                            Icon(
                              Icons.settings,
                              color: _stepColor(context, 1, currentStep),
                            ),
                            const SizedBox(width: 8),
                            const Text("Processing"),
                          ],
                        ),
                        content: const Text("Your order is being processed."),
                        isActive: currentStep >= 1,
                        state:
                            currentStep > 1
                                ? StepState.complete
                                : (currentStep == 1
                                    ? StepState.editing
                                    : StepState.indexed),
                      ),
                      Step(
                        title: Row(
                          children: [
                            Icon(
                              Icons.local_shipping,
                              color: _stepColor(context, 2, currentStep),
                            ),
                            const SizedBox(width: 8),
                            const Text("Shipped"),
                          ],
                        ),
                        content: const Text("Your order is on the way."),
                        isActive: currentStep >= 2,
                        state:
                            currentStep > 2
                                ? StepState.complete
                                : (currentStep == 2
                                    ? StepState.editing
                                    : StepState.indexed),
                      ),
                      Step(
                        title: Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: _stepColor(context, 3, currentStep),
                            ),
                            const SizedBox(width: 8),
                            const Text("Delivered"),
                          ],
                        ),
                        content: const Text("Your order has been delivered."),
                        isActive: currentStep >= 3,
                        state:
                            currentStep == 3
                                ? StepState.complete
                                : StepState.indexed,
                      ),
                    ],
                  ),
                ),

                const Divider(),
                const Text(
                  "🛒 Order Items",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 8),

                ...orderItems.map((item) {
                  final name = item['name'] ?? '';
                  final qty = item['quantity'] ?? 1;
                  final price = item['price'] ?? 0;
                  final subtotal = price * qty;
                  final base64Image = item['image'];

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    leading:
                        base64Image != null && base64Image.isNotEmpty
                            ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                base64Decode(base64Image),
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              ),
                            )
                            : const Icon(Icons.shopping_cart),
                    title: Text(name),
                    subtitle: Text("Quantity: $qty"),
                    trailing: Text("PKR:${subtotal.toStringAsFixed(2)}"),
                  );
                }),

                const Divider(),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    "Total: PKR:${totalAmount.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Center(
                  child: ElevatedButton.icon(
                    onPressed: () => _downloadPdf(context),
                    icon: const Icon(Icons.download),
                    label: const Text("Download PDF Receipt"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Center(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, '/home');
                    },
                    icon: const Icon(Icons.shopping_bag),
                    label: const Text("Continue Shopping"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
