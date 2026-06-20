import 'package:flutter/material.dart';
import 'package:maren_apps/screens/account_specialist_page.dart';
import 'package:maren_apps/screens/appointment_page1.dart';
import 'package:maren_apps/screens/choose-exercises.dart';
import 'package:maren_apps/screens/home_page_for_specialist.dart';
import 'package:maren_apps/screens/report_page.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:maren_apps/tools/segmentBar.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PatientFileScreen extends StatefulWidget {
  final String name;
  final String diagnosis;
  final String StartDate;
  final String patientId;
  final String userName;

  const PatientFileScreen({
    super.key,
    required this.name,
    required this.diagnosis,
    required this.StartDate,
    required this.patientId,
    required this.userName,
  });

  @override
  State<PatientFileScreen> createState() => _PatientFileScreenState();
}

class _PatientFileScreenState extends State<PatientFileScreen> {
  final supabase = Supabase.instance.client;

  // ── Navigation ──
  int index = 0;

  // ── Loading ──
  bool _isLoading = true;

  // ── Patient Info ──
  String _fileNum   = '';
  String _name      = '';
  String _diagnosis = '';
  String _startDate = '';
  String _status    = '';
  String _planId    = '';

  // ── Note ──
  String _note = '';

  // ── Exercises ──
  List<Map<String, dynamic>> _exercises = [];

  // ── Files ──
  List<PlatformFile> selectedFiles    = [];
  List<String>       existingFileNames = [];

  // ── Appointment ──
  late Future<Map<String, dynamic>?> _nextAppointmentFuture;

  // ════════════════════════════════════════════════════════════════════════════
  //  LIFECYCLE
  // ════════════════════════════════════════════════════════════════════════════

  @override
  void initState() {
    super.initState();
    _name      = widget.name;
    _diagnosis = widget.diagnosis;
    _startDate = widget.StartDate;
    _nextAppointmentFuture = fetchNextAppointment();
    _loadAllData();
  }

  // ── جلب كل البيانات دفعة واحدة ──
  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    await Future.wait([
      fetchPatientData(),
      fetchExistingFiles(),
    ]);
    setState(() => _isLoading = false);
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  DATA FETCHING
  // ════════════════════════════════════════════════════════════════════════════

  Future<void> fetchPatientData() async {
    try {
      // ── بيانات المريض الأساسية ──
      final patientRes = await supabase
          .from('patient')
          .select('name, fileNum')
          .eq('patient_id', widget.patientId)
          .single();

      // ── خطة العلاج ──
      final planRes = await supabase
          .from('treatment_plan')
          .select('plan_id, diagnosis, start_date, status, notes')
          .eq('patient_id', widget.patientId)
          .order('start_date', ascending: false)
          .limit(1)
          .maybeSingle();

      String planId = '';

      setState(() {
        _name    = patientRes['name']            ?? widget.name;
        _fileNum = patientRes['fileNum']?.toString() ?? '';

        if (planRes != null) {
          planId     = planRes['plan_id']?.toString() ?? '';
          _planId    = planId;
          _diagnosis = planRes['diagnosis']  ?? widget.diagnosis;
          _startDate = planRes['start_date'] ?? widget.StartDate;
          _status    = planRes['status']     ?? '';
          _note      = planRes['notes']      ?? '';
        }
      });

      // ── التمارين المسندة ──
      if (planId.isNotEmpty) await _fetchExercises(planId);

    } catch (e) {
      debugPrint('❌ [FETCH] Patient data error: $e');
    }
  }

  Future<void> _fetchExercises(String planId) async {
    try {
      final res = await supabase
          .from('exercise')
          .select('exercise_name, sets, reps, hold_time')
          .eq('plan_id', planId);

      setState(() {
        _exercises = List<Map<String, dynamic>>.from(res as List);
      });
    } catch (e) {
      debugPrint('❌ [FETCH] Exercises error: $e');
    }
  }

  Future<Map<String, dynamic>?> fetchNextAppointment() async {
    try {
      return await supabase
          .from('Appointments')
          .select()
          .eq('patient_id', widget.patientId)
          .gt('date', DateTime.now().toUtc().toIso8601String())
          .order('date', ascending: true)
          .limit(1)
          .maybeSingle();
    } catch (e) {
      debugPrint('❌ [FETCH] Appointment error: $e');
      return null;
    }
  }

