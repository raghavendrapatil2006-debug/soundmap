// lib/layers/layer3_data/hazard_database.dart
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../core/models/hazard_pin.dart';
import '../../core/models/app_latlng.dart';

class HazardDatabase {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'hazard_pins';

  // ── Add a new hazard pin ─────────────────────────────────
  Future<String?> addPin({
    required AppLatLng location,
    required String type,
    required int severity,
    bool reportedByUser = false,
    int expiryHours = 24,
  }) async {
    try {
      final doc = await _db.collection(_collection).add({
        'lat': location.latitude,
        'lng': location.longitude,
        'type': type,
        'severity': severity,
        'reportedByUser': reportedByUser,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(Duration(hours: expiryHours)),
        ),
        'active': true,
      });
      debugPrint('✅ Hazard pin added: ${doc.id}');
      return doc.id;
    } catch (e) {
      debugPrint('❌ Failed to add pin: $e');
      return null;
    }
  }

  // ── Get hazards near a location ──────────────────────────
  Future<List<HazardPin>> getHazardsNear(
    AppLatLng userPos, {
    double radiusMetres = 50.0,
  }) async {
    debugPrint('🔥 Fetching hazards from Firestore...');
    try {
      final snapshot = await _db
          .collection(_collection)
          .where('active', isEqualTo: true)
          .get();

      final now = DateTime.now();
      final delta = radiusMetres / 111000;
      final List<HazardPin> pins = [];

      for (final doc in snapshot.docs) {
        final data = doc.data();

        final expiresAt = (data['expiresAt'] as Timestamp?)?.toDate();
        if (expiresAt != null && expiresAt.isBefore(now)) {
          doc.reference.update({'active': false});
          continue;
        }

        final pinLat = (data['lat'] as num).toDouble();
        final pinLng = (data['lng'] as num).toDouble();

        if (pinLat < userPos.latitude - delta ||
            pinLat > userPos.latitude + delta ||
            pinLng < userPos.longitude - delta ||
            pinLng > userPos.longitude + delta) {
          continue;
        }

        final dist = _haversine(
          userPos.latitude,
          userPos.longitude,
          pinLat,
          pinLng,
        );

        if (dist <= radiusMetres) {
          debugPrint('🔥 Found hazard: ${data['type']} at ${dist.toInt()}m');
          pins.add(
            HazardPin(
              lat: pinLat,
              lng: pinLng,
              type: data['type'] as String? ?? 'unknown',
              severity: (data['severity'] as num?)?.toInt() ?? 1,
              distanceMetres: dist,
            ),
          );
        }
      }

      pins.sort((a, b) => a.distanceMetres.compareTo(b.distanceMetres));
      debugPrint('🔥 Total hazards found: ${pins.length}');
      return pins;
    } catch (e) {
      debugPrint('❌ Firestore error: $e');
      return [];
    }
  }

  // ── Report a hazard at current location ─────────────────
  Future<void> reportHazard({
    required AppLatLng location,
    String type = 'unknown',
  }) async {
    await addPin(
      location: location,
      type: type,
      severity: 2,
      reportedByUser: true,
      expiryHours: 6,
    );
  }

  // ── Deactivate a hazard ──────────────────────────────────
  Future<void> deactivatePin(String pinId) async {
    try {
      await _db.collection(_collection).doc(pinId).update({'active': false});
    } catch (e) {
      debugPrint('❌ Failed to deactivate pin: $e');
    }
  }

  // ── Real-time stream of nearby hazards ───────────────────
  Stream<List<HazardPin>> hazardStream(AppLatLng userPos) {
    return _db
        .collection(_collection)
        .where('active', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          final delta = 50.0 / 111000;
          final pins = <HazardPin>[];

          for (final doc in snapshot.docs) {
            final data = doc.data();
            final pinLat = (data['lat'] as num).toDouble();
            final pinLng = (data['lng'] as num).toDouble();

            if (pinLat < userPos.latitude - delta ||
                pinLat > userPos.latitude + delta ||
                pinLng < userPos.longitude - delta ||
                pinLng > userPos.longitude + delta) {
              continue;
            }

            final dist = _haversine(
              userPos.latitude,
              userPos.longitude,
              pinLat,
              pinLng,
            );

            if (dist <= 50) {
              pins.add(
                HazardPin(
                  lat: pinLat,
                  lng: pinLng,
                  type: data['type'] as String? ?? 'unknown',
                  severity: (data['severity'] as num?)?.toInt() ?? 1,
                  distanceMetres: dist,
                ),
              );
            }
          }

          pins.sort((a, b) => a.distanceMetres.compareTo(b.distanceMetres));
          return pins;
        });
  }

  // ── Haversine distance formula ───────────────────────────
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
