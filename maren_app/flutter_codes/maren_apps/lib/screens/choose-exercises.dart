import 'package:flutter/material.dart';
import 'package:maren_apps/screens/account_specialist_page.dart';
import 'package:maren_apps/screens/home_page_for_specialist.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

//  Models

class ExerciseModel {
  final String name;
  final String video;
  final String category;

  ExerciseModel({
    required this.name,
    required this.video,
    required this.category,
  });
}

//  Main Screen

class ChooseExerciseScreen extends StatefulWidget {
  final String patientId;

  const ChooseExerciseScreen({super.key, this.patientId = ''});

  @override
  State<ChooseExerciseScreen> createState() => _ChooseExerciseScreenState();
}

class _ChooseExerciseScreenState extends State<ChooseExerciseScreen> {
  final _supabase = Supabase.instance.client;

  int _navIndex = 1; // الصفحة الحالية هي Exercises

  bool get _isViewOnly => widget.patientId.trim().isEmpty;

  final Map<String, List<ExerciseModel>> _exercisesByCategory = {
    'Knee Exercises': [
      ExerciseModel(name: 'Knee Extension',       video: 'cam0.mp4',  category: 'Knee Exercises'),
      ExerciseModel(name: 'Knee Flexion',          video: 'cam1.mp4',  category: 'Knee Exercises'),
      ExerciseModel(name: 'Knee abduction',        video: 'cam2.mp4',  category: 'Knee Exercises'),
      ExerciseModel(name: 'Straight Leg Raise',    video: 'cam3.mp4',  category: 'Knee Exercises'),
      ExerciseModel(name: 'Cat Stretch',           video: 'cam4.mp4',  category: 'Knee Exercises'),
      ExerciseModel(name: "Child's Pose",          video: 'cam5.mp4',  category: 'Knee Exercises'),
      ExerciseModel(name: 'Pelvic Tilt',           video: 'cam6.mp4',  category: 'Knee Exercises'),
      ExerciseModel(name: 'Knee to Chest Stretch', video: 'cam7.mp4',  category: 'Knee Exercises'),
    ],
    'Elbow Exercises': [
      ExerciseModel(name: 'Elbow Flexion',  video: 'cam15.mp4', category: 'Elbow Exercises'),
      ExerciseModel(name: 'Elbow Extension',video: 'cam11.mp4', category: 'Elbow Exercises'),
    ],
    'Shoulder Exercises': [
      ExerciseModel(name: 'Shoulder Flexion',  video: 'cam10.mp4', category: 'Shoulder Exercises'),
      ExerciseModel(name: 'Shoulder Rotation', video: 'cam11.mp4', category: 'Shoulder Exercises'),
    ],
    'Hip Exercises': [
      ExerciseModel(name: 'Hip Abduction', video: 'cam12.mp4', category: 'Hip Exercises'),
      ExerciseModel(name: 'Hip Extension',  video: 'cam13.mp4', category: 'Hip Exercises'),
    ],
    'Back/Core Exercises': [
      ExerciseModel(name: 'Plank',    video: 'cam14.mp4', category: 'Back/Core Exercises'),
      ExerciseModel(name: 'Dead Bug', video: 'cam15.mp4', category: 'Back/Core Exercises'),
    ],
    'Full body Exercises': [
      ExerciseModel(name: 'Sit To Stand', video: 'cam0.mp4', category: 'Full body Exercises'),
      ExerciseModel(name: 'Sit',          video: 'cam1.mp4', category: 'Full body Exercises'),
    ],
  };

  final Map<String, Map<String, int>> _assignedExercises = {};

  void _openCategory(String categoryName) {
    final exercises = _exercisesByCategory[categoryName] ?? [];
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExerciseCategoryScreen(
          categoryName: categoryName,
          exercises: exercises,
          assignedExercises: _assignedExercises,
          onAssign: (name, values) {
            setState(() => _assignedExercises[name] = values);
          },
          onRemove: (name) {
            setState(() => _assignedExercises.remove(name));
          },
          patientId: widget.patientId,
          supabase: _supabase,
          exercisesByCategory: _exercisesByCategory,
          isViewOnly: _isViewOnly,
        ),
      ),
    );
  }

  void _onNavTap(int i) {
    if (i == _navIndex) return;
    setState(() => _navIndex = i);

    if (i == 0) {
      // الرجوع للصفحة الرئيسية
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => PatientsPage(
            userName: '',
            specialist_id: _supabase.auth.currentUser?.id ?? '',
          ),
        ),
        (route) => false,
      );
    } else if (i == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SpecialistAccountScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = _exercisesByCategory.keys.toList();

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: _buildAppBar('Choose Exercise'),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isViewOnly)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 18, color: Colors.black54),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Open a patient file to assign exercises.',
                        style: TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                    ),
                  ],
                ),
              ),
            _buildCategoryPill('Exercises'),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.0,
                ),
                itemCount: categories.length,
                itemBuilder: (ctx, i) => _CategoryCard(
                  label: categories[i],
                  onTap: () => _openCategory(categories[i]),
                ),
              ),
            ),
          ],
        ),
      ),
      //  Bottom Navigation Bar 
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: _onNavTap,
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

