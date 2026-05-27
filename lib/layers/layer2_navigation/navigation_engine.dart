// lib/layers/layer2_navigation/navigation_engine.dart
import 'dart:math';
import '../../core/models/app_latlng.dart';
import 'route_calculator.dart';

enum NavigationState { idle, calculating, navigating, arrived, error }

class NavigationEngine {
  final RouteCalculator _routeCalc;

  NavigationState _state = NavigationState.idle;
  RouteResult? _currentRoute;
  int _currentStepIndex = 0;
  AppLatLng? _destination;
  String _lastInstruction = '';

  Function(String instruction)? onInstruction;
  Function()? onArrived;
  Function(String error)? onError;

  NavigationEngine({required RouteCalculator routeCalc})
    : _routeCalc = routeCalc;

  Future<void> startNavigation({
    required AppLatLng from,
    required AppLatLng to,
  }) async {
    _state = NavigationState.calculating;
    _destination = to;
    _currentStepIndex = 0;

    final route = await _routeCalc.calculate(origin: from, destination: to);

    if (route == null || route.steps.isEmpty) {
      _state = NavigationState.error;
      onError?.call('Could not calculate route. Please try again.');
      return;
    }

    _currentRoute = route;
    _state = NavigationState.navigating;

    final distText = route.totalDistanceMetres < 1000
        ? '${route.totalDistanceMetres.toInt()} metres'
        : '${(route.totalDistanceMetres / 1000).toStringAsFixed(1)} kilometres';

    final mins = (route.estimatedSeconds / 60).ceil();
    _speak(
      'Route calculated. $distText, about $mins minutes. '
      '${route.steps.first.instruction}',
    );
  }

  String? update(AppLatLng userPos) {
    if (_state != NavigationState.navigating) return null;
    if (_currentRoute == null) return null;

    final steps = _currentRoute!.steps;
    if (_currentStepIndex >= steps.length) return null;

    final currentStep = steps[_currentStepIndex];

    final distToStep = _haversine(
      userPos.latitude,
      userPos.longitude,
      currentStep.location.latitude,
      currentStep.location.longitude,
    );

    if (_currentStepIndex == steps.length - 1 && distToStep < 15) {
      _state = NavigationState.arrived;
      onArrived?.call();
      return 'You have arrived at your destination.';
    }

    if (distToStep < 20 && _currentStepIndex < steps.length - 1) {
      _currentStepIndex++;
      final nextStep = steps[_currentStepIndex];
      final instruction =
          '${nextStep.instruction} in '
          '${nextStep.distanceMetres.toInt()} metres';
      _lastInstruction = instruction;
      return instruction;
    }

    if (distToStep < 30 && distToStep > 20) {
      final upcoming = currentStep.instruction;
      if (upcoming != _lastInstruction &&
          upcoming != 'Start walking' &&
          upcoming != 'Continue') {
        _lastInstruction = upcoming;
        return '$upcoming ahead';
      }
    }

    return null;
  }

  void stopNavigation() {
    _state = NavigationState.idle;
    _currentRoute = null;
    _currentStepIndex = 0;
    _destination = null;
    _lastInstruction = '';
  }

  double remainingDistance(AppLatLng userPos) {
    if (_currentRoute == null || _destination == null) return 0;
    return _haversine(
      userPos.latitude,
      userPos.longitude,
      _destination!.latitude,
      _destination!.longitude,
    );
  }

  String get currentInstruction {
    if (_currentRoute == null) return '';
    if (_currentStepIndex >= _currentRoute!.steps.length) return '';
    return _currentRoute!.steps[_currentStepIndex].instruction;
  }

  void _speak(String text) {
    onInstruction?.call(text);
    _lastInstruction = text;
  }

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

  NavigationState get state => _state;
  RouteResult? get currentRoute => _currentRoute;
  bool get isNavigating => _state == NavigationState.navigating;
}
