// lib/layers/layer4_audio/bearing_to_pan.dart
// Two pure functions:
//   relativeBearing() → degrees from user's facing direction to hazard
//   bearingToPan()    → converts degrees to stereo pan [-1.0, +1.0]

import 'dart:math';

/// Returns the bearing from the user to a hazard,
/// relative to the direction the user is currently facing.
///
/// Output range: -180 (hard left) to +180 (hard right)
/// 0 = directly ahead, negative = left, positive = right
double relativeBearing({
  required double userLat,
  required double userLng,
  required double hazardLat,
  required double hazardLng,
  required double compassHeading, // degrees 0–360 from Layer 1
}) {
  final dLng = _toRad(hazardLng - userLng);
  final lat1 = _toRad(userLat);
  final lat2 = _toRad(hazardLat);

  final y = sin(dLng) * cos(lat2);
  final x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLng);

  // Absolute bearing (north = 0°, clockwise)
  double absolute = _toDeg(atan2(y, x)).remainder(360);
  if (absolute < 0) absolute += 360;

  // Subtract the user's compass heading to get a user-relative angle
  double relative = (absolute - compassHeading).remainder(360);
  if (relative > 180)  relative -= 360; // normalise to -180..+180
  if (relative < -180) relative += 360;

  return relative;
}

/// Converts a relative bearing (degrees) to a Web Audio stereo pan value.
///
/// Pan is clamped so anything ≥90° left or right = hard left/right.
/// This prevents a hazard directly behind you from snapping to centre
/// and sounding like it's ahead of you.
double bearingToPan(double relativeDeg) {
  // 90° left  → -1.0 (hard left)
  // 0°        →  0.0 (centre)
  // 90° right → +1.0 (hard right)
  return (relativeDeg / 90.0).clamp(-1.0, 1.0);
}

double _toRad(double deg) => deg * pi / 180;
double _toDeg(double rad) => rad * 180 / pi;