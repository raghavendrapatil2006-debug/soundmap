// lib/layers/layer1_sensors/compass_service.dart
// Reads the device compass (magnetometer + accelerometer fusion).
// Provides:
// - Current heading in degrees (0–360)
// - Cardinal direction label (N, NE, E, etc.)
// - Stream of heading updates
// - Accuracy status

import 'dart:async';
import 'package:flutter_compass/flutter_compass.dart';

enum CompassAccuracy { high, medium, low, unreliable }

class CompassService {
  double _lastHeading = 0.0;
  double _lastAccuracy = 0.0;
  StreamSubscription<CompassEvent>? _subscription;

  // ── Initialise ───────────────────────────────────────────
  // Call once at app startup — starts background listening
  void init() {
    _subscription = FlutterCompass.events?.listen((event) {
      if (event.heading != null) {
        _lastHeading = event.heading!;
      }
      if (event.accuracy != null) {
        _lastAccuracy = event.accuracy!;
      }
    });
  }

  // ── Current heading ──────────────────────────────────────
  // 0 = North, 90 = East, 180 = South, 270 = West
  double get currentHeading => _lastHeading;

  // ── Heading stream ───────────────────────────────────────
  // Subscribe for continuous updates
  Stream<double> get headingStream {
    return FlutterCompass.events!
        .where((e) => e.heading != null)
        .map((e) => e.heading!);
  }

  // ── Accuracy ─────────────────────────────────────────────
  CompassAccuracy get accuracy {
    if (_lastAccuracy >= 0 && _lastAccuracy <= 15) {
      return CompassAccuracy.high;
    } else if (_lastAccuracy <= 30) {
      return CompassAccuracy.medium;
    } else if (_lastAccuracy <= 45) {
      return CompassAccuracy.low;
    } else {
      return CompassAccuracy.unreliable;
    }
  }

  // ── Cardinal direction ───────────────────────────────────
  // Converts heading degrees to human-readable direction
  String get cardinalDirection {
    if (_lastHeading >= 337.5 || _lastHeading < 22.5) return 'N';
    if (_lastHeading < 67.5) return 'NE';
    if (_lastHeading < 112.5) return 'E';
    if (_lastHeading < 157.5) return 'SE';
    if (_lastHeading < 202.5) return 'S';
    if (_lastHeading < 247.5) return 'SW';
    if (_lastHeading < 292.5) return 'W';
    return 'NW';
  }

  // ── Relative direction ───────────────────────────────────
  // Returns LEFT, RIGHT, AHEAD, or BEHIND relative to
  // user's facing direction vs a target bearing
  String relativeDirection(double targetBearing) {
    double diff = (targetBearing - _lastHeading).remainder(360);
    if (diff < 0) diff += 360;

    if (diff <= 30 || diff >= 330) return 'AHEAD';
    if (diff <= 90) return 'RIGHT';
    if (diff <= 180) return 'BEHIND-RIGHT';
    if (diff <= 270) return 'BEHIND-LEFT';
    return 'LEFT';
  }

  // ── Compass available ────────────────────────────────────
  bool get isAvailable => FlutterCompass.events != null;

  // ── Cleanup ──────────────────────────────────────────────
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}
