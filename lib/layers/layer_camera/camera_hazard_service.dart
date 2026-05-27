// lib/layers/layer_camera/camera_hazard_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class CameraHazardService {
  CameraController? _controller;
  bool _analysing = false;
  bool _running = false;
  Timer? _timer;
  String? _lastHazard;
  Function(String hazard)? onHazardDetected;

  Future<void> init() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      _controller = CameraController(
        cameras.first,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await _controller!.initialize();
      debugPrint('✅ Camera initialised');
    } catch (e) {
      debugPrint('❌ Camera error: $e');
    }
  }

  void startAnalysing(Function(String) onHazard) {
    onHazardDetected = onHazard;
    _running = true;
    _timer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _analyseFrame(),
    );
  }

  void stopAnalysing() {
    _running = false;
    _timer?.cancel();
  }

  Future<void> _analyseFrame() async {
    if (_analysing || _controller == null ||
        !_controller!.value.isInitialized || !_running) return;
    _analysing = true;

    try {
      final image = await _controller!.takePicture();
      final bytes = await File(image.path).readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        Uri.parse('https://api.anthropic.com/v1/messages'),
        headers: {
          'Content-Type': 'application/json',
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model': 'claude-sonnet-4-20250514',
          'max_tokens': 150,
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'image',
                  'source': {
                    'type': 'base64',
                    'media_type': 'image/jpeg',
                    'data': base64Image,
                  },
                },
                {
                  'type': 'text',
                  'text': 'You are helping a blind person navigate safely. '
                      'Look at this image and identify any immediate hazards '
                      'like open drains, steps, obstacles, construction, '
                      'vehicles, or uneven surfaces. '
                      'Reply in ONE short sentence starting with the hazard '
                      'or "Path clear" if safe. '
                      'Be direct and specific about direction if possible. '
                      'Example: "Step down ahead" or "Obstacle on left side".',
                },
              ],
            },
          ],
        }),
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['content'][0]['text'] as String;
        debugPrint('🎥 Camera AI: $text');

        // Only announce if different from last hazard
        if (text != _lastHazard) {
          _lastHazard = text;
          onHazardDetected?.call(text);
        }
      }
    } catch (e) {
      debugPrint('❌ Camera analysis error: $e');
    } finally {
      _analysing = false;
    }
  }

  CameraController? get controller => _controller;
  bool get isInitialised =>
      _controller?.value.isInitialized ?? false;

  Future<void> dispose() async {
    stopAnalysing();
    await _controller?.dispose();
  }
}
