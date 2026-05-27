// lib/core/models/app_latlng.dart
class AppLatLng {
  final double latitude;
  final double longitude;

  const AppLatLng(this.latitude, this.longitude);

  // Distance-based equality — same point if within 1 metre
  @override
  bool operator ==(Object other) {
    if (other is! AppLatLng) return false;
    return (latitude - other.latitude).abs() < 0.00001 &&
        (longitude - other.longitude).abs() < 0.00001;
  }

  @override
  int get hashCode => latitude.hashCode ^ longitude.hashCode;

  @override
  String toString() =>
      'AppLatLng(${latitude.toStringAsFixed(6)}, '
      '${longitude.toStringAsFixed(6)})';
}
