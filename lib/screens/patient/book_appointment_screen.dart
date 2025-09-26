import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BookAppointmentScreen extends StatefulWidget {
  const BookAppointmentScreen({super.key});

  @override
  _BookAppointmentScreenState createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  final User? user = FirebaseAuth.instance.currentUser;

  final TextEditingController patientNameController = TextEditingController();
  final TextEditingController reasonController = TextEditingController();
  String? selectedDoctorId;
  double? selectedDoctorFee;
  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  bool _isLoading = false;

  /// ✅ Get doctors from Firestore
  Stream<QuerySnapshot> _getDoctors() {
    return FirebaseFirestore.instance
        .collection('users')
        .where('role', whereIn: ['Doctor', 'doctor'])
        .snapshots();
  }

  Future<void> _bookAppointment() async {
    if (patientNameController.text.isEmpty ||
        reasonController.text.isEmpty ||
        selectedDoctorId == null ||
        selectedDate == null ||
        selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Please fill all fields"),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final doctorSnap =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(selectedDoctorId)
              .get();

      if (!doctorSnap.exists) {
        throw "Doctor not found!";
      }

      final doctorData = doctorSnap.data() as Map<String, dynamic>;
      final appointmentId = DateTime.now().millisecondsSinceEpoch.toString();

      await FirebaseFirestore.instance
          .collection('appointments')
          .doc(appointmentId)
          .set({
            "id": appointmentId,
            "patientId": user!.uid,
            "patientName": patientNameController.text,
            "doctorId": doctorSnap.id,
            "doctorName": doctorData['fullName'],
            "doctorSpecialist": doctorData['occupation'],
            "doctorFee": doctorData['doctorFee'],
            "appointmentDate": Timestamp.fromDate(selectedDate!),
            "appointmentTime": selectedTime!.format(context),
            "reason": reasonController.text,
            "status": "pending",
            "createdAt": Timestamp.fromDate(DateTime.now()),
          });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text("Appointment booked successfully!"),
            ],
          ),
          backgroundColor: Colors.green.shade400,
          behavior: SnackBarBehavior.floating,
        ),
      );

      patientNameController.clear();
      reasonController.clear();
      setState(() {
        selectedDoctorId = null;
        selectedDate = null;
        selectedTime = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error booking appointment: $e"),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Load and cache the selected doctor's fee
  Future<void> _loadDoctorFee(String doctorId) async {
    try {
      final doc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(doctorId)
              .get();
      final data = doc.data();
      setState(() {
        selectedDoctorFee =
            (data?['doctorFee'] is int)
                ? (data?['doctorFee'] as int).toDouble()
                : data?['doctorFee'] as double?;
      });
    } catch (_) {
      setState(() {
        selectedDoctorFee = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Not logged in")));
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Book Appointment"),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            /// Header Card
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.teal.shade400, Colors.teal.shade600],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.medical_services, size: 40, color: Colors.white),
                    SizedBox(height: 8),
                    Text(
                      "Schedule Your Appointment",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      "Fill in the details below",
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            /// Patient Name
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: patientNameController,
                  decoration: const InputDecoration(
                    labelText: "Patient Name",
                    prefixIcon: Icon(Icons.person, color: Colors.teal),
                    border: InputBorder.none,
                    hintText: "Enter your full name",
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            /// Doctor Dropdown (from Firestore)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: StreamBuilder<QuerySnapshot>(
                  stream: _getDoctors(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Text("No doctors found");
                    }

                    final docs = snapshot.data!.docs;

                    return DropdownButtonFormField<String>(
                      initialValue: selectedDoctorId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: "Select Doctor",
                        prefixIcon: Icon(
                          Icons.local_hospital,
                          color: Colors.teal,
                        ),
                        border: InputBorder.none,
                      ),
                      items:
                          docs.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            return DropdownMenuItem(
                              value: doc.id,
                              child: Text(
                                "${data['fullName']} (${data['occupation']})",
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                      onChanged: (val) async {
                        setState(() => selectedDoctorId = val);
                        if (val != null) {
                          await _loadDoctorFee(val);
                        }
                      },
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            /// Doctor Fee display (if available)
            if (selectedDoctorFee != null)
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.payments_rounded, color: Colors.teal),
                      const SizedBox(width: 10),
                      const Text(
                        'Consultation Fee',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      Text(
                        'Rs. ${selectedDoctorFee!.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Colors.teal,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (selectedDoctorId != null && selectedDoctorFee == null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: const [
                    Icon(Icons.info_outline, size: 18, color: Colors.teal),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Doctor fee not set by admin',
                        style: TextStyle(color: Colors.teal),
                      ),
                    ),
                  ],
                ),
              ),

            /// Reason
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: "Reason for Visit",
                    prefixIcon: Icon(Icons.description, color: Colors.teal),
                    border: InputBorder.none,
                    hintText: "Describe your symptoms",
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            /// Date + Time Pickers
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: InkWell(
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now().add(
                            const Duration(days: 1),
                          ), // ✅ Kal se shuru
                          firstDate: DateTime.now().add(
                            const Duration(days: 1),
                          ), // ✅ Aaj block
                          lastDate: DateTime(2100),
                        );
                        if (date != null) {
                          setState(() => selectedDate = date);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              color: Colors.teal,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              selectedDate == null
                                  ? "Select Date"
                                  : "${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}",
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Card(
                    child: InkWell(
                      onTap: () async {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (time != null) {
                          setState(() => selectedTime = time);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            const Icon(Icons.access_time, color: Colors.teal),
                            const SizedBox(height: 8),
                            Text(
                              selectedTime == null
                                  ? "Select Time"
                                  : selectedTime!.format(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            /// Book Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _bookAppointment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child:
                    _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.calendar_today),
                            SizedBox(width: 8),
                            Text(
                              "Book Appointment",
                              style: TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
