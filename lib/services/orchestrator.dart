// lib/services/orchestrator.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';

import '../layers/layer1_sensors/gps_service.dart';
import '../layers/layer1_sensors/compass_service.dart';
import '../layers/layer2_navigation/hazard_checker.dart';
import '../layers/layer2_navigation/route_calculator.dart';
import '../layers/layer2_navigation/navigation_engine.dart';
import '../layers/layer3_data/hazard_database.dart';
import '../layers/layer4_audio/spatial_audio_engine.dart';
import '../layers/layer5_output/tts_service.dart';
import '../core/models/app_latlng.dart';
import '../core/models/hazard_pin.dart';
import '../layers/layer5_output/haptic_service.dart';

class SoundMapOrchestrator extends ChangeNotifier {
  final GpsService _gps;
  final CompassService _compass;
  final HazardChecker _hazardChecker;
  final HazardDatabase _hazardDb;
  final SpatialAudioEngine _audio;
  final TtsService _tts;
  late final NavigationEngine _navEngine;

  Timer? _timer;
  bool _running = false;

  // =====================================================
  // DANGER ZONE STATE
  // =====================================================

  bool _dangerZoneActive = false;
  bool get isDangerZone => _dangerZoneActive;

  // =====================================================
  // SESSION ANALYTICS
  // =====================================================

  DateTime? _sessionStart;
  int _hazardsDetectedCount = 0;
  int _hazardsReportedCount = 0;
  double _distanceWalked = 0;
  AppLatLng? _lastTickPosition;

  // Getters
  Duration get sessionDuration => _sessionStart != null
      ? DateTime.now().difference(_sessionStart!)
      : Duration.zero;

  int get hazardsDetectedTotal => _hazardsDetectedCount;

  int get hazardsReportedTotal => _hazardsReportedCount;

  double get distanceWalked => _distanceWalked;

  AppLatLng? _lastPosition;
  List<HazardPin> _lastHazards = [];
  double _lastHeading = 0;

  final Map<String, DateTime> _lastAnnounced = {};
  static const _announceCooldown = Duration(seconds: 15);

  SoundMapOrchestrator({
    required GpsService gps,
    required CompassService compass,
    required HazardChecker hazardChecker,
    required HazardDatabase hazardDb,
    required SpatialAudioEngine audio,
    required TtsService tts,
  }) : _gps = gps,
       _compass = compass,
       _hazardChecker = hazardChecker,
       _hazardDb = hazardDb,
       _audio = audio,
       _tts = tts {
    _navEngine = NavigationEngine(routeCalc: RouteCalculator());

    // Initialize haptics
    HapticService.init();

    _navEngine.onInstruction = (instruction) {
      _tts.speak(instruction, priority: TtsPriority.urgent);
    };

    _navEngine.onArrived = () {
      _tts.speak('You have arrived!', priority: TtsPriority.urgent);
      stop();
    };

    _navEngine.onError = (error) {
      _tts.speak(error, priority: TtsPriority.urgent);
    };
  }

  /// Navigate to a destination
  Future<void> navigateTo(AppLatLng destination) async {
    final pos = await _gps.currentPosition();

    if (pos == null) {
      await _tts.speak('Cannot get your location. Please try again.');
      return;
    }

    await _navEngine.startNavigation(from: pos, to: destination);
  }

