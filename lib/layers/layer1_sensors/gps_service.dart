// lib/layers/layer1_sensors/gps_service.dart
// Handles all GPS operations:
// - Permission requests
// - One-shot position reads
// - Continuous position stream
// - Distance calculation between two points

import 'dart:math';
import 'package:geolocator/geolocator.dart';
import '../../core/models/app_latlng.dart';

class GpsService {
  bool _permissionGranted = false;

  // ── Permission ──────────────────────────────────────────
  Future<bool> requestPermission() async {
    // Check if location services are enabled on device
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      // User permanently denied — open app settings
      await Geolocator.openAppSettings();
      return false;
    }

    _permissionGranted =
        permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
    return _permissionGranted;
  }

  // ── One-shot position read ───────────────────────────────
  Future<AppLatLng?> currentPosition() async {
    if (!_permissionGranted) return null;

    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      return AppLatLng(pos.latitude, pos.longitude);
    } catch (e) {
      return null;
    }
  }

  // ── Continuous stream ────────────────────────────────────
  // Emits a new position every time user moves 2+ metres
  Stream<AppLatLng> positionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2, // metres — reduces battery drain
      ),
    ).map((pos) => AppLatLng(pos.latitude, pos.longitude));
  }

  // ── Distance between two GPS points ─────────────────────
  // Uses Haversine formula — accurate to within 0.5%
  double distanceBetween(AppLatLng from, AppLatLng to) {
    const R = 6371000.0; // Earth radius in metres
    final dLat = _toRad(to.latitude - from.latitude);
    final dLng = _toRad(to.longitude - from.longitude);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(from.latitude)) *
            cos(_toRad(to.latitude)) *
            sin(dLng / 2) *
            sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  // ── Bearing between two GPS points ──────────────────────
  // Returns degrees 0–360 (0 = North, 90 = East)
  double bearingBetween(AppLatLng from, AppLatLng to) {
    final dLng = _toRad(to.longitude - from.longitude);
    final lat1 = _toRad(from.latitude);
    final lat2 = _toRad(to.latitude);
    final y = sin(dLng) * cos(lat2);
    final x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLng);
    double bearing = _toDeg(atan2(y, x)).remainder(360);
    if (bearing < 0) bearing += 360;
    return bearing;
  }

  // ── Check if GPS is available ────────────────────────────
  Future<bool> isAvailable() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  // ── Open location settings on device ────────────────────
  Future<void> openSettings() async {
    await Geolocator.openLocationSettings();
  }

  double _toRad(double deg) => deg * pi / 180;
  double _toDeg(double rad) => rad * 180 / pi;

  bool get isPermissionGranted => _permissionGranted;
}
