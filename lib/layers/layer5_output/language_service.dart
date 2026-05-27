// lib/layers/layer5_output/language_service.dart
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage { english, kannada }

class LanguageService extends ChangeNotifier {
  static const _key = 'app_language';
  AppLanguage _current = AppLanguage.english;

  AppLanguage get current => _current;

  String get locale {
    switch (_current) {
      case AppLanguage.english:
        return 'en-IN';
      case AppLanguage.kannada:
        return 'kn-IN';
    }
  }

  String get label {
    switch (_current) {
      case AppLanguage.english:
        return 'English';
      case AppLanguage.kannada:
        return 'ಕನ್ನಡ';
    }
  }

  String get flag {
    switch (_current) {
      case AppLanguage.english:
        return '🇬🇧';
      case AppLanguage.kannada:
        return '🇮🇳';
    }
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved == 'kannada') {
      _current = AppLanguage.kannada;
    }
    debugPrint('🌐 Language: $label');
  }

  Future<void> toggle() async {
    _current = _current == AppLanguage.english
        ? AppLanguage.kannada
        : AppLanguage.english;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      _current == AppLanguage.kannada ? 'kannada' : 'english',
    );
    notifyListeners();
  }

  // Hazard announcements in both languages
  String announceHazard(String type, int distanceMetres) {
    switch (_current) {
      case AppLanguage.english:
        return switch (type) {
          'open_drain' => 'Warning. Open drain $distanceMetres metres ahead.',
          'construction' => 'Construction zone $distanceMetres metres ahead.',
          'vendor_cart' => 'Vendor cart $distanceMetres metres ahead.',
          'broken_path' => 'Uneven path $distanceMetres metres ahead.',
          _ => 'Hazard $distanceMetres metres ahead.',
        };
      case AppLanguage.kannada:
        return switch (type) {
          'open_drain' =>
            'ಎಚ್ಚರಿಕೆ. $distanceMetres ಮೀಟರ್ ಮುಂದೆ ತೆರೆದ ಚರಂಡಿ ಇದೆ.',
          'construction' =>
            '$distanceMetres ಮೀಟರ್ ಮುಂದೆ ನಿರ್ಮಾಣ ಕಾರ್ಯ ನಡೆಯುತ್ತಿದೆ.',
          'vendor_cart' => '$distanceMetres ಮೀಟರ್ ಮುಂದೆ ಅಂಗಡಿ ಗಾಡಿ ಇದೆ.',
          'broken_path' => '$distanceMetres ಮೀಟರ್ ಮುಂದೆ ಹಾಳಾದ ರಸ್ತೆ ಇದೆ.',
          _ => '$distanceMetres ಮೀಟರ್ ಮುಂದೆ ಅಪಾಯ ಇದೆ.',
        };
    }
  }

  String navigationStarted() {
    return switch (_current) {
      AppLanguage.english => 'Navigation started. Listening for hazards.',
      AppLanguage.kannada =>
        'ನ್ಯಾವಿಗೇಷನ್ ಪ್ರಾರಂಭವಾಗಿದೆ. ಅಪಾಯಗಳಿಗಾಗಿ ಕೇಳಲಾಗುತ್ತಿದೆ.',
    };
  }

  String navigationStopped() {
    return switch (_current) {
      AppLanguage.english => 'Navigation stopped.',
      AppLanguage.kannada => 'ನ್ಯಾವಿಗೇಷನ್ ನಿಲ್ಲಿಸಲಾಗಿದೆ.',
    };
  }

  String hazardReported() {
    return switch (_current) {
      AppLanguage.english => 'Hazard reported. Thank you.',
      AppLanguage.kannada => 'ಅಪಾಯ ವರದಿ ಮಾಡಲಾಗಿದೆ. ಧನ್ಯವಾದಗಳು.',
    };
  }

  String dangerZone() {
    return switch (_current) {
      AppLanguage.english => 'Caution. High hazard density ahead.',
      AppLanguage.kannada => 'ಎಚ್ಚರಿಕೆ. ಮುಂದೆ ಹೆಚ್ಚು ಅಪಾಯಗಳಿವೆ.',
    };
  }

  String arrived() {
    return switch (_current) {
      AppLanguage.english => 'You have arrived!',
      AppLanguage.kannada => 'ನೀವು ತಲುಪಿದ್ದೀರಿ!',
    };
  }
}
