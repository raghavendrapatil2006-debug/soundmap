// lib/layers/layer4_audio/tone_profiles.dart
// Defines the sonic identity of every hazard type.
// No dependencies — pure data.

enum HazardType { openDrain, construction, vendorCart, brokenPath, unknown }

class ToneProfile {
  final String oscillatorType; // 'sine' | 'sawtooth' | 'noise'
  final int frequency;         // Hz — ignored for noise type
  final List<int> pattern;     // alternating ON/OFF durations in ms
                                // [onMs, offMs, onMs, offMs ...]

  const ToneProfile({
    required this.oscillatorType,
    required this.frequency,
    required this.pattern,
  });
}

// The master map: hazard type → sound character
// Design rule: lower freq = ground-level danger, higher = head-height obstacle
const Map<HazardType, ToneProfile> kToneProfiles = {
  HazardType.openDrain: ToneProfile(
    oscillatorType: 'sine',
    frequency: 100,             // deep rumble — feels like something below you
    pattern: [500, 500],        // slow pulse, 1 Hz
  ),
  HazardType.construction: ToneProfile(
    oscillatorType: 'sawtooth',
    frequency: 550,             // buzzy — matches construction machinery feel
    pattern: [120, 120, 120, 1500], // triple beep then pause
  ),
  HazardType.vendorCart: ToneProfile(
    oscillatorType: 'sine',
    frequency: 1050,            // bright chime — non-alarming, navigable
    pattern: [80, 3000],        // single ping, long gap
  ),
  HazardType.brokenPath: ToneProfile(
    oscillatorType: 'noise',
    frequency: 0,               // noise: freq is ignored
    pattern: [200, 1500],       // short gravel-texture burst
  ),
  HazardType.unknown: ToneProfile(
    oscillatorType: 'sine',
    frequency: 440,             // neutral A tone
    pattern: [300, 700],
  ),
};

// Helper: convert the Firestore string field to enum
HazardType hazardTypeFromString(String value) {
  switch (value) {
    case 'open_drain':    return HazardType.openDrain;
    case 'construction':  return HazardType.construction;
    case 'vendor_cart':   return HazardType.vendorCart;
    case 'broken_path':   return HazardType.brokenPath;
    default:              return HazardType.unknown;
  }
}