import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/foundation.dart';

class PoseApiService {
  // استخدم 10.0.2.2 للـ Android Emulator، أو IP الجهاز للجهاز الحقيقي
  static const String baseUrl = 'http://10.0.2.2:8000';

  /// تحقق من اتصال السيرفر
  Future<bool> checkConnection() async {
    try {
      debugPrint('🔗 [API] Checking connection to $baseUrl ...');
      final response = await http
          .get(Uri.parse(baseUrl))
          .timeout(const Duration(seconds: 5));
      debugPrint('🔗 [API] Connection status: ${response.statusCode}');
      debugPrint('🔗 [API] Response body: ${response.body}');
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('❌ [API] Connection FAILED: $e');
      return false;
    }
  }

  /// إرسال بيانات النقاط للتنبؤ بالتمرين
  Future<Map<String, dynamic>?> predictExercise({
    required List<List<PoseLandmark>> sequence,
    required int targetExerciseId,
  }) async {
    debugPrint('📤 [API] Sending prediction request...');
    debugPrint('📤 [API] Sequence length: ${sequence.length} frames');
    debugPrint('📤 [API] Target exercise ID: $targetExerciseId');

    try {
      // ✅ تحويل PoseLandmark إلى {x, y, z} — أضفنا z لتحسين دقة المودل
      final List<List<Map<String, double>>> formattedSequence =
          sequence.map((frame) {
        return  frame.map<Map<String, double>>((lm) {
          return {
            'x': lm.x,
            'y': lm.y,
            'z': lm.z, // إضافة جديدة — تحسّن دقة التعرف بشكل ملحوظ
          };
        }).toList();
      }).toList();

      debugPrint('📤 [API] Formatted ${formattedSequence.length} frames, '
          'each with ${formattedSequence.isNotEmpty ? formattedSequence.first.length : 0} joints');

      final body = jsonEncode({
        'sequence': formattedSequence,
        'target_exercise': targetExerciseId,
      });

      debugPrint('📤 [API] Request body size: ${body.length} chars');

      final response = await http
          .post(
            Uri.parse('$baseUrl/predict'),
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(const Duration(seconds: 10));

      debugPrint('📥 [API] Response status: ${response.statusCode}');
      debugPrint('📥 [API] Response body: ${response.body}');

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body) as Map<String, dynamic>;
        debugPrint('✅ [API] Prediction: ${result['prediction_name']} '
            '(class ${result['prediction']})');
        debugPrint('✅ [API] Is correct: ${result['is_correct']}');
        debugPrint('✅ [API] Confidence: ${result['confidence']}');
        return result;
      } else {
        debugPrint('❌ [API] Error ${response.statusCode}: ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ [API] Request FAILED: $e');
      return null;
    }
  }
}
