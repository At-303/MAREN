import 'package:flutter/material.dart';
import 'package:maren_apps/screens/account_patient_page.dart';
import 'package:maren_apps/screens/appointment_page2.dart';
import 'package:maren_apps/screens/home_page_for_patient.dart';
import 'package:maren_apps/screens/perform_exercises.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppointmentPage1 extends StatefulWidget {
  final String userName;
  final String patientId;
  final bool showAppBar; // 👈 add this
  const AppointmentPage1({
    super.key,
    required this.userName,
    required this.patientId,
    this.showAppBar = false,
  });
  @override
  State<AppointmentPage1> createState() => _AppointmentPage1();
}

class _AppointmentPage1 extends State<AppointmentPage1> {
  // i change this
  final _supabase = Supabase.instance.client;
  bool _isCurrentPatient = false;
  

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  Future<void> _fetchReports() async {
    try {
      final userEmail = _supabase.auth.currentUser?.email;

      final patientData = await _supabase
          .from('patient')
          .select('patient_id')
          .eq('email', userEmail!)
          .maybeSingle();
      setState(() {
        _isCurrentPatient =
            patientData != null &&
            patientData['patient_id'].toString() == widget.patientId;
      });
    } catch (e) {
      setState(() {
        e.toString();
      });
    }
  }

  // to here
  String? _selectedAppointmentType;

  int index = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      // i add optional appber
      appBar: (_isCurrentPatient && widget.showAppBar)
          ? AppBar(
              backgroundColor: AppColors.primary,
              elevation: 0,
              title: Text("Patient file", style: AppTextStyles.h1),
              leading: const Icon(Icons.folder_open_outlined, size: 35),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(16),
                ),
              ),
            )
          : null, // AppBar is optional in Scaffold, so null hides it
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(children: [_buildAppointmentsContent()]),
      ),
      bottomNavigationBar: (_isCurrentPatient && widget.showAppBar)
          ? BottomNavigationBar(
              currentIndex: index,
              onTap: (i) {
                setState(() => index = i);
                if (i == 0) {
                   Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PatientHomeScreen()),
            );
                }
                if (i == 1) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PerformExerciseScreen(),
                    ),
                  );
                } else if (i == 2) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => PatientAccountScreen()),
                  );
                }
              },
              backgroundColor: AppColors.primary,
              selectedItemColor: const Color.fromARGB(255, 6, 6, 6),
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
                BottomNavigationBarItem(
                  icon: Icon(Icons.accessibility_new_outlined),
                  label: 'Exercises',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person),
                  label: 'me',
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildAppointmentsContent() {
    return Column(
      children: [
        const SizedBox(height: 19),
        const Text('Request Appointment', style: AppTextStyles.h1),
        const SizedBox(height: 25),
        _buildAppointmentButton(text: 'Online Appointments', type: 'online'),
        const SizedBox(height: 15),
        _buildAppointmentButton(
          text: 'Home Specialist Appointments',
          type: 'home',
        ),
      ],
    );
  }

  Widget _buildAppointmentButton({required String text, required String type}) {
    final isSelected = _selectedAppointmentType == type;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedAppointmentType = type;
        });
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AppointmentPage2(
              userName: widget.userName,
              patientId: widget.patientId,
              type: type,
            ),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.secondary : AppColors.primary,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(text, textAlign: TextAlign.center, style: AppTextStyles.h2),
      ),
    );
  }
}
