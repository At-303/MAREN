import 'package:flutter/material.dart';
import 'package:maren_apps/screens/account_patient_page.dart';
import 'package:maren_apps/screens/home_page_for_patient.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:camera/camera.dart';
import 'package:maren_apps/tools/app_theme.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:maren_apps/tools/pose_api_service.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

class PerformExerciseScreen extends StatefulWidget {
  const PerformExerciseScreen({super.key});

  @override
  State<PerformExerciseScreen> createState() => _PerformExerciseScreenState();
}

class _PerformExerciseScreenState extends State<PerformExerciseScreen>
    with TickerProviderStateMixin {
  //  Supabase
  final _supabase = Supabase.instance.client;

  //  Data
  List<Map<String, dynamic>> _assignedExercises = [];
  Map<String, dynamic>? _selected;

  //  Controllers
  VideoPlayerController? _videoController;
  CameraController? _cameraController;
  Timer? _timer;
  Timer? _alertTimer;

  //  Alert Animation
  late AnimationController _alertAnimController;
  late Animation<double> _alertAnim;

  //  State Flags
  bool _loading = true;
  bool _started = false;
  bool _videoLoading = false;
  bool _cameraReady = false;
  bool _isProcessing = false;
  bool _isApiLoading = false;
  bool _isSpeaking = false;

  //  Timer State
  bool _isRunning = false;
  bool _exerciseDone = false;
  bool _restMode = false;
  int _currentSet = 1;
  int _currentRep = 1;
  int _secondsLeft = 0;
  static const int _restSeconds = 10;

  //  AI & Pose Detection
  PoseDetector? _poseDetector;
  final List<List<PoseLandmark>> _sequence = [];
  final PoseApiService _apiService = PoseApiService();
  final FlutterTts _flutterTts = FlutterTts();
  int _frameCount = 0;

  //  Feedback
  String _apiFeedback = "Position yourself in front of the camera...";
  Color _feedbackColor = Colors.grey;
  String _lastSpokenFeedback = '';

  //  Alert Overlay
  bool _showAlert = false;
  String _alertMessage = '';
  Color _alertColor = Colors.red;
  IconData _alertIcon = Icons.cancel;

  //  Navigation
  int _navIndex = 1;

  //  Tracking
  int _correctCount = 0;
  int _incorrectCount = 0;
  bool _isSavingReport = false;

  //  Getters
  int get _totalSets => int.tryParse(_selected?['sets'].toString() ?? '3') ?? 3;
  int get _totalReps => int.tryParse(_selected?['reps'].toString() ?? '3') ?? 3;
  int get _holdSeconds =>
      int.tryParse(_selected?['hold_time'].toString() ?? '30') ?? 30;

  double get _progress {
    if (_restMode) return _restSeconds > 0 ? _secondsLeft / _restSeconds : 0;
    return _holdSeconds > 0 ? _secondsLeft / _holdSeconds : 0;
  }

  //  Exercise Mapping
  static const Map<String, int> _exerciseMapping = {
    'Knee Extension': 1,
    'Knee Flexion': 2,
    'Knee abduction': 3,
    'Straight Leg Raise': 4,
    ' Stretch': 5,
    "Child's Pose": 6,
    'Pelvic Tilt': 7,
    'Knee to Chest Stretch': 8,
    'Shoulder Flexion': 5,
    'Shoulder Rotation': 6,
    'Elbow Flexion': 7,
    'Elbow Extension': 7,
    'Hip Abduction': 3,
    'Hip Extension': 4,
  };

  //  Default Exercises
  static const List<Map<String, dynamic>> _defaultExercises = [
    {
      'name': 'Knee Extension',
      'video': 'cam0.mp4',
      'sets': 3,
      'reps': 10,
      'hold_time': '30',
    },
    {
      'name': 'Knee Flexion',
      'video': 'cam1.mp4',
      'sets': 3,
      'reps': 10,
      'hold_time': '30',
    },
    {
      'name': 'Knee abduction',
      'video': 'cam2.mp4',
      'sets': 3,
      'reps': 10,
      'hold_time': '30',
    },
    {
      'name': 'Straight Leg Raise',
      'video': 'cam3.mp4',
      'sets': 3,
      'reps': 10,
      'hold_time': '30',
    },
    {
      'name': 'Cat Stretch',
      'video': 'cam4.mp4',
      'sets': 3,
      'reps': 10,
      'hold_time': '30',
    },
    {
      'name': "Child's Pose",
      'video': 'cam5.mp4',
      'sets': 3,
      'reps': 10,
      'hold_time': '30',
    },
    {
      'name': 'Pelvic Tilt',
      'video': 'cam6.mp4',
      'sets': 3,
      'reps': 10,
      'hold_time': '30',
    },
    {
      'name': 'Knee to Chest Stretch',
      'video': 'cam7.mp4',
      'sets': 3,
      'reps': 10,
      'hold_time': '30',
    },
  ];

  final Map<DeviceOrientation, int> _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  //  INIT & DISPOSE

  @override
  void initState() {
    super.initState();

    _alertAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _alertAnim = CurvedAnimation(
      parent: _alertAnimController,
      curve: Curves.elasticOut,
    );

    _fetchAssignedExercises();
    _initPoseDetector();
    _checkApiConnection();
    debugPrint('🚀 [INIT] PerformExerciseScreen started');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _alertTimer?.cancel();
    _alertAnimController.dispose();
    _videoController?.dispose();
    _cameraController?.dispose();
    _poseDetector?.close();
    _flutterTts.stop();
    super.dispose();
  }

  void _initPoseDetector() {
    _poseDetector = PoseDetector(
      options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
    );
    _flutterTts.setLanguage("en-US");
    _flutterTts.setPitch(1.0);
    _flutterTts.setSpeechRate(0.5);
    _flutterTts.setCompletionHandler(() => _isSpeaking = false);
  }

  Future<void> _checkApiConnection() async {
    final connected = await _apiService.checkConnection();
    debugPrint('🔗 [API] Connection: ${connected ? "OK" : "FAILED"}');
    if (mounted && !connected) {
      setState(() {
        _apiFeedback = "⚠️ Cannot connect to server";
        _feedbackColor = Colors.orange;
      });
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      final cam = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        cam,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _cameraReady = true;
      });

      controller.startImageStream((image) {
        if (!_isProcessing && _selected != null) _processCameraImage(image);
      });
    } catch (e) {
      debugPrint('❌ [CAMERA] Error: $e');
    }
  }

  //  DATA FETCHING

  Future<void> _fetchAssignedExercises() async {
    final userEmail = _supabase.auth.currentUser?.email ?? '';
    if (userEmail.isEmpty) {
      _setDefaultExercises();
      return;
    }

    try {
      final patientRes = await _supabase
          .from('patient')
          .select('patient_id')
          .eq('email', userEmail)
          .maybeSingle();
      if (patientRes == null) {
        _setDefaultExercises();
        return;
      }

      final patientId = patientRes['patient_id'].toString();
      final planRes = await _supabase
          .from('treatment_plan')
          .select('plan_id')
          .eq('patient_id', patientId)
          .order('start_date', ascending: false)
          .limit(1)
          .maybeSingle();
      if (planRes == null) {
        _setDefaultExercises();
        return;
      }

      final planId = planRes['plan_id'].toString();
      final exercisesRes =
          await _supabase
                  .from('exercise')
                  .select(
                    'exercise_name, video, sets, reps, hold_time, duration',
                  )
                  .eq('plan_id', planId)
              as List;

      setState(() {
        _assignedExercises = exercisesRes.isNotEmpty
            ? exercisesRes
                  .map(
                    (e) => {
                      'name': e['exercise_name'] ?? '',
                      'video': e['video'] ?? '',
                      'sets': e['sets'] ?? 3,
                      'reps': e['reps'] ?? 3,
                      'hold_time': e['hold_time'] ?? '30',
                    },
                  )
                  .toList()
            : List<Map<String, dynamic>>.from(_defaultExercises);
        _loading = false;
      });
    } catch (e) {
      debugPrint('❌ [SUPABASE] Error: $e');
      _setDefaultExercises();
    }
  }

  void _setDefaultExercises() => setState(() {
    _assignedExercises = List<Map<String, dynamic>>.from(_defaultExercises);
    _loading = false;
  });

  //  EXERCISE SELECTION

  Future<void> _selectExercise(Map<String, dynamic> exercise) async {
    debugPrint(
      '🏋️ [SELECT] ${exercise['name']} → ID: ${_getModelExerciseId(exercise['name'])}',
    );
    setState(() {
      _selected = exercise;
      _started = false;
      _videoLoading = true;
      _apiFeedback = "Analyzing your movement...";
      _feedbackColor = Colors.grey;
      _showAlert = false;
      _correctCount = 0;
      _incorrectCount = 0;
      _sequence.clear();
      _frameCount = 0;
      _lastSpokenFeedback = '';
    });
    _resetTimer();
    await _loadVideo(exercise['video']?.toString() ?? '');
  }

  Future<void> _loadVideo(String fileName) async {
    await _videoController?.dispose();
    _videoController = null;
    if (fileName.isEmpty) {
      if (mounted) setState(() => _videoLoading = false);
      return;
    }
    try {
      final controller = VideoPlayerController.asset('videos/$fileName');
      await controller.initialize();
      await controller.setLooping(true);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _videoController = controller;
        _videoLoading = false;
      });
    } catch (e) {
      debugPrint('❌ [VIDEO] Error: $e');
      if (mounted) setState(() => _videoLoading = false);
    }
  }

  int _getModelExerciseId(String name) => _exerciseMapping[name] ?? 1;

  //  TIMER

  void _startTimer() {
    if (_isRunning) return;
    setState(() {
      _isRunning = true;
      _exerciseDone = false;
      _restMode = false;
      _secondsLeft = _holdSeconds;
    });
    _runTick();
  }

  void _runTick() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _secondsLeft > 0 ? setState(() => _secondsLeft--) : _onTickDone();
    });
  }

  void _onTickDone() {
    _timer?.cancel();
    if (_restMode) {
      setState(() {
        _restMode = false;
        _currentRep = 1;
        _secondsLeft = _holdSeconds;
      });
      _runTick();
      return;
    }
    if (_currentRep < _totalReps) {
      setState(() {
        _currentRep++;
        _secondsLeft = _holdSeconds;
      });
      _runTick();
    } else if (_currentSet < _totalSets) {
      setState(() {
        _currentSet++;
        _restMode = true;
        _secondsLeft = _restSeconds;
      });
      _runTick();
    } else {
      setState(() {
        _isRunning = false;
        _exerciseDone = true;
      });
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _exerciseDone = false;
      _restMode = false;
      _currentSet = 1;
      _currentRep = 1;
      _secondsLeft = _holdSeconds;
    });
  }

  //  POSE DETECTION & API

  Future<void> _processCameraImage(CameraImage image) async {
  if (_poseDetector == null) return;
  _isProcessing = true;

  debugPrint('📸 Format: ${image.format.raw} | planes: ${image.planes.length}');

  try {
    final inputImage = _inputImageFromCameraImage(image);
    if (inputImage == null) {
      debugPrint('❌ inputImage is NULL — format rejected');
      _isProcessing = false;
      return;
    }

    final poses = await _poseDetector!.processImage(inputImage);

    // ADD THIS 👇
    debugPrint('🦴 [POSE] Detected ${poses.length} poses | Frame $_frameCount');

    if (poses.isNotEmpty) {
      final landmarks = poses.first.landmarks;
      _sequence.add(landmarks.values.toList());
      if (_sequence.length > 90) _sequence.removeAt(0);
      _frameCount++;

      if (_frameCount % 30 == 0) {
        debugPrint('📷 [POSE] Frame #$_frameCount | Buffer: ${_sequence.length}');
      }
      if (_sequence.length >= 30 && _frameCount % 45 == 0) _callPredictApi();
    }
  } catch (e) {
    debugPrint('❌ [POSE] Error: $e');
  } finally {
    _isProcessing = false;
  }
}

  Future<void> _callPredictApi() async {
    if (_selected == null || _sequence.isEmpty) return;
    final int targetId = _getModelExerciseId(_selected!['name']);
    if (mounted) setState(() => _isApiLoading = true);

    final result = await _apiService.predictExercise(
      sequence: _sequence,
      targetExerciseId: targetId,
    );

    if (!mounted) return;

    if (result != null) {
      if ((result['status'] ?? '') == 'waiting') {
        setState(() => _isApiLoading = false);
        return;
      }

      final bool correct = result['is_correct'] ?? false;
      final String predName = result['prediction_name'] ?? 'Unknown';
      final double confidence = (result['confidence'] ?? 0).toDouble();

      debugPrint(
        '📥 [PREDICT] correct=$correct pred="$predName" conf=${(confidence * 100).toStringAsFixed(1)}%',
      );

      // عد الصح والغلط
      setState(() {
        if (correct)
          _correctCount++;
        else
          _incorrectCount++;
      });

      final String newFeedback = correct
          ? "✅ CORRECT"
          : "❌ INCORRECT ($predName)";

      setState(() {
        _isApiLoading = false;
        _apiFeedback = newFeedback;
        _feedbackColor = correct ? Colors.green : Colors.red;
      });

      // تنبيه مرئي
      _triggerAlert(correct: correct, predName: predName);

      // TTS — يتكلم فقط لما تتغير النتيجة
      // REPLACE WITH THIS:
if (!_isSpeaking) {
  _isSpeaking         = true;
  _lastSpokenFeedback = newFeedback;
  await _flutterTts.speak(
    correct ? "Correct, keep going!" : "Incorrect, please adjust your position",
  );
}
    } else {
      setState(() {
        _isApiLoading = false;
        _apiFeedback = "⚠️ Server error";
        _feedbackColor = Colors.orange;
      });
    }
  }

  // إظهار التنبيه المرئي فوق الشاشة
  void _triggerAlert({required bool correct, String predName = ''}) {
    _alertTimer?.cancel();
    setState(() {
      _showAlert = true;
      if (correct) {
        _alertMessage = '  Great job! Keep going!';
        _alertColor = Colors.green;
        _alertIcon = Icons.check_circle_rounded;
      } else {
        _alertMessage = '⚠️  Wrong movement!\nPlease fix your position';
        _alertColor = Colors.red;
        _alertIcon = Icons.warning_rounded;
      }
    });
    _alertAnimController.forward(from: 0);

    // يختفي تلقائياً بعد 3 ثواني
    _alertTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      _alertAnimController.reverse().then((_) {
        if (mounted) setState(() => _showAlert = false);
      });
    });
  }

  InputImage? _inputImageFromCameraImage(CameraImage image) {
    if (_cameraController == null) return null;
    final sensorOrientation = _cameraController!.description.sensorOrientation;
    InputImageRotation? rotation;

    if (Platform.isAndroid) {
      var comp = _orientations[_cameraController!.value.deviceOrientation];
      if (comp == null) return null;
      comp =
          _cameraController!.description.lensDirection ==
              CameraLensDirection.front
          ? (sensorOrientation + comp) % 360
          : (sensorOrientation - comp + 360) % 360;
      rotation = InputImageRotationValue.fromRawValue(comp);
    } else if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    }
    if (rotation == null) return null;

    // REPLACE WITH THIS:
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;
    if (Platform.isIOS && format != InputImageFormat.bgra8888) return null;

    if (image.planes.isEmpty) return null;

    // REPLACE WITH THIS:
