// audio_constants.dart
// Single source of truth for every number Layer 4 uses.
// Change values here — nowhere else.

class AudioConstants {
  AudioConstants._(); // not instantiable

  // ── Sensor tick ──────────────────────────────────────────────
  /// How often the audio engine re-evaluates all nearby hazards (ms).
  static const int tickIntervalMs = 500;

  // ── Hazard scan radius ────────────────────────────────────────
  /// Hazards further than this are completely silent.
  static const double maxRadiusMetres = 50.0;

  /// Hazards further than this are NOT played at all (saves CPU).
  static const double audioRadiusMetres = 50.0;

  // ── Gain limits ───────────────────────────────────────────────
  /// Minimum gain below which we skip the JS call (inaudible anyway).
  static const double minAudibleGain = 0.05;

  /// Gain multiplier when TTS is speaking (audio ducking).
  static const double duckGain = 0.2;

  /// Gain multiplier when TTS is silent (normal playback).
  static const double normalGain = 1.0;

  // ── Pan limits ────────────────────────────────────────────────
  /// Bearing beyond this angle is clamped to hard left/right.
  /// Default 90°: if hazard is 90°+ right → full right pan.
  static const double maxBearingDegrees = 90.0;

  // ── Envelope (click prevention) ──────────────────────────────
  /// Attack time in seconds for oscillator envelope.
  static const double attackSecs = 0.01;

  /// Release time in seconds for oscillator envelope.
  static const double releaseSecs = 0.01;
}