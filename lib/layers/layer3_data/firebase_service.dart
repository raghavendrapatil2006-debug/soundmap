// lib/layers/layer3_data/firebase_service.dart
// Initialises Firebase once at app startup.

import 'package:firebase_core/firebase_core.dart';
import '../../firebase_options.dart';

class FirebaseService {
  static bool _initialised = false;

  static Future<void> init() async {
    if (_initialised) return;
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    _initialised = true;
  }
}