final bytes = _yuv420ToNv21(image);

return InputImage.fromBytes(
  bytes: bytes,
  metadata: InputImageMetadata(
    size:        Size(image.width.toDouble(), image.height.toDouble()),
    rotation:    rotation,
    format:      InputImageFormat.nv21,
    bytesPerRow: image.width,
  ),
);
  }

  //  SAVE REPORT

  Future<void> _saveReport() async {
    if (_selected == null) return;

    final int total = _correctCount + _incorrectCount;
    if (total == 0) {
      debugPrint('⚠️ [REPORT] No data to save — skipping');
      return;
    }

    setState(() => _isSavingReport = true);

    //  حساب المعدلات
    // Performance Rate: نسبة الحركات الصحيحة
    final double performanceRate = ((_correctCount / total) * 100);

    // Completion Rate: كم وصل المريض من الـ sets والـ reps
    final int completedReps = ((_currentSet - 1) * _totalReps) + _currentRep;
    final int totalReps = _totalSets * _totalReps;
    final double completionRate = _exerciseDone
        ? 100.0
        : ((completedReps / totalReps) * 100).clamp(0.0, 100.0);

    // Improvement Rate: نسبة الصح من المحاولات (نفس Performance حالياً)
    final double improvementRate = performanceRate;

    debugPrint(
      '📊 [REPORT] correct=$_correctCount | incorrect=$_incorrectCount | '
      'perf=${performanceRate.toStringAsFixed(1)}% | '
      'comp=${completionRate.toStringAsFixed(1)}%',
    );

    try {
      final userEmail = _supabase.auth.currentUser?.email ?? '';
      if (userEmail.isEmpty) {
        setState(() => _isSavingReport = false);
        return;
      }

      final patientRes = await _supabase
          .from('patient')
          .select('patient_id')
          .eq('email', userEmail)
          .maybeSingle();

      if (patientRes == null) {
        setState(() => _isSavingReport = false);
        return;
      }

      final patientId = patientRes['patient_id'].toString();

      await _supabase.from('report').insert({
        'patient_id': patientId,
        'performance rate': performanceRate,
        'improvement rate': improvementRate,
        'completion rate': completionRate,
        'date': DateTime.now().toIso8601String(),
      });

      debugPrint('✅ [REPORT] Saved successfully for patient $patientId');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '📊 Report saved!\n'
                    'Performance: ${performanceRate.toStringAsFixed(0)}%  |  '
                    'Completion: ${completionRate.toStringAsFixed(0)}%',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green.shade700,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ [REPORT] Error saving: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('❌ Failed to save report'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingReport = false);
    }
  }

  //  NAVIGATION

  Future<void> _handleBack() async {
    if (_started) {
      //  احفظ الريبورت أولاً
      await _saveReport();

      _timer?.cancel();
      _cameraController?.dispose();
      _cameraController = null;
      if (!mounted) return;
      setState(() {
        _selected = null;
        _started = false;
        _cameraReady = false;
        _correctCount = 0;
        _incorrectCount = 0;
        _apiFeedback = "Position yourself in front of the camera...";
        _feedbackColor = Colors.grey;
        _showAlert = false;
        _sequence.clear();
        _frameCount = 0;
        _lastSpokenFeedback = '';
      });
      _resetTimer();
      return;
    }
    if (_selected != null) {
      _videoController?.dispose();
      _videoController = null;
      setState(() => _selected = null);
      return;
    }
    Navigator.of(context).maybePop();
  }

  //  BUILD

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          onPressed: _handleBack,
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: AppColors.textBlack,
          ),
        ),
        title: const Row(
          children: [
            Icon(
              Icons.accessibility_new_outlined,
              size: 22,
              color: AppColors.textBlack,
            ),
            SizedBox(width: 8),
            Text(
              'Perform Exercise',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: AppColors.textBlack,
              ),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                //  Main Content
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildPill('Exercises'),
                        const SizedBox(height: 20),
                        if (!_started)
                          _buildSelectionView()
                        else
                          _buildPerformView(),
                      ],
                    ),
                  ),
                ),

                //  Saving Overlay
                if (_isSavingReport)
                  Container(
                    color: Colors.black38,
                    child: const Center(
                      child: Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 24,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 16),
                              Text(
                                'Saving report...',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                //  Alert Overlay — يظهر فوق كل شيء
                if (_showAlert) _buildAlertOverlay(),
              ],
            ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  //  VIEWS

  Widget _buildSelectionView() {
    return Column(
      children: [
        //  Grid التمارين
        _assignedExercises.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: Text(
                    'No exercises assigned yet.',
                    style: TextStyle(color: AppColors.textGrey),
                  ),
                ),
              )
            : GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.1,
                ),
                itemCount: _assignedExercises.length,
                itemBuilder: (ctx, i) {
                  final ex = _assignedExercises[i];
                  final sel = _selected?['name'] == ex['name'];
                  return GestureDetector(
                    onTap: () => _selectExercise(ex),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                        border: sel
                            ? Border.all(color: AppColors.textBlack, width: 2)
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.play_arrow_outlined,
                            size: 40,
                            color: AppColors.textBlack,
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              ex['name'] ?? '',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textBlack,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

        //  تفاصيل التمرين المختار
        if (_selected != null) ...[
          const SizedBox(height: 20),
          _buildVideoPreview(),
          const SizedBox(height: 16),
          RichText(
            text: const TextSpan(
              style: TextStyle(color: AppColors.textBlack, fontSize: 14),
              children: [
                TextSpan(
                  text: 'Exercise description:\n',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(
                  text:
                      'Slight forward bend then return avoid bending too low.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _statsCard(),
          const SizedBox(height: 24),
          Center(
            child: ElevatedButton(
              onPressed: () async {
                await _initCamera();
                _resetTimer();
                setState(() => _started = true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 60,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Start',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textBlack,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPerformView() {
    return Column(
      children: [
        //  الكاميرا
        _buildCameraView(),
        const SizedBox(height: 12),

        //  عداد الأداء الفوري
        _buildLiveScoreCard(),
        const SizedBox(height: 12),

        //  شريط الـ Feedback
        _buildFeedbackBar(),
        const SizedBox(height: 16),

        //  تنبيه نصي ثابت
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            'Alert when performing a wrong movement',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textBlack),
          ),
        ),
        const SizedBox(height: 20),

        //  Timer
        _buildTimerSection(),
        const SizedBox(height: 20),

        //  Stats
        _statsCard(),
        const SizedBox(height: 24),

        //  Buttons
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: _exerciseDone || _isRunning ? null : _startTimer,
              style: ElevatedButton.styleFrom(
                backgroundColor: _exerciseDone || _isRunning
                    ? Colors.grey.shade300
                    : AppColors.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 0,
              ),
              child: Text(
                _isRunning ? 'Running...' : 'Start',
                style: const TextStyle(
                  color: AppColors.textBlack,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton(
              onPressed: _isSavingReport ? null : _handleBack,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 0,
              ),
              child: _isSavingReport
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'End',
                      style: TextStyle(
                        color: AppColors.textBlack,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ],
        ),
      ],
    );
  }

  // Live Score Card — يظهر عداد الصح والغلط أثناء التمرين
  Widget _buildLiveScoreCard() {
    final int total = _correctCount + _incorrectCount;
    final double perf = total > 0 ? (_correctCount / total) * 100 : 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _liveStatCol('✅ Correct', _correctCount.toString(), Colors.green),
          _liveStatCol('❌ Incorrect', _incorrectCount.toString(), Colors.red),
          _liveStatCol(
            '📊 Score',
            '${perf.toStringAsFixed(0)}%',
            Colors.blueGrey,
          ),
        ],
      ),
    );
  }

  Widget _liveStatCol(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  // Alert Overlay
  Widget _buildAlertOverlay() {
    return Positioned(
      top: 80,
      left: 20,
      right: 20,
      child: ScaleTransition(
        scale: _alertAnim,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: _alertColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: _alertColor.withOpacity(0.45),
                  blurRadius: 20,
                  spreadRadius: 2,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(_alertIcon, color: Colors.white, size: 38),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    _alertMessage,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPill(String text) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: AppColors.textBlack,
          ),
        ),
      ),
    );
  }

  Widget _buildCameraView() {
    if (_cameraReady &&
        _cameraController != null &&
        _cameraController!.value.isInitialized) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 280,
          width: double.infinity,
          child: CameraPreview(_cameraController!),
        ),
      );
    }
    return Container(
      height: 280,
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 12),
            Text('Starting camera...', style: TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _feedbackColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _feedbackColor.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Icon(
            _apiFeedback.contains("CORRECT")
                ? Icons.check_circle
                : _apiFeedback.contains("INCORRECT")
                ? Icons.cancel
                : Icons.info_outline,
            color: _feedbackColor,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _apiFeedback,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: _feedbackColor,
              ),
            ),
          ),
          if (_isApiLoading)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _feedbackColor,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVideoPreview() {
    if (_videoLoading) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_videoController != null && _videoController!.value.isInitialized) {
      return GestureDetector(
        onTap: () => setState(() {
          _videoController!.value.isPlaying
              ? _videoController!.pause()
              : _videoController!.play();
        }),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 220,
                width: double.infinity,
                child: AspectRatio(
                  aspectRatio: _videoController!.value.aspectRatio,
                  child: VideoPlayer(_videoController!),
                ),
              ),
            ),
            ValueListenableBuilder(
              valueListenable: _videoController!,
              builder: (_, VideoPlayerValue val, __) => AnimatedOpacity(
                opacity: val.isPlaying ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(50),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: const Icon(
                    Icons.play_arrow,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.play_arrow_outlined,
              size: 64,
              color: AppColors.textBlack,
            ),
            SizedBox(height: 8),
            Text(
              'Video not available',
              style: TextStyle(color: AppColors.textGrey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimerSection() {
    if (_exerciseDone) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 60,
              color: Colors.green,
            ),
            const SizedBox(height: 12),
            const Text(
              'Exercise Complete!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textBlack,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _resetTimer,
              child: const Text(
                'Repeat',
                style: TextStyle(
                  color: AppColors.textBlack,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          if (_restMode) ...[
            const Text(
              'Rest Time',
              style: TextStyle(fontSize: 14, color: AppColors.textGrey),
            ),
            const SizedBox(height: 12),
            _buildCircularTimer(color: Colors.orange),
            const SizedBox(height: 12),
            Text(
              'Next: Set $_currentSet of $_totalSets',
              style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _timerLabel('Set', '$_currentSet / $_totalSets'),
                _timerLabel('Rep', '$_currentRep / $_totalReps'),
              ],
            ),
            const SizedBox(height: 16),
            _buildCircularTimer(color: AppColors.textBlack),
            const SizedBox(height: 8),
            const Text(
              'Hold Time',
              style: TextStyle(fontSize: 13, color: AppColors.textGrey),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCircularTimer({required Color color}) {
    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 120,
            height: 120,
            child: CircularProgressIndicator(
              value: _isRunning ? _progress : 1.0,
              strokeWidth: 8,
              backgroundColor: Colors.black12,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          Text(
            _isRunning
                ? '${_secondsLeft}s'
                : _restMode
                ? '${_restSeconds}s'
                : '${_holdSeconds}s',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _timerLabel(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textBlack,
          ),
        ),
      ],
    );
  }

  Widget _statsCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statCol('Sets', (_selected!['sets'] ?? 3).toString()),
          _statCol('Repetition', (_selected!['reps'] ?? 3).toString()),
          _statCol('Hold Time', '${_selected!['hold_time'] ?? 30} Sec'),
        ],
      ),
    );
  }

  Widget _statCol(String label, String val) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
        ),
        const SizedBox(height: 4),
        Text(
          val,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: AppColors.textBlack,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _navIndex,
      onTap: (i) {
        setState(() => _navIndex = i);
        if (i == 0)
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PatientHomeScreen()),
          );
        if (i == 1)
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PerformExerciseScreen()),
          );
        if (i == 2)
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => PatientAccountScreen()),
          );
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
    );
  }
}

Uint8List _yuv420ToNv21(CameraImage image) {
  final int width  = image.width;
  final int height = image.height;
  final Uint8List nv21 = Uint8List(width * height + (width * height ~/ 2));

  // Y plane
  final yPlane     = image.planes[0];
  int idx = 0;
  for (int row = 0; row < height; row++) {
    for (int col = 0; col < width; col++) {
      nv21[idx++] = yPlane.bytes[row * yPlane.bytesPerRow + col];
    }
  }

  // VU interleaved (NV21 order)
  final uPlane      = image.planes[1];
  final vPlane      = image.planes[2];
  final int uvStride    = uPlane.bytesPerRow;
  final int uvPixelStep = uPlane.bytesPerPixel ?? 1;

  for (int row = 0; row < height ~/ 2; row++) {
    for (int col = 0; col < width ~/ 2; col++) {
      nv21[idx++] = vPlane.bytes[row * uvStride + col * uvPixelStep];
      nv21[idx++] = uPlane.bytes[row * uvStride + col * uvPixelStep];
    }
  }
  return nv21;
}