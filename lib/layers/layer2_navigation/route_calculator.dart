// lib/layers/layer2_navigation/route_calculator.dart
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../../core/models/app_latlng.dart';

class RouteStep {
  final AppLatLng location;
  final String instruction;
  final double distanceMetres;
  final double bearingDegrees;

  const RouteStep({
    required this.location,
    required this.instruction,
    required this.distanceMetres,
    required this.bearingDegrees,
  });
}

class RouteResult {
  final List<AppLatLng> waypoints;
  final List<RouteStep> steps;
  final double totalDistanceMetres;
  final int estimatedSeconds;

  const RouteResult({
    required this.waypoints,
    required this.steps,
    required this.totalDistanceMetres,
    required this.estimatedSeconds,
  });
}

class RouteCalculator {
  static const String _osrmBase =
      'https://router.project-osrm.org/route/v1/foot';

  Future<RouteResult?> calculate({
    required AppLatLng origin,
    required AppLatLng destination,
  }) async {
    try {
      final url = Uri.parse(
        '$_osrmBase/${origin.longitude},${origin.latitude}'
        ';${destination.longitude},${destination.latitude}'
        '?steps=true&geometries=geojson&overview=full',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        return _fallbackRoute(origin, destination);
      }

      final data = json.decode(response.body);
      if (data['code'] != 'Ok') {
        return _fallbackRoute(origin, destination);
      }

      final route = data['routes'][0];
      final legs = route['legs'] as List;
      final geometry = route['geometry']['coordinates'] as List;

      final waypoints = geometry.map((coord) {
        return AppLatLng(
          (coord[1] as num).toDouble(),
          (coord[0] as num).toDouble(),
        );
      }).toList();

      final steps = <RouteStep>[];
      for (final leg in legs) {
        for (final step in leg['steps'] as List) {
          final maneuver = step['maneuver'];
          final loc = maneuver['location'] as List;
          steps.add(
            RouteStep(
              location: AppLatLng(
                (loc[1] as num).toDouble(),
                (loc[0] as num).toDouble(),
              ),
              instruction: _buildInstruction(maneuver),
              distanceMetres: (step['distance'] as num).toDouble(),
              bearingDegrees:
                  (maneuver['bearing_after'] as num?)?.toDouble() ?? 0,
            ),
          );
        }
      }

      return RouteResult(
        waypoints: waypoints,
        steps: steps,
        totalDistanceMetres: (route['distance'] as num).toDouble(),
        estimatedSeconds: (route['duration'] as num).toInt(),
      );
    } catch (e) {
      return _fallbackRoute(origin, destination);
    }
  }

  RouteResult _fallbackRoute(AppLatLng origin, AppLatLng destination) {
    final dist = _haversine(
      origin.latitude,
      origin.longitude,
      destination.latitude,
      destination.longitude,
    );
    final bearing = _bearing(origin, destination);

    return RouteResult(
      waypoints: [origin, destination],
      steps: [
        RouteStep(
          location: origin,
          instruction: 'Head towards destination',
          distanceMetres: dist,
          bearingDegrees: bearing,
        ),
        RouteStep(
          location: destination,
          instruction: 'You have arrived',
          distanceMetres: 0,
          bearingDegrees: 0,
        ),
      ],
      totalDistanceMetres: dist,
      estimatedSeconds: (dist / 1.4).round(),
    );
  }

  String _buildInstruction(Map<String, dynamic> maneuver) {
    final type = maneuver['type'] as String? ?? '';
    final modifier = maneuver['modifier'] as String? ?? '';

    return switch (type) {
      'turn' => switch (modifier) {
        'left' => 'Turn left',
        'right' => 'Turn right',
        'sharp left' => 'Turn sharp left',
        'sharp right' => 'Turn sharp right',
        'slight left' => 'Keep left',
        'slight right' => 'Keep right',
        'uturn' => 'Make a U-turn',
        _ => 'Continue straight',
      },
      'depart' => 'Start walking',
      'arrive' => 'You have arrived',
      'merge' => 'Merge $modifier',
      'fork' => 'Keep $modifier at the fork',
      'roundabout' => 'Enter the roundabout',
      _ => 'Continue',
    };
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

  double _bearing(AppLatLng from, AppLatLng to) {
    final dLng = _toRad(to.longitude - from.longitude);
    final lat1 = _toRad(from.latitude);
    final lat2 = _toRad(to.latitude);
    final y = sin(dLng) * cos(lat2);
    final x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLng);
    double b = _toDeg(atan2(y, x)).remainder(360);
    if (b < 0) b += 360;
    return b;
  }

  double _toRad(double deg) => deg * pi / 180;
  double _toDeg(double rad) => rad * 180 / pi;
}
