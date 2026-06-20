import 'package:flutter/material.dart';
import 'package:maren_apps/screens/account_patient_page.dart';
import 'package:maren_apps/screens/home_page_for_patient.dart';
import 'package:maren_apps/screens/perform_exercises.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReportsPage extends StatefulWidget {
  final String patientId;
   final bool showAppBar; // 👈 add this

  const ReportsPage({super.key, required this.patientId,this.showAppBar = false});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _supabase = Supabase.instance.client; // here i connect DB to my page
  List<Map<String, dynamic>> _reports =
      []; // i fatched reports and store it in list
  bool _isLoading = true; // here to check if there is more report
  String? _error; 
  bool _isCurrentPatient = false;
  
  int index =0;

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  // this method will start fatching the reports
  // i used try and catch to aviod any loading errors
  Future<void> _fetchReports() async {
    try {
      final userEmail = _supabase.auth.currentUser?.email;

      final patientData = await _supabase
          .from('patient')
          .select('patient_id')
          .eq('email', userEmail!)
          .maybeSingle();

      final data = await _supabase
          .from('report')
          .select('*, patient(*)')
          .eq('patient_id', widget.patientId)
          .order('report_id', ascending: false);

      setState(() {
        _isCurrentPatient =
            patientData != null &&
            patientData['patient_id'].toString() == widget.patientId;
        _reports = List<Map<String, dynamic>>.from(data);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar:  (_isCurrentPatient && widget.showAppBar) 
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
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text('Error: $_error'))
          : ListView(
              padding: const EdgeInsets.all(30),
              children: [
                if (_reports.isEmpty)
                  const Center(child: Text('No reports found.'))
                else
                  ..._reports.map(
                    (report) => Column(
                      children: [
                        ReportTile(
                          title:
                              'Report ${(report['report_id'] + 1).toString().padLeft(2, '0')}',
                          performanceScore:
                              ((report['performanc rate'] as num?)
                                      ?.toDouble() ??
                                  0.0) /
                              100,
                          improvementRate:
                              ((report['improvement rate'] as num?)
                                      ?.toDouble() ??
                                  0.0) /
                              100,
                          completionRate:
                              ((report['complation rate'] as num?)
                                      ?.toDouble() ??
                                  0.0) /
                              100,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
              ],
            ),
      bottomNavigationBar:  (_isCurrentPatient && widget.showAppBar) 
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
}

//  ReportTile

class ReportTile extends StatelessWidget {
  final String title;
  final double performanceScore;
  final double improvementRate;
  final double completionRate;

  const ReportTile({
    super.key,
    required this.title,
    required this.performanceScore,
    required this.improvementRate,
    required this.completionRate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExpansionTile(
        leading: const Icon(Icons.assignment_outlined),
        iconColor: Colors.black,
        title: Text(title, style: AppTextStyles.h2),
        childrenPadding: const EdgeInsets.all(20),
        children: [
          ProgressItem(label: "Performance Score", percent: performanceScore),
          const SizedBox(height: 12),
          ProgressItem(label: "Improvement Rate", percent: improvementRate),
          const SizedBox(height: 12),
          ProgressItem(label: "Completion Rate", percent: completionRate),
        ],
      ),
    );
  }
}

//  ProgressItem

class ProgressItem extends StatelessWidget {
  final String label;
  final double percent;

  const ProgressItem({super.key, required this.label, required this.percent});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: SizedBox(
              width: 50,
              height: 50,
              child: CircularProgressIndicator(
                color: AppColors.background,
                value: percent,
                strokeWidth: 6,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(child: Text(label, style: AppTextStyles.body)),
        Text("${(percent * 100).toInt()} %", style: AppTextStyles.h2),
      ],
    );
  }
}