//  Category Screen

class ExerciseCategoryScreen extends StatefulWidget {
  final String categoryName;
  final List<ExerciseModel> exercises;
  final Map<String, Map<String, int>> assignedExercises;
  final Function(String, Map<String, int>) onAssign;
  final Function(String) onRemove;
  final String patientId;
  final SupabaseClient supabase;
  final Map<String, List<ExerciseModel>> exercisesByCategory;
  final bool isViewOnly;

  const ExerciseCategoryScreen({
    super.key,
    required this.categoryName,
    required this.exercises,
    required this.assignedExercises,
    required this.onAssign,
    required this.onRemove,
    required this.patientId,
    required this.supabase,
    required this.exercisesByCategory,
    required this.isViewOnly,
  });

  @override
  State<ExerciseCategoryScreen> createState() => _ExerciseCategoryScreenState();
}

class _ExerciseCategoryScreenState extends State<ExerciseCategoryScreen> {
  void _openSettings(ExerciseModel exercise) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExerciseSettingsScreen(
          exercise: exercise,
          initialValues: widget.assignedExercises[exercise.name],
          onConfirm: (values) => widget.onAssign(exercise.name, values),
          onRemove: () => widget.onRemove(exercise.name),
          patientId: widget.patientId,
          supabase: widget.supabase,
          exercisesByCategory: widget.exercisesByCategory,
          isViewOnly: widget.isViewOnly,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: _buildAppBar('Choose Exercise'),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCategoryPill(widget.categoryName),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.0,
                ),
                itemCount: widget.exercises.length,
                itemBuilder: (ctx, i) {
                  final ex = widget.exercises[i];
                  return _ExerciseVideoCard(
                    exercise: ex,
                    isAssigned: widget.assignedExercises.containsKey(ex.name),
                    onTap: () => _openSettings(ex),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//  Settings Screen

class ExerciseSettingsScreen extends StatefulWidget {
  final ExerciseModel exercise;
  final Map<String, int>? initialValues;
  final Function(Map<String, int>) onConfirm;
  final VoidCallback onRemove;
  final String patientId;
  final SupabaseClient supabase;
  final Map<String, List<ExerciseModel>> exercisesByCategory;
  final bool isViewOnly;

  const ExerciseSettingsScreen({
    super.key,
    required this.exercise,
    required this.initialValues,
    required this.onConfirm,
    required this.onRemove,
    required this.patientId,
    required this.supabase,
    required this.exercisesByCategory,
    required this.isViewOnly,
  });

  @override
  State<ExerciseSettingsScreen> createState() => _ExerciseSettingsScreenState();
}

class _ExerciseSettingsScreenState extends State<ExerciseSettingsScreen> {
  late int _sets;
  late int _reps;
  late int _holdTime;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _sets     = widget.initialValues?['sets']     ?? 3;
    _reps     = widget.initialValues?['reps']     ?? 3;
    _holdTime = widget.initialValues?['holdTime'] ?? 30;
  }

  Future<void> _add() async {
    final pid = widget.patientId.trim();
    if (pid.isEmpty) {
      _showSnack('Open a patient file first to assign this exercise.', Colors.orange);
      return;
    }

    final specialistId = widget.supabase.auth.currentUser?.id;
    if (specialistId == null) {
      _showSnack('Error: Specialist not logged in.', Colors.red);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final existingPlan = await widget.supabase
          .from('treatment_plan')
          .select('plan_id')
          .eq('patient_id', pid)
          .order('start_date', ascending: false)
          .limit(1)
          .maybeSingle();

      if (existingPlan == null) {
        _showSnack('Error: No treatment plan found for this patient.', Colors.red);
        setState(() => _isSaving = false);
        return;
      }

      final String planId = existingPlan['plan_id'] as String;

      await widget.supabase.from('exercise').insert({
        'plan_id':       planId,
        'video':         widget.exercise.video,
        'exercise_name': widget.exercise.name,
        'sets':          _sets,
        'reps':          _reps,
        'hold_time':     _holdTime.toString(),
        'duration':      _holdTime * _reps * _sets,
      });

      widget.onConfirm({'sets': _sets, 'reps': _reps, 'holdTime': _holdTime});

      if (mounted) {
        _showSnack('Exercise assigned successfully!', const Color(0xFFA8D5E5));
        Navigator.pop(context);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) _showSnack('Error: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: _buildAppBar('Choose Exercise'),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCategoryPill('Exercises'),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFD2EBEF),
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _buildCounterRow(
                    label: 'Sets',
                    value: _sets,
                    unit: '',
                    onInc: () => setState(() => _sets++),
                    onDec: () => setState(() { if (_sets > 1) _sets--; }),
                  ),
                  const SizedBox(height: 16),
                  _buildCounterRow(
                    label: 'Repetition',
                    value: _reps,
                    unit: '',
                    onInc: () => setState(() => _reps++),
                    onDec: () => setState(() { if (_reps > 1) _reps--; }),
                  ),
                  const SizedBox(height: 16),
                  _buildCounterRow(
                    label: 'Hold Time',
                    value: _holdTime,
                    unit: 's',
                    onInc: () => setState(() => _holdTime += 5),
                    onDec: () => setState(() { if (_holdTime > 5) _holdTime -= 5; }),
                  ),
                  const SizedBox(height: 28),

                  if (!widget.isViewOnly)
                    _isSaving
                        ? const CircularProgressIndicator()
                        : ElevatedButton.icon(
                            onPressed: _add,
                            icon: const Icon(Icons.add, color: Colors.black87),
                            label: const Text(
                              'add',
                              style: TextStyle(
                                color: Colors.black87,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF8EC8D2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              elevation: 0,
                            ),
                          )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.shade300, width: 1),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.info_outline, size: 18, color: Colors.orange),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Open a patient file to assign this exercise.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: Colors.orange),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCounterRow({
    required String label,
    required int value,
    required String unit,
    required VoidCallback onInc,
    required VoidCallback onDec,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
            ),
          ),
          _CounterButton(icon: Icons.add,    onTap: onInc),
          const SizedBox(width: 12),
          SizedBox(
            width: 42,
            child: Text(
              '$value$unit',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          _CounterButton(icon: Icons.remove, onTap: onDec),
        ],
      ),
    );
  }
}

//  Shared Widgets

PreferredSizeWidget _buildAppBar(String title) {
  return AppBar(
    backgroundColor: AppColors.primary,
    elevation: 0,
    automaticallyImplyLeading: true,
    iconTheme: const IconThemeData(color: Colors.black),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
    ),
    title: Row(
      children: [
        const Icon(Icons.accessibility_new_outlined, color: Colors.black, size: 26),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ],
    ),
  );
}

