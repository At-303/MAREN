import 'package:flutter/material.dart';
import 'package:maren_apps/screens/account_specialist_page.dart';
import 'package:maren_apps/screens/choose-exercises.dart';
import 'package:maren_apps/screens/home_page_for_specialist.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddPatientScreen extends StatefulWidget {
  final String userName;
  const AddPatientScreen({super.key, required this.userName});

  @override
  State<AddPatientScreen> createState() => _AddPatientScreenState();
}

class _AddPatientScreenState extends State<AddPatientScreen> {
  final supabase = Supabase.instance.client;

  // ✅ فقط ثلاثة حقول
  final TextEditingController fileNumController   = TextEditingController();
  final TextEditingController diagnosisController = TextEditingController();
  final TextEditingController startDateController = TextEditingController();

  int index = 0;
  String _specialistId = '';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = supabase.auth.currentUser;
    if (user != null) _specialistId = user.id;
  }

  @override
  void dispose() {
    fileNumController.dispose();
    diagnosisController.dispose();
    startDateController.dispose();
    super.dispose();
  }

  // ── اختيار تاريخ ──────────────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.black87,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      startDateController.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  // ── إضافة المريض ──────────────────────────────────────────────────────────
  Future<void> _addPatient() async {
    final fileNumText = fileNumController.text.trim();
    final diagnosis   = diagnosisController.text.trim();
    final startDate   = startDateController.text.trim();

    if (fileNumText.isEmpty) {
      _showSnack('Please enter the patient file number.', Colors.orange);
      return;
    }

    final fileNum = int.tryParse(fileNumText);
    if (fileNum == null) {
      _showSnack('File number must be a valid number.', Colors.orange);
      return;
    }

    if (diagnosis.isEmpty) {
      _showSnack('Please enter the diagnosis.', Colors.orange);
      return;
    }

    if (startDate.isEmpty) {
      _showSnack('Please select the start date.', Colors.orange);
      return;
    }

    if (_specialistId.isEmpty) {
      _showSnack('Error: Specialist not logged in.', Colors.red);
      return;
    }

    setState(() => _isSaving = true);

    try {
      // 1️⃣ البحث عن المريض بالـ fileNum
      final patientRes = await supabase
          .from('patient')
          .select('patient_id, name')
          .eq('fileNum', fileNum)
          .maybeSingle();

      if (patientRes == null) {
        _showSnack('No patient found with file number $fileNum.', Colors.red);
        setState(() => _isSaving = false);
        return;
      }

      final patientId   = patientRes['patient_id'];
      final patientName = patientRes['name'] ?? '';

      // 2️⃣ التحقق إذا كان المريض مرتبطاً بالأخصائي مسبقاً
      final existingLink = await supabase
          .from('patient_specialist')
          .select()
          .eq('specialist_id', _specialistId)
          .eq('patient_id', patientId)
          .maybeSingle();

      if (existingLink == null) {
        // ربط المريض بالأخصائي
        await supabase.from('patient_specialist').insert({
          'specialist_id': _specialistId,
          'patient_id':    patientId,
        });
      }

      // 3️⃣ إنشاء treatment_plan
      await supabase.from('treatment_plan').insert({
        'start_date': startDate,
        'diagnosis':  diagnosis,
        'patient_id': patientId,
      });

      _showSnack(
        'Patient "$patientName" added successfully!',
        const Color(0xFF8EC8D2),
      );

      fileNumController.clear();
      diagnosisController.clear();
      startDateController.clear();
    } catch (e) {
      debugPrint('ERROR: $e');
      _showSnack('Error: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        ),
        title: const Row(
          children: [
            Icon(Icons.person_add_outlined, size: 35),
            SizedBox(width: 15),
            Text('Add Patient', style: AppTextStyles.h1),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (i) {
          setState(() => index = i);
          if (i == 0) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PatientsPage(
                  userName: widget.userName,
                  specialist_id: _specialistId,
                ),
              ),
            );
          } else if (i == 1) {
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
        selectedItemColor: Colors.black,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 35),
            Container(
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 25, vertical: 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── عنوان ──
                    const Row(
                      children: [
                        Icon(Icons.folder_open_outlined, size: 24),
                        SizedBox(width: 8),
                        Text(
                          'Patient Information',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ── رقم الملف ──
                    _buildLabel('Patient File Number'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: fileNumController,
                      hint: 'e.g. 1234',
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.tag,
                    ),
                    const SizedBox(height: 20),

                    // ── التشخيص ──
                    _buildLabel('Diagnosis'),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: diagnosisController,
                      hint: 'e.g. Back pain',
                      prefixIcon: Icons.medical_information_outlined,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 20),

                    // ── تاريخ البداية ──
                    _buildLabel('Start Date'),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _pickDate,
                      child: AbsorbPointer(
                        child: _buildTextField(
                          controller: startDateController,
                          hint: 'Select date',
                          prefixIcon: Icons.calendar_today_outlined,
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),

                    // ── زر ADD ──
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _addPatient,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.black87,
                                ),
                              )
                            : const Text(
                                'ADD PATIENT',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    IconData? prefixIcon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.background,
        hintText: hint,
        hintStyle: AppTextStyles.body,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, size: 20, color: Colors.black54)
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              BorderSide(color: AppColors.secondary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 14),
      ),
    );
  }
}