  /// Start the 500ms heartbeat loop
  Future<void> start() async {
    if (_running) return;

    final hasPermission = await _gps.requestPermission();

    if (!hasPermission) {
      await _tts.speak('Location permission required for navigation.');
      return;
    }

    _compass.init();
    _running = true;

    // =====================================================
    // RESET SESSION ANALYTICS
    // =====================================================

    _sessionStart = DateTime.now();
    _hazardsDetectedCount = 0;
    _hazardsReportedCount = 0;
    _distanceWalked = 0;
    _lastTickPosition = null;

    await _tts.speak('Navigation started. Listening for hazards.');

    _timer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) async => await _tick(),
    );
  }

  /// Stop everything
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _running = false;

    _navEngine.stopNavigation();

    await _tts.speak('Navigation stopped.');

    notifyListeners();
  }

  /// Report a hazard at current location
  Future<void> reportHazardAtCurrentLocation({String type = 'unknown'}) async {
    final pos = _lastPosition;

    if (pos == null) {
      await _tts.speak('Cannot get location to report hazard.');
      return;
    }

    await _hazardDb.reportHazard(location: pos, type: type);

    // Track reports
    _hazardsReportedCount++;

    // Success haptic
    await HapticService.success();

    await _tts.confirmHazardReport();
  }

  /// One heartbeat tick
  Future<void> _tick() async {
    final pos = await _gps.currentPosition();

    if (pos == null) return;

    _lastPosition = pos;

    final heading = _compass.currentHeading;
    _lastHeading = heading;

    final hazards = await _hazardChecker.getNearbyHazards(pos);

    _lastHazards = hazards;

    // =====================================================
    // SESSION TRACKING
    // =====================================================

    // Track unique hazards seen
    _hazardsDetectedCount = max(_hazardsDetectedCount, hazards.length);

    // Track distance walked
    if (_lastTickPosition != null) {
      _distanceWalked += _haversineDistance(_lastTickPosition!, pos);
    }

    _lastTickPosition = pos;

    // =====================================================
    // DANGER ZONE CHECK
    // =====================================================

    final closeHazards = hazards.where((h) => h.distanceMetres <= 20).length;

    if (closeHazards >= 3 && !_dangerZoneActive) {
      _dangerZoneActive = true;

      await _tts.speak(
        'Caution. High hazard density ahead.',
        priority: TtsPriority.urgent,
      );
    } else if (closeHazards < 3) {
      _dangerZoneActive = false;
    }

    // =====================================================
    // HAPTIC ALERTS
    // =====================================================

    // Buzz when new hazard enters 10m radius
    for (final h in hazards) {
      if (h.distanceMetres <= 10) {
        final key = 'haptic_${h.type}_${h.lat.toStringAsFixed(3)}';

        if (!_lastAnnounced.containsKey(key)) {
          _lastAnnounced[key] = DateTime.now();

          await HapticService.hazardDetected(h.type);
        }
      }
    }

    // Notify UI
    notifyListeners();

    await _audio.update(
      nearbyHazards: hazards,
      compassHeading: heading,
      userPosition: pos,
    );

    final navInstruction = _navEngine.update(pos);

    if (navInstruction != null) {
      await _tts.speak(navInstruction, priority: TtsPriority.urgent);
    }

    if (hazards.isNotEmpty && !_navEngine.isNavigating) {
      final closest = hazards.first;

      final key =
          '${closest.type}_'
          '${closest.lat.toStringAsFixed(4)}_'
          '${closest.lng.toStringAsFixed(4)}';

      final lastTime = _lastAnnounced[key];

      if (lastTime == null ||
          DateTime.now().difference(lastTime) > _announceCooldown) {
        _lastAnnounced[key] = DateTime.now();

        await _tts.announceHazard(closest.type, closest.distanceMetres);
      }
    }
  }

  // =====================================================
  // DISTANCE HELPER
  // =====================================================

  double _haversineDistance(AppLatLng from, AppLatLng to) {
    const R = 6371000.0;

    final dLat = (to.latitude - from.latitude) * 3.14159 / 180;

    final dLng = (to.longitude - from.longitude) * 3.14159 / 180;

    final a = dLat * dLat + dLng * dLng;

    return R * sqrt(a);
  }

  bool get isRunning => _running;

  AppLatLng? get lastPosition => _lastPosition;

  List<HazardPin> get lastHazards => _lastHazards;

  double get lastHeading => _lastHeading;

  NavigationEngine get navigationEngine => _navEngine;

  HazardDatabase get hazardDatabase => _hazardDb;

  int get nearbyHazardCount => _lastHazards.length;
}
