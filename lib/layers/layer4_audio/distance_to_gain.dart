// lib/layers/layer4_audio/distance_to_gain.dart
// Maps physical distance (metres) to a Web Audio gain value (0.0 – 1.0).
// Uses an inverse-square curve so volume feels natural, like real sound.

/// Returns a gain value in [0.0, 1.0].
///
/// Examples with maxRadius = 50 m:
///   50 m → 0.00  (silent, outside awareness zone)
///   25 m → 0.25  (background awareness tone)
///   10 m → 0.64  (clear warning)
///    5 m → 0.81  (urgent)
///    0 m → 1.00  (maximum — hazard underfoot)
double distanceToGain(double metres, {double maxRadius = 50.0}) {
  if (metres >= maxRadius || metres < 0) return 0.0;

  // Normalise to 0.0 (edge of radius) → 1.0 (at hazard)
  final normalised = 1.0 - (metres / maxRadius);

  // Square it — gives a gentler fade at distance, sharper rise when close.
  // This matches the inverse-square law of real-world acoustics.
  return normalised * normalised;
}

/// Separate multiplier for severity — high-severity hazards punch louder.
/// Call: distanceToGain(d) * severityMultiplier(severity)
double severityMultiplier(int severity) {
  // severity 1 (low) → 0.6x, severity 3 (high) → 1.0x
  return switch (severity) {
    1 => 0.6,
    2 => 0.8,
    3 => 1.0,
    _ => 0.7,
  };
}