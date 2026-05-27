// lib/core/models/hazard_pin.dart
// Simple data model for a hazard pin.
// Layer 3 (Firestore) will populate these fields.

class HazardPin {
  final double lat;
  final double lng;
  final String type;          // 'open_drain', 'construction', etc.
  final int severity;         // 1 = low, 2 = medium, 3 = high
  final double distanceMetres; // pre-calculated by Layer 2

  const HazardPin({
    required this.lat,
    required this.lng,
    required this.type,
    required this.severity,
    required this.distanceMetres,
  });

  // Convenience factory from Firestore document
  factory HazardPin.fromMap(Map<String, dynamic> map, double distance) {
    return HazardPin(
      lat: (map['lat'] as num).toDouble(),
      lng: (map['lng'] as num).toDouble(),
      type: map['type'] as String? ?? 'unknown',
      severity: (map['severity'] as num?)?.toInt() ?? 1,
      distanceMetres: distance,
    );
  }
}