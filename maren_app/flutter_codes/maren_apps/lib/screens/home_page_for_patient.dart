import 'package:flutter/material.dart';
import 'package:maren_apps/screens/account_patient_page.dart';
import 'package:maren_apps/screens/perform_exercises.dart';
import 'package:maren_apps/screens/report_page.dart';
import 'package:maren_apps/screens/view_patient_file.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maren_apps/screens/appointment_page1.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  final _supabase = Supabase.instance.client;
  int index = 0; //# for BottomNavigationBar
  int _selectedItem = -1;
  bool _isLoading = true;

  String _patientName = '';
  String _patientId = '';

  @override
  void initState() {
    super.initState();
    _fetchPatientData();
  }

  Future<void> _fetchPatientData() async {
    final userEmail = _supabase.auth.currentUser?.email ?? '';
    if (userEmail.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final patientRes = await _supabase
          .from('patient')
          .select('patient_id, name')
          .eq('email', userEmail)
          .maybeSingle();

      if (patientRes != null) {
        _patientId = patientRes['patient_id'].toString();
        _patientName = patientRes['name'] ?? '';
      }

      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('Error: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white, //#
      // remove preferredSize
      appBar:  AppBar(
          backgroundColor: AppColors.primary,
          titleSpacing: 25,
          automaticallyImplyLeading: false,
          title: Text(
            _isLoading ? 'Welcome back,' : 'Welcome back, $_patientName',
            style: const TextStyle(
              color: Colors.black,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          leading: const Padding(
            padding: EdgeInsets.only(left: 12),
            child: Icon(Icons.waving_hand_outlined, color: Colors.black),
          ),
        ),
      
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              children: [
                _HomeTab(
                  patientName: _patientName,
                  patientId: _patientId,
                  selectedItem: _selectedItem,
                  onMenuTap: (i) => setState(() => _selectedItem = i),
                ),
                const PerformExerciseScreen(),
                const PatientAccountScreen(),
              ],
            ),

      // اضفت هذا بس عشان توحيد التصميم
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (i) {
          setState(() => index = i);
          if(i==0){
            return;
          }
          if (i == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PerformExerciseScreen()),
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
      ),
    );
  }
}

// ─── Home Tab ──────────────────────────
// شلت البحث و اضفت انقال الى تقرير
class _HomeTab extends StatelessWidget {
  final String patientName;
  final String patientId;
  final int selectedItem;
  final Function(int) onMenuTap;

  const _HomeTab({
    required this.patientName,
    required this.patientId,
    required this.selectedItem,
    required this.onMenuTap,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(30),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(40),
            ),
            child: Column(
              children: [
                // 1. Account
                _MenuItem(
                  icon: Icons.account_circle_sharp,
                  label: 'Account',
                  isSelected: selectedItem == 0,
                  onTap: () {
                    onMenuTap(0);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PatientAccountScreen(),
                      ),
                    );
                  },
                ),

                // 2. Exercise
                _MenuItem(
                  icon: Icons.accessibility_sharp,
                  label: 'Exercise',
                  isSelected: selectedItem == 1,
                  onTap: () {
                    onMenuTap(1);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PerformExerciseScreen(),
                      ),
                    );
                  },
                ),

                // 3. Reports
                _MenuItem(
                  icon: Icons.paste_sharp,
                  label: 'Reports',
                  isSelected: selectedItem == 2,
                  onTap: () {
                    onMenuTap(2);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>  ReportsPage(patientId: patientId,showAppBar: true),
                        ),
                    );
                  },
                ),

                // 4. Appointments
                _MenuItem(
                  icon: Icons.alarm,
                  label: 'Appointments',
                  isSelected: selectedItem == 3,
                  onTap: () {
                    onMenuTap(3);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AppointmentPage1(
                          userName: patientName,
                          patientId: patientId,
                          showAppBar: true
                        ),
                      ),
                    );
                  },
                ),

                // 5. My File
                _MenuItem(
                  icon: Icons.folder_open_outlined,
                  label: 'My File',
                  isSelected: selectedItem == 4,
                  onTap: () {
                    onMenuTap(4);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PatientFileViewScreen(
                          patientId: patientId,
                          patientName: patientName,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Menu Item ────────────────────

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Row(
          children: [
            Icon(icon, size: 26, color: Colors.black87),
            const SizedBox(width: 14),
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