Widget _buildCategoryPill(String label) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Center(
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
  );
}

class _CategoryCard extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _CategoryCard({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.play_arrow_outlined, size: 36, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseVideoCard extends StatefulWidget {
  final ExerciseModel exercise;
  final bool isAssigned;
  final VoidCallback onTap;

  const _ExerciseVideoCard({
    required this.exercise,
    required this.isAssigned,
    required this.onTap,
  });

  @override
  State<_ExerciseVideoCard> createState() => _ExerciseVideoCardState();
}

class _ExerciseVideoCardState extends State<_ExerciseVideoCard> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset('videos/${widget.exercise.video}')
      ..initialize().then((_) {
        if (mounted) setState(() {});
      });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: widget.isAssigned
              ? const Color(0xFF8EC8D2).withOpacity(0.35)
              : const Color(0xFFD2EBEF),
          borderRadius: BorderRadius.circular(20),
          border: widget.isAssigned
              ? Border.all(color: const Color(0xFF8EC8D2), width: 2)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                child: (_controller != null && _controller!.value.isInitialized)
                    ? GestureDetector(
                        onTap: () => setState(() {
                          _controller!.value.isPlaying
                              ? _controller!.pause()
                              : _controller!.play();
                        }),
                        child: AspectRatio(
                          aspectRatio: _controller!.value.aspectRatio,
                          child: VideoPlayer(_controller!),
                        ),
                      )
                    : const Center(
                        child: Icon(Icons.play_arrow_outlined, size: 40, color: Colors.black45),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Text(
                widget.exercise.name,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CounterButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CounterButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 135, 227, 241),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: Colors.black87),
      ),
    );
  }
}