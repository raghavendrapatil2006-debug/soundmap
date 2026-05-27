// bearing_calculator.dart
// All geodetic math for Layer 4.
// No Flutter imports — pure Dart so it's fully unit-testable.

import 'dart:math';
import '../constants/audio_constants.dart';

class BearingCalculator {
  BearingCalculator._();

  // ────────────────────────────────────────────────────────────────
  // 1. Absolute bearing (compass degrees, 0–360)
  //    from user position to a hazard position.
  // ────────────────────────────────────────────────────────────────
  static double absoluteBearing({
    required double userLat,
    required double userLng,
    required double hazardLat,
    required double hazardLng,
  }) {
    final dLng = _toRad(hazardLng - userLng);
    final lat1 = _toRad(userLat);
    final lat2 = _toRad(hazardLat);

    final y = sin(dLng) * cos(lat2);
    final x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLng);

    double bearing = _toDeg(atan2(y, x)) % 360;
    if (bearing < 0) bearing += 360;
    return bearing;
  }

  // ────────────────────────────────────────────────────────────────
  // 2. Relative bearing (−180 to +180)
  //    negative = to the left of the user's facing direction
  //    positive = to the right
  // ────────────────────────────────────────────────────────────────
  static double relativeBearing({
    required double userLat,
    required double userLng,
    required double hazardLat,
    required double hazardLng,
    required double compassHeading, // from Layer 1 CompassService (0–360)
  }) {
    final absolute = absoluteBearing(
      userLat: userLat,
      userLng: userLng,
      hazardLat: hazardLat,
      hazardLng: hazardLng,
    );

    double relative = (absolute - compassHeading) % 360;
    if (relative > 180) relative -= 360;
    if (relative < -180) relative += 360;
    return relative; // range: -180 to +180
  }

  // ────────────────────────────────────────────────────────────────
  // 3. Haversine distance in metres between two lat/lng points.
  //    Layer 2 already computes this, but Layer 4 can use it
  //    independently when Layer 2 data is unavailable.
  // ────────────────────────────────────────────────────────────────
  static double distanceMetres({
    required double lat1,
    required double lng1,
    required double lat2,
    required double lng2,
  }) {
    const earthR = 6371000.0; // metres
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) *
        sin(dLng / 2) * sin(dLng / 2);
    return earthR * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  // ── helpers ──────────────────────────────────────────────────────
  static double _toRad(double deg) => deg * pi / 180;
  static double _toDeg(double rad) => rad * 180 / pi;

  // ────────────────────────────────────────────────────────────────
  // 4. Convenience: check whether a hazard is within audio radius.
  //    Call this BEFORE relativeBearing to skip the trig entirely.
  // ────────────────────────────────────────────────────────────────
  static bool isWithinAudioRadius({
    required double userLat,
    required double userLng,
    required double hazardLat,
    required double hazardLng,
  }) {
    return distanceMetres(
          lat1: userLat, lng1: userLng,
          lat2: hazardLat, lng2: hazardLng,
        ) <=
        AudioConstants.audioRadiusMetres;
  }
}