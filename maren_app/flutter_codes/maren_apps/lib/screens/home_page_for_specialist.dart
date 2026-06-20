import 'package:flutter/material.dart';
import 'package:maren_apps/screens/Add_patient_Screen.dart';
import 'package:maren_apps/screens/Patient_File_Screen.dart';
import 'package:maren_apps/screens/account_specialist_page.dart';
import 'package:maren_apps/screens/choose-exercises.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PatientsPage extends StatefulWidget {
  final String userName;
  final String specialist_id;

  const PatientsPage({
    super.key,
    required this.userName,
    required this.specialist_id,
  });

  @override
  State<PatientsPage> createState() => _PatientsPageState();
}

class Patient {
  final String id;
  final String name;
  final bool hasNotification;

  Patient({
    required this.id,
    required this.name,
    required this.hasNotification,
  });
}

class _PatientsPageState extends State<PatientsPage> {
  final searchController = TextEditingController();
  String searchQuery = '';
  int index = 0;

  //  List مباشرة بدلاً من Future
  List<Patient> _patients = [];
  bool _isLoading = true;

  //  جلب specialist_id من Auth دائماً
  String get _specialistId {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    return uid ?? widget.specialist_id;
  }

  @override
  void initState() {
    super.initState();
    _fetchPatients();
  }

  Future<void> _fetchPatients() async {
    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client
          .from('patient_specialist')
          .select('patient(name, patient_id, has_notification)')
          .eq('specialist_id', _specialistId);

      final data = response as List;

      final patients = data.map((e) {
        final patient = e['patient'];
        return Patient(
          id: patient['patient_id'].toString(),
          name: patient['name'] ?? '',
          hasNotification: patient['has_notification'] ?? false,
        );
      }).toList();

      setState(() {
        _patients = patients;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('ERROR: $e');
      setState(() => _isLoading = false);
    }
  }

  void searchPatient(String value) {
    setState(() => searchQuery = value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        title: Text(
          "Welcome back, ${widget.userName}",
          style: AppTextStyles.h1,
        ),
        leading: const Icon(Icons.waving_hand_outlined),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          //  السحب للتحديث
          onRefresh: _fetchPatients,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 20),
                MyFileBox(userName: widget.userName),
                const SizedBox(height: 25),
                Expanded(
                  child: MyPatientBox(
                    patients: _patients,
                    isLoading: _isLoading,
                    searchQuery: searchQuery,
                    searchController: searchController,
                    onSearch: searchPatient,
                    userName: widget.userName,
                    //  إعادة جلب البيانات بعد الرجوع من ملف المريض
                    onPatientTap: (patient) async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PatientFileScreen(
                            name: patient.name,
                            diagnosis: '',
                            StartDate: '',
                            patientId: patient.id,
                            userName: widget.userName,
                          ),
                        ),
                      );
                      //إعادة جلب البيانات بعد الرجوع
                      _fetchPatients();
                    },
                    onAddTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              AddPatientScreen(userName: widget.userName),
                        ),
                      );
                      // إعادة جلب بعد إضافة مريض جديد
                      _fetchPatients();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    bottomNavigationBar: BottomNavigationBar(
  currentIndex: index,
  onTap: (i) {
    setState(() => index = i);
    if (i == 1) {
      //  يفتح قائمة التمارين بدون patientId = عرض فقط
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ChooseExerciseScreen(),
        ),
      );
    } else if (i == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SpecialistAccountScreen()),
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
    BottomNavigationBarItem(icon: Icon(Icons.person), label: 'me'),
  ],
),
    );
  }
}

//  Widget My File 

class MyFileBox extends StatelessWidget {
  const MyFileBox({super.key, required this.userName});
  final String userName;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => SpecialistAccountScreen()),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(15),
                topRight: Radius.circular(15),
              ),
            ),
            child: const Text("My file", style: AppTextStyles.h2),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.only(
                topRight: Radius.circular(15),
                bottomLeft: Radius.circular(15),
                bottomRight: Radius.circular(15),
              ),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person),
                ),
                const SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Specialist", style: AppTextStyles.h2),
                    Text("  Dr.$userName", style: AppTextStyles.h2),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

//  Widget My Patient Box 

class MyPatientBox extends StatelessWidget {
  final List<Patient> patients;
  final bool isLoading;
  final String searchQuery;
  final TextEditingController searchController;
  final Function(String) onSearch;
  final String userName;
  final Function(Patient) onPatientTap;
  final VoidCallback onAddTap;

  const MyPatientBox({
    super.key,
    required this.patients,
    required this.isLoading,
    required this.searchQuery,
    required this.searchController,
    required this.onSearch,
    required this.userName,
    required this.onPatientTap,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(15),
              topRight: Radius.circular(15),
            ),
          ),
          child: const Text("My patient", style: AppTextStyles.h2),
        ),
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(15),
                bottomRight: Radius.circular(15),
                topRight: Radius.circular(15),
              ),
            ),
            child: Column(
              children: [
                // Search Field
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearch,
                    decoration: const InputDecoration(
                      hintText: "Patient Name",
                      border: InputBorder.none,
                      suffixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Patient List
                Expanded(
                  child: isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : patients.isEmpty
                          ? const Center(child: Text("No patients found"))
                          : ListView.builder(
                              itemCount: patients
                                  .where((p) => p.name
                                      .toLowerCase()
                                      .contains(searchQuery.toLowerCase()))
                                  .length,
                              itemBuilder: (context, i) {
                                final filtered = patients
                                    .where((p) => p.name
                                        .toLowerCase()
                                        .contains(searchQuery.toLowerCase()))
                                    .toList()
                                  ..sort((a, b) =>
                                      (b.hasNotification ? 1 : 0) -
                                      (a.hasNotification ? 1 : 0));

                                final patient = filtered[i];
                                return InkWell(
                                  onTap: () => onPatientTap(patient),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    child: Row(
                                      children: [
                                        Icon(
                                          patient.hasNotification
                                              ? Icons.notifications
                                              : Icons.notifications_none,
                                          size: 22,
                                        ),
                                        const SizedBox(width: 12),
                                        const CircleAvatar(
                                          radius: 12,
                                          backgroundColor: Colors.white24,
                                          child: Icon(Icons.person,
                                              size: 14,
                                              color: AppColors.white),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          patient.name,
                                          style: const TextStyle(fontSize: 16),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                ),

                // Add Button
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: onAddTap,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: const Icon(
                      Icons.add,
                      size: 32,
                      color: AppColors.textBlack,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}