  Future<void> fetchExistingFiles() async {
    try {
      final files = await supabase.storage
          .from('Patients_files')
          .list(path: widget.patientId);
      setState(() => existingFileNames = files.map((f) => f.name).toList());
    } catch (e) {
      debugPrint('❌ [FETCH] Files error: $e');
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  SAVE / UPLOAD
  // ════════════════════════════════════════════════════════════════════════════

  // ── حفظ الملاحظة في Supabase ──
  Future<void> _saveNote(String note) async {
    setState(() => _note = note);
    try {
      if (_planId.isNotEmpty) {
        await supabase
            .from('treatment_plan')
            .update({'notes': note})
            .eq('plan_id', _planId);
      }
    } catch (e) {
      debugPrint('❌ [SAVE] Note error: $e');
    }
  }

  Future<void> _pickAndUploadFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'docx', 'zip', 'png', 'jpg', 'jpeg', 'xml', 'webp'],
    );
    if (result == null) return;

    for (final file in result.files) {
      if (file.bytes != null) {
        final path = "${widget.patientId}/${file.name}";
        await supabase.storage.from('Patients_files').uploadBinary(path, file.bytes!);
      }
    }
    setState(() => selectedFiles.addAll(result.files));
    await fetchExistingFiles();
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    int navIndex = 0;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        title: Text("Patient file", style: AppTextStyles.h1),
        leading: const Icon(Icons.folder_open_outlined, size: 35),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 18),
              child: Column(
                children: [
                  SegmentBar(
                    CurrentIndex: index,
                    color: AppColors.primary,
                    onChanged: (i) => setState(() => index = i),
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: index == 0
                        ? _buildCaseDetails()
                        : index == 1
                            ? ReportsPage(patientId: widget.patientId)
                            : index == 2
                                ? AppointmentPage1(
                                    userName: widget.userName,
                                    patientId: widget.patientId,
                                  )
                                : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: navIndex,
        onTap: (i) {
          if (i == 0) {
            Navigator.push(context, MaterialPageRoute(
              builder: (_) => PatientsPage(userName: widget.userName, specialist_id: ''),
            ));
          } else if (i == 1) {
            Navigator.push(context, MaterialPageRoute(
              builder: (_) => ChooseExerciseScreen(patientId: widget.patientId),
            )).then((_) => _loadAllData()); // ✅ تحديث بعد الرجوع
          } else if (i == 2) {
            Navigator.push(context, MaterialPageRoute(
              builder: (_) => SpecialistAccountScreen(),
            ));
          }
        },
        backgroundColor: AppColors.primary,
        selectedItemColor: const Color.fromARGB(255, 6, 6, 6),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home),                      label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.accessibility_new_outlined), label: 'Exercises'),
          BottomNavigationBarItem(icon: Icon(Icons.person),                     label: 'me'),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  CASE DETAILS
  // ════════════════════════════════════════════════════════════════════════════

  Widget _buildCaseDetails() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(25),
      ),
      child: RefreshIndicator(
        onRefresh: _loadAllData,
        child: ListView(
          children: [

            // ── رقم الملف ──
            _infoCard(
              icon: Icons.tag,
              title: 'File Number',
              subtitle: _fileNum.isEmpty ? '—' : '#$_fileNum',
            ),
            const SizedBox(height: 8),

            // ── اسم المريض + التشخيص ──
            _infoCard(
              icon: Icons.person_outlined,
              title: _name,
              subtitle: _diagnosis.isEmpty ? '—' : _diagnosis,
            ),
            const SizedBox(height: 8),

            // ── تاريخ البداية ──
            _infoCard(
              icon: Icons.calendar_month_outlined,
              title: 'Start Date',
              subtitle: _startDate.isEmpty ? '—' : _startDate,
            ),
            const SizedBox(height: 8),

            // ✅ حالة المريض من DB
            _infoCard(
              icon: Icons.medical_information_outlined,
              title: 'Status',
              subtitle: _status.isEmpty ? '—' : _status,
              subtitleColor: _statusColor(_status),
            ),
            const SizedBox(height: 8),

            // ── الموعد القادم ──
            _nextAppointmentCard(),
            const SizedBox(height: 8),

            // ── ملاحظة (تُحفظ في Supabase) ──
            ExpandableEditCard(
              icon: Icons.chat_bubble_outline,
              title: 'Note',
              value: _note,
              buttonText: 'add note',
              hint: 'Write note...',
              maxLines: 4,
              onSave: _saveNote, // ✅ يحفظ في DB
            ),
            const SizedBox(height: 8),

            // ── المرفقات ──
            _attachmentCard(),
            const SizedBox(height: 8),

            // ✅ التمارين المسندة من DB
            _exerciseCard(),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  //  WIDGETS
  // ════════════════════════════════════════════════════════════════════════════

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':    return Colors.green;
      case 'completed': return Colors.blue;
      case 'inactive':  return Colors.orange;
      default:          return Colors.grey;
    }
  }

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    Color? subtitleColor,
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
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: TextStyle(
                      color: subtitleColor ?? Colors.grey.shade700,
                      fontWeight: FontWeight.w600,
                    )),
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
          return _cardShell(child: const Center(child: CircularProgressIndicator()));
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return _cardShell(
            child: _appointmentRow(
              date: null,
              type: 'No upcoming appointments',
            ),
          );
        }

        final data = snapshot.data!;
        return _cardShell(
          child: _appointmentRow(
            date: DateTime.tryParse(data['date'] ?? ''),
            type: data['type'] ?? 'Unknown',
          ),
        );
      },
    );
  }

  Widget _appointmentRow({DateTime? date, required String type}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.calendar_today, size: 28, color: Colors.black87),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Next Appointment',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 4),
              Text(type,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey.shade800)),
              if (date != null) ...[
                const SizedBox(height: 4),
                Text(
                  "${date.day}/${date.month}/${date.year}  ${date.hour}:${date.minute.toString().padLeft(2, '0')}",
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _cardShell({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.75),
        borderRadius: BorderRadius.circular(24),
      ),
      child: child,
    );
  }

  Widget _attachmentCard() {
    final allFiles   = {...existingFileNames, ...selectedFiles.map((f) => f.name)}.toList();
    final subtitle   = allFiles.isEmpty ? 'Tap to add files/photos' : '${allFiles.length} file(s) attached';

    return InkWell(
      onTap: _pickAndUploadFiles,
      child: _cardShell(
        child: Row(
          children: [
            const Icon(Icons.attach_file, size: 28, color: Colors.black87),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Attachment',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
                  if (allFiles.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...allFiles.take(3).map((name) => Text('• $name',
                        style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis)),
                    if (allFiles.length > 3)
                      Text('+ ${allFiles.length - 3} more',
                          style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ التمارين من قاعدة البيانات
  Widget _exerciseCard() {
    return _cardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.accessibility_new, size: 28, color: Colors.black87),
                  SizedBox(width: 14),
                  Text('Exercise',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ],
              ),
              GestureDetector(
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ChooseExerciseScreen(patientId: widget.patientId),
                  ));
                  // ✅ تحديث التمارين بعد الرجوع
                  await _loadAllData();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, size: 18, color: Colors.black),
                      SizedBox(width: 6),
                      Text('add', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // ✅ قائمة التمارين من DB
          if (_exercises.isEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 42),
              child: Text('No exercises assigned yet',
                  style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
            )
          else
            ...(_exercises.map((ex) => Padding(
              padding: const EdgeInsets.only(left: 42, bottom: 8),
              child: Row(
                children: [
                  const Icon(Icons.fitness_center, size: 16, color: Colors.black54),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ex['exercise_name'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        Text(
                          'Sets: ${ex['sets'] ?? '—'}  •  Reps: ${ex['reps'] ?? '—'}  •  Hold: ${ex['hold_time'] ?? '—'}s',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ))),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  ExpandableEditCard Widget
// ════════════════════════════════════════════════════════════════════════════

class ExpandableEditCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final String value;
  final String buttonText;
  final String hint;
  final int maxLines;
  final ValueChanged<String> onSave;

  const ExpandableEditCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.buttonText,
    required this.hint,
    required this.maxLines,
    required this.onSave,
  });

  @override
  State<ExpandableEditCard> createState() => _ExpandableEditCardState();
}

class _ExpandableEditCardState extends State<ExpandableEditCard> {
  bool isEditing = false;
  late TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant ExpandableEditCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !isEditing) {
      controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.75),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(widget.icon, size: 28, color: Colors.black87),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                if (widget.value.isNotEmpty)
                  Text(widget.value,
                      style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
                Align(
                  alignment: Alignment.topRight,
                  child: InkWell(
                    onTap: () => setState(() {
                      isEditing = !isEditing;
                      controller.text = widget.value;
                    }),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(isEditing ? Icons.close : Icons.add, size: 18, color: Colors.black87),
                          const SizedBox(width: 8),
                          Text(isEditing ? 'Close' : widget.buttonText,
                              style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black87)),
                        ],
                      ),
                    ),
                  ),
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 220),
                  crossFadeState: isEditing ? CrossFadeState.showFirst : CrossFadeState.showSecond,
                  firstChild: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.grey),
                          ),
                          child: TextField(
                            controller: controller,
                            maxLines: widget.maxLines,
                            decoration: InputDecoration(
                              hintText: widget.hint,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            onPressed: () {
                              widget.onSave(controller.text.trim());
                              setState(() => isEditing = false);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.black,
                              elevation: 5,
                            ),
                            child: const Text('Save'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  secondChild: const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
