// lib/layers/layer5_output/tts_service.dart
import 'package:flutter_tts/flutter_tts.dart';
import '../layer4_audio/audio_web_bridge.dart';
import 'language_service.dart';

enum TtsPriority { normal, urgent }

class TtsService {
  final FlutterTts _tts = FlutterTts();
  final AudioWebBridge audioBridge;
  final LanguageService languageService;
  bool _isSpeaking = false;

  TtsService({required this.audioBridge, required this.languageService});

  Future<void> init() async {
    await _applyLanguage();

    _tts.setStartHandler(() async {
      _isSpeaking = true;
      await audioBridge.setDuckGain(0.2);
    });

    _tts.setCompletionHandler(() async {
      _isSpeaking = false;
      await audioBridge.setDuckGain(1.0);
    });

    _tts.setErrorHandler((msg) async {
      _isSpeaking = false;
      await audioBridge.setDuckGain(1.0);
    });

    // Re-apply language when it changes
    languageService.addListener(() async {
      await _applyLanguage();
    });
  }

  Future<void> _applyLanguage() async {
    await _tts.setLanguage(languageService.locale);
    await _tts.setSpeechRate(0.52);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  Future<void> speak(
    String text, {
    TtsPriority priority = TtsPriority.normal,
  }) async {
    if (priority == TtsPriority.urgent && _isSpeaking) {
      await _tts.stop();
    }
    await _tts.speak(text);
  }

  Future<void> stop() async {
    await _tts.stop();
    _isSpeaking = false;
    await audioBridge.setDuckGain(1.0);
  }

  Future<void> announceHazard(String hazardType, double distanceMetres) async {
    final msg = languageService.announceHazard(
      hazardType,
      distanceMetres.toInt(),
    );
    await speak(msg, priority: TtsPriority.urgent);
  }

  Future<void> announceDirection(String instruction) async {
    await speak(instruction);
  }

  Future<void> announceLocation(String locationName) async {
    await speak('You are near $locationName');
  }

  Future<void> confirmHazardReport() async {
    await speak(languageService.hazardReported());
  }

  Future<void> dispose() async {
    await _tts.stop();
  }

  bool get isSpeaking => _isSpeaking;
}
