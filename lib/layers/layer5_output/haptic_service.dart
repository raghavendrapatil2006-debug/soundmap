// lib/layers/layer5_output/haptic_service.dart

import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

class HapticService {
  static bool _available = false;

  static Future<void> init() async {
    _available = (await Vibration.hasVibrator()) ?? false;
  }

  // Single pulse — vendor cart (gentle)
  static Future<void> lightPulse() async {
    if (!_available) return;

    await Vibration.vibrate(duration: 80, amplitude: 80);
  }

  // Double pulse — broken path (medium)
  static Future<void> doublePulse() async {
    if (!_available) return;

    await Vibration.vibrate(pattern: [0, 100, 100, 100]);
  }

  // Triple pulse — construction (strong)
  static Future<void> triplePulse() async {
    if (!_available) return;

    await Vibration.vibrate(pattern: [0, 100, 80, 100, 80, 100]);
  }

  // Continuous buzz — open drain (urgent)
  static Future<void> urgentBuzz() async {
    if (!_available) return;

    await Vibration.vibrate(pattern: [0, 200, 50, 200, 50, 400]);
  }

  // Success — hazard reported
  static Future<void> success() async {
    if (!_available) return;

    await Vibration.vibrate(pattern: [0, 50, 50, 50, 50, 200]);
  }

  // Danger zone — 3+ hazards within 20m
  static Future<void> dangerZone() async {
    if (!_available) return;

    await Vibration.vibrate(pattern: [0, 500, 100, 500, 100, 500]);
  }

  // Hazard entering radius
  static Future<void> hazardDetected(String hazardType) async {
    switch (hazardType) {
      case 'open_drain':
        await urgentBuzz();
        break;

      case 'construction':
        await triplePulse();
        break;

      case 'vendor_cart':
        await lightPulse();
        break;

      case 'broken_path':
        await doublePulse();
        break;

      default:
        await lightPulse();
    }
  }

  static Future<void> cancel() async {
    await Vibration.cancel();
  }
}
