// lib/layers/layer4_audio/spatial_audio_engine.dart

import 'package:flutter/widgets.dart'; // ← fixes 'Widget' undefined
import '../../core/models/hazard_pin.dart'; // ← fixes 'HazardPin' undefined
import '../../core/models/app_latlng.dart'; // ← fixes 'LatLng' undefined (no google_maps needed)
import 'audio_web_bridge.dart';
import 'bearing_to_pan.dart';
import 'distance_to_gain.dart';

class SpatialAudioEngine {
  final AudioWebBridge _bridge;

  SpatialAudioEngine({required AudioWebBridge bridge}) : _bridge = bridge;

  /// Call once at app startup.
  Future<void> init() => _bridge.init();

  /// Mount this 1×1 hidden widget inside NavigationScreen.
  Widget buildHiddenWebView() => _bridge.buildHiddenWebView();

  /// Called every 500 ms by the Orchestrator.
  Future<void> update({
    required List<HazardPin> nearbyHazards,
    required double compassHeading,
    required AppLatLng userPosition, // ← AppLatLng, not google's LatLng
  }) async {
    for (final hazard in nearbyHazards) {
      final bearing = relativeBearing(
        userLat: userPosition.latitude,
        userLng: userPosition.longitude,
        hazardLat: hazard.lat,
        hazardLng: hazard.lng,
        compassHeading: compassHeading,
      );

      final pan = bearingToPan(bearing);
      final gain =
          distanceToGain(hazard.distanceMetres) *
          severityMultiplier(hazard.severity);

      await _bridge.playHazard(hazardType: hazard.type, pan: pan, gain: gain);
    }
  }
}
