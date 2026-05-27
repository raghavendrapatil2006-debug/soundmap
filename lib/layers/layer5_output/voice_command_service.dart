// lib/layers/layer5_output/voice_command_service.dart
import 'package:flutter/foundation.dart';

enum VoiceCommand {
  reportHazard,
  repeatDirection,
  stopNavigation,
  whereAmI,
  startNavigation,
  unknown,
}

class VoiceCommandService {
  bool _isListening = false;

  Future<void> init() async {
    debugPrint('⚠️ Voice commands using stub');
  }

  void startListening(Function(VoiceCommand) onCommand) {
    _isListening = true;
  }

  Future<void> stopListening() async {
    _isListening = false;
  }

  bool get isListening => _isListening;
  bool get isAvailable => false;
}
