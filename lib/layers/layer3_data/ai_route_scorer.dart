// lib/layers/layer3_data/ai_route_scorer.dart
// Scores route segments based on hazard density,
// time of day, and severity. This is the "AI" layer.

import '../../core/models/hazard_pin.dart';
import '../../core/models/app_latlng.dart';

class RouteScore {
  final double score; // 0.0 (dangerous) to 1.0 (safe)
  final String safetyLevel; // 'safe', 'caution', 'avoid'
  final String reason;

  const RouteScore({
    required this.score,
    required this.safetyLevel,
    required this.reason,
  });
}

class AiRouteScorer {
  /// Score a route segment based on nearby hazards
  RouteScore scoreSegment({
    required List<HazardPin> hazards,
    required AppLatLng from,
    required AppLatLng to,
  }) {
    if (hazards.isEmpty) {
      return const RouteScore(
        score: 1.0,
        safetyLevel: 'safe',
        reason: 'No hazards detected',
      );
    }

    // Factor 1: Hazard density (more hazards = lower score)
    final densityPenalty = (hazards.length * 0.1).clamp(0.0, 0.5);

    // Factor 2: Severity weighted average
    final avgSeverity =
        hazards.map((h) => h.severity).reduce((a, b) => a + b) / hazards.length;
    final severityPenalty = ((avgSeverity - 1) / 2) * 0.4;

    // Factor 3: Time of day
    final hourPenalty = _timeOfDayPenalty();

    // Factor 4: High severity hazards in path
    final hasHighSeverity = hazards.any((h) => h.severity == 3);
    final highSeverityPenalty = hasHighSeverity ? 0.2 : 0.0;

    final totalPenalty =
        densityPenalty + severityPenalty + hourPenalty + highSeverityPenalty;

    final score = (1.0 - totalPenalty).clamp(0.0, 1.0);

    return RouteScore(
      score: score,
      safetyLevel: _safetyLevel(score),
      reason: _reason(hazards, score),
    );
  }

  /// Penalty based on time of day
  /// Night time = higher risk for visually impaired users
  double _timeOfDayPenalty() {
    final hour = DateTime.now().hour;
    if (hour >= 22 || hour < 6) return 0.15; // night
    if (hour >= 18 || hour < 8) return 0.08; // dusk/dawn
    return 0.0; // daytime
  }

  String _safetyLevel(double score) {
    if (score >= 0.7) return 'safe';
    if (score >= 0.4) return 'caution';
    return 'avoid';
  }

  String _reason(List<HazardPin> hazards, double score) {
    if (score >= 0.7) return 'Route looks clear';
    final types = hazards.map((h) => h.type).toSet().join(', ');
    if (score >= 0.4) return 'Caution: $types nearby';
    return 'Avoid: high hazard density ($types)';
  }

  /// Score multiple routes and return the safest one
  int safestRouteIndex({required List<List<HazardPin>> routeHazards}) {
    if (routeHazards.isEmpty) return 0;

    double bestScore = -1;
    int bestIndex = 0;

    for (int i = 0; i < routeHazards.length; i++) {
      final score = scoreSegment(
        hazards: routeHazards[i],
        from: const AppLatLng(0, 0),
        to: const AppLatLng(0, 0),
      ).score;
      if (score > bestScore) {
        bestScore = score;
        bestIndex = i;
      }
    }
    return bestIndex;
  }
}
