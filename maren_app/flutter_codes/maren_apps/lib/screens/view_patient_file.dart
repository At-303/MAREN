import 'package:flutter/material.dart';
import 'package:maren_apps/screens/appointment_page1.dart';
import 'package:maren_apps/screens/report_page.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:maren_apps/tools/segmentBar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PatientFileViewScreen extends StatefulWidget {
  final String patientId;
  final String patientName;

  const PatientFileViewScreen({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  State<PatientFileViewScreen> createState() =>
      _PatientFileViewScreenState();
}

class _PatientFileViewScreenState
    extends State<PatientFileViewScreen> {
  final _supabase = Supabase.instance.client;
  late Future<Map<String, dynamic>?> _nextAppointmentFuture;

  int index = 0;
  bool _isLoading = true;

  String _name      = '';
  String _diagnosis = '';
  String _startDate = '';
  String _fileNum   = ''; 

  List<Map<String, dynamic>> _exercises = [];

  @override
  void initState() {
    super.initState();
    _name = widget.patientName;
    _fetchData();
    _nextAppointmentFuture = _fetchNextAppointment();
  }

  Future<void> _fetchData() async {
    try {
      // 1️⃣ بيانات المريض مع fileNum
      final patientRes = await _supabase
          .from('patient')
          .select('name, fileNum')
          .eq('patient_id', widget.patientId)
          .maybeSingle();

      // 2️⃣ آخر treatment_plan
      final planRes = await _supabase
          .from('treatment_plan')
          .select('plan_id, diagnosis, start_date')
          .eq('patient_id', widget.patientId)
          .order('start_date', ascending: false)
          .limit(1)
          .maybeSingle();

      // 3️⃣ التمارين
      List<Map<String, dynamic>> exercises = [];
      if (planRes != null) {
        final exRes = await _supabase
            .from('exercise')
            .select('exercise_name, sets, reps, hold_time')
            .eq('plan_id', planRes['plan_id'].toString());

        exercises = (exRes as List)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }

      setState(() {
        _name      = patientRes?['name']              ?? widget.patientName;
        _fileNum   = patientRes?['fileNum']?.toString() ?? ''; // ✅
        _diagnosis = planRes?['diagnosis']             ?? '';
        _startDate = planRes?['start_date']            ?? '';
        _exercises = exercises;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<Map<String, dynamic>?> _fetchNextAppointment() async {
    try {
      final response = await _supabase
          .from('Appointments')
          .select()
          .eq('patient_id', widget.patientId)
          .gt('date', DateTime.now().toUtc().toIso8601String())
          .order('date', ascending: true)
          .limit(1)
          .maybeSingle();
      return response;
    } catch (e) {
      debugPrint('Error fetching appointment: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: AppColors.textBlack),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Row(
          children: [
            Icon(Icons.folder_open_outlined,
                size: 30, color: AppColors.textBlack),
            SizedBox(width: 8),
            Text('My File', style: AppTextStyles.h1),
          ],
        ),
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(bottom: Radius.circular(16)),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 25, vertical: 18),
              child: Column(
                children: [
                  SegmentBar(
                    CurrentIndex: index,
                    color: AppColors.primary,
                    onChanged: (newIndex) =>
                        setState(() => index = newIndex),
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: index == 0
                        ? _caseDetails()
                        : index == 1
                            ? ReportsPage(patientId: widget.patientId)
                            : index == 2
                                ? AppointmentPage1(
                                    userName: _name,
                                    patientId: widget.patientId,
                                  )
                                : Container(),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _caseDetails() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(25),
      ),
      child: ListView(
        children: [
          // ✅ رقم الملف
          _infoCard(
            icon: Icons.tag,
            title: 'File Number',
            subtitle: _fileNum.isEmpty ? '—' : '#$_fileNum',
          ),
          const SizedBox(height: 8),

          _infoCard(
            icon: Icons.person_outlined,
            title: _name,
            subtitle:
                _diagnosis.isEmpty ? 'No diagnosis' : _diagnosis,
          ),
          const SizedBox(height: 8),

          _infoCard(
            icon: Icons.calendar_month_outlined,
            title: 'Start Date',
            subtitle: _startDate.isEmpty
                ? '—'
                : _startDate.split('T').first,
          ),
          const SizedBox(height: 8),

          _nextAppointmentCard(),
          const SizedBox(height: 8),

          _exercisesCard(),
        ],
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.75),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Icon(icon, size: 28, color: Colors.black87),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _nextAppointmentCard() {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _nextAppointmentFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _appointmentContainer(
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return _appointmentContainer(
            child: Row(
              children: [
                const Icon(Icons.calendar_today,
                    size: 28, color: Colors.black87),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Next Appointment',
                          style: AppTextStyles.h2),
                      const SizedBox(height: 4),
                      Text(
                        'No upcoming appointments',
                        style: TextStyle(
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        final data = snapshot.data!;
        final date = DateTime.parse(data['date']);
        final type = data['type'] ?? 'Unknown';

        return _appointmentContainer(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.calendar_today,
                  size: 28, color: Colors.black87),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Next Appointment',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16)),
                    const SizedBox(height: 6),
                    Text(type,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade800)),
                    const SizedBox(height: 4),
                    Text(
                      '${date.day}/${date.month}/${date.year} - '
                      '${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _appointmentContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.75),
        borderRadius: BorderRadius.circular(24),
      ),
      child: child,
    );
  }

  Widget _exercisesCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.75),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.accessibility_new,
                  size: 28, color: Colors.black87),
              SizedBox(width: 14),
              Text('My Exercises',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 12),
          if (_exercises.isEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 42),
              child: Text(
                'No exercises assigned yet.',
                style: TextStyle(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500),
              ),
            )
          else
            ..._exercises.map(
              (ex) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.play_circle_outline,
                        size: 28, color: Colors.black87),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ex['exercise_name'] ?? '',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: Colors.black87),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Sets: ${ex['sets'] ?? '-'}  •  '
                            'Reps: ${ex['reps'] ?? '-'}  •  '
                            'Hold: ${ex['hold_time'] ?? '-'}s',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}