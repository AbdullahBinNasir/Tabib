// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';

// class PatientAppointmentScreen extends StatefulWidget {
//   const PatientAppointmentScreen({Key? key}) : super(key: key);

//   @override
//   _PatientAppointmentScreenState createState() => _PatientAppointmentScreenState();
// }

// class _PatientAppointmentScreenState extends State<PatientAppointmentScreen> {
//   final User? user = FirebaseAuth.instance.currentUser;

//   final TextEditingController patientNameController = TextEditingController();
//   final TextEditingController reasonController = TextEditingController();
//   String? selectedDoctor;
//   DateTime? selectedDate;
//   TimeOfDay? selectedTime;

//   // 👇 Dummy doctors list (replace with Firestore doctors if needed)
//   final List<Map<String, String>> doctors = [
//     {"id": "o9DJ8xXtB6VD4ZWozPlDuN82XAz1", "name": "Dr. Iqra"},
//     {"id": "abc123doctor", "name": "Dr. Ali"},
//   ];

//   Future<void> _bookAppointment() async {
//     if (patientNameController.text.isEmpty ||
//         reasonController.text.isEmpty ||
//         selectedDoctor == null ||
//         selectedDate == null ||
//         selectedTime == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Please fill all fields")),
//       );
//       return;
//     }

//     final doctor = doctors.firstWhere((doc) => doc['id'] == selectedDoctor);
//     final appointmentId = DateTime.now().millisecondsSinceEpoch.toString();

//     await FirebaseFirestore.instance.collection('appointments').doc(appointmentId).set({
//       "id": appointmentId,
//       "patientId": user!.uid,
//       "patientName": patientNameController.text,
//       "doctorId": doctor['id'],
//       "doctorName": doctor['name'],
//       "appointmentDate": selectedDate!.toIso8601String(),
//       "appointmentTime": selectedTime!.format(context),
//       "reason": reasonController.text,
//       "status": "pending",
//       "createdAt": DateTime.now().toIso8601String(),
//     });

//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text("Appointment booked successfully")),
//     );

//     patientNameController.clear();
//     reasonController.clear();
//     setState(() {
//       selectedDoctor = null;
//       selectedDate = null;
//       selectedTime = null;
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     if (user == null) {
//       return const Scaffold(body: Center(child: Text("Not logged in")));
//     }

//     return Scaffold(
//       appBar: AppBar(title: const Text("Book Appointment"), backgroundColor: Colors.blue),
//       body: Column(
//         children: [
//           // ---- Appointment Form ----
//           Card(
//             margin: const EdgeInsets.all(10),
//             child: Padding(
//               padding: const EdgeInsets.all(12),
//               child: Column(
//                 children: [
//                   TextField(
//                     controller: patientNameController,
//                     decoration: const InputDecoration(labelText: "Patient Name", border: OutlineInputBorder()),
//                   ),
//                   const SizedBox(height: 10),
//                   DropdownButtonFormField<String>(
//                     value: selectedDoctor,
//                     hint: const Text("Select Doctor"),
//                     items: doctors.map((doc) {
//                       return DropdownMenuItem(value: doc['id'], child: Text(doc['name']!));
//                     }).toList(),
//                     onChanged: (val) => setState(() => selectedDoctor = val),
//                     decoration: const InputDecoration(border: OutlineInputBorder()),
//                   ),
//                   const SizedBox(height: 10),
//                   TextField(
//                     controller: reasonController,
//                     maxLines: 2,
//                     decoration: const InputDecoration(labelText: "Reason", border: OutlineInputBorder()),
//                   ),
//                   const SizedBox(height: 10),
//                   Row(
//                     children: [
//                       Expanded(
//                         child: ElevatedButton(
//                           onPressed: () async {
//                             final date = await showDatePicker(
//                               context: context,
//                               initialDate: DateTime.now(),
//                               firstDate: DateTime.now(),
//                               lastDate: DateTime(2100),
//                             );
//                             if (date != null) setState(() => selectedDate = date);
//                           },
//                           child: Text(selectedDate == null
//                               ? "Pick Date"
//                               : "${selectedDate!.toLocal()}".split(' ')[0]),
//                         ),
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: ElevatedButton(
//                           onPressed: () async {
//                             final time = await showTimePicker(
//                               context: context,
//                               initialTime: TimeOfDay.now(),
//                             );
//                             if (time != null) setState(() => selectedTime = time);
//                           },
//                           child: Text(selectedTime == null ? "Pick Time" : selectedTime!.format(context)),
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 10),
//                   ElevatedButton(
//                     onPressed: _bookAppointment,
//                     style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 45)),
//                     child: const Text("Book Appointment"),
//                   ),
//                 ],
//               ),
//             ),
//           ),

//           const Divider(),

//           // ---- Show User’s Own Appointments ----
//           Expanded(
//             child: StreamBuilder<QuerySnapshot>(
//               stream: FirebaseFirestore.instance
//                   .collection('appointments')
//                   .where('patientId', isEqualTo: user!.uid) // ✅ only logged-in patient’s appointments
//                   .snapshots(),
//               builder: (context, snapshot) {
//                 if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

//                 final appointments = snapshot.data!.docs;
//                 if (appointments.isEmpty) return const Center(child: Text("No appointments yet"));

//                 return ListView.builder(
//                   itemCount: appointments.length,
//                   itemBuilder: (context, index) {
//                     final data = appointments[index].data() as Map<String, dynamic>;
//                     return Card(
//                       child: ListTile(
//                         title: Text("Doctor: ${data['doctorName']}"),
//                         subtitle: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text("Reason: ${data['reason']}"),
//                             Text("Date: ${data['appointmentDate']}"),
//                             Text("Time: ${data['appointmentTime']}"),
//                             Text("Status: ${data['status']}"),
//                           ],
//                         ),
//                       ),
//                     );
//                   },
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
