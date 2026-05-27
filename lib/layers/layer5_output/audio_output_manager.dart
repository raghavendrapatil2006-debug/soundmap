// lib/layers/layer5_output/audio_output_manager.dart
// Configures the Android audio session so spatial tones + TTS
// both route correctly through Bluetooth earphones without
// fighting the OS or cutting off background music.

import 'package:audio_session/audio_session.dart';

class AudioOutputManager {
  static Future<void> configure() async {
    final session = await AudioSession.instance;

    await session.configure(
      const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
        avAudioSessionMode: AVAudioSessionMode.spokenAudio,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.sonification,
          usage: AndroidAudioUsage.assistanceNavigationGuidance,
        ),
        androidAudioFocusGainType:
            AndroidAudioFocusGainType.gainTransientMayDuck,
        androidWillPauseWhenDucked: false,
      ),
    );

    await session.setActive(true);
  }

  /// Call when app goes to background
  static Future<void> deactivate() async {
    final session = await AudioSession.instance;
    await session.setActive(false);
  }
}
