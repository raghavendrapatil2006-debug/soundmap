// lib/layers/layer2_navigation/hazard_checker.dart
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../core/models/hazard_pin.dart';
import '../../core/models/app_latlng.dart';
import '../layer3_data/hazard_database.dart';

class HazardChecker {
  final double radiusMetres;
  final HazardDatabase? _database;

  HazardChecker({this.radiusMetres = 50.0, HazardDatabase? database})
    : _database = database;

  Future<List<HazardPin>> getNearbyHazards(AppLatLng userPos) async {
    if (_database != null) {
      try {
        final pins = await _database!.getHazardsNear(
          userPos,
          radiusMetres: radiusMetres,
        );
        debugPrint('🔍 Firestore returned ${pins.length} pins');
        if (pins.isNotEmpty) return pins;
      } catch (e) {
        debugPrint('❌ HazardChecker Firestore error: $e');
      }
    } else {
      debugPrint('⚠️ No database provided — using mock');
    }
    debugPrint('📍 Using mock hazards');
    return _getMockHazards(userPos);
  }

  List<HazardPin> _getMockHazards(AppLatLng userPos) {
    final mocks = [
      _mock(userPos.latitude + 0.0003, userPos.longitude, 'open_drain', 3),
      _mock(
        userPos.latitude + 0.0001,
        userPos.longitude + 0.0001,
        'construction',
        2,
      ),
      _mock(userPos.latitude, userPos.longitude - 0.00015, 'vendor_cart', 1),
      _mock(
        userPos.latitude - 0.00007,
        userPos.longitude + 0.00007,
        'broken_path',
        2,
      ),
    ];

    return mocks
        .map((h) {
          final dist = _haversine(
            userPos.latitude,
            userPos.longitude,
            h.lat,
            h.lng,
          );
          return HazardPin(
            lat: h.lat,
            lng: h.lng,
            type: h.type,
            severity: h.severity,
            distanceMetres: dist,
          );
        })
        .where((h) => h.distanceMetres <= radiusMetres)
        .toList()
      ..sort((a, b) => a.distanceMetres.compareTo(b.distanceMetres));
  }

  HazardPin _mock(double lat, double lng, String type, int sev) => HazardPin(
    lat: lat,
    lng: lng,
    type: type,
    severity: sev,
    distanceMetres: 0,
  );

  double _haversine(double lat1, double lng1, double lat2, double lng2) {
    const R = 6371000.0;
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLng / 2) * sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _toRad(double deg) => deg * pi / 180;
}
