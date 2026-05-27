// lib/ui/screens/navigation_screen.dart
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/models/hazard_pin.dart';
//import '../../core/models/app_latlng.dart';
import '../../services/orchestrator.dart';

class NavigationScreen extends StatefulWidget {
  final SoundMapOrchestrator orchestrator;

  const NavigationScreen({super.key, required this.orchestrator});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen>
    with TickerProviderStateMixin {
  late AnimationController _radarController;
  late AnimationController _pulseController;

  List<HazardPin> _hazards = [];
  double _compassHeading = 0;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();

    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    // Listen to orchestrator updates
    widget.orchestrator.addListener(_onUpdate);
  }

  void _onUpdate() {
    if (mounted) {
      setState(() {
        _hazards = widget.orchestrator.lastHazards;
        _compassHeading = widget.orchestrator.lastHeading;
        _isNavigating = widget.orchestrator.isRunning;
      });
    }
  }

  @override
  void dispose() {
    _radarController.dispose();
    _pulseController.dispose();
    widget.orchestrator.removeListener(_onUpdate);
    super.dispose();
  }

  Color _hazardColor(String type) {
    switch (type) {
      case 'open_drain':
        return const Color(0xFF1D5FA8);
      case 'construction':
        return const Color(0xFFB84030);
      case 'vendor_cart':
        return const Color(0xFF0D7A5F);
      case 'broken_path':
        return const Color(0xFFC47A15);
      default:
        return const Color(0xFF888580);
    }
  }

  String _hazardIcon(String type) {
    switch (type) {
      case 'open_drain':
        return '🕳️';
      case 'construction':
        return '🚧';
      case 'vendor_cart':
        return '🛒';
      case 'broken_path':
        return '⚠️';
      default:
        return '📍';
    }
  }

  String _hazardLabel(String type) {
    switch (type) {
      case 'open_drain':
        return 'Open Drain';
      case 'construction':
        return 'Construction';
      case 'vendor_cart':
        return 'Vendor Cart';
      case 'broken_path':
        return 'Broken Path';
      default:
        return 'Hazard';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ──
            _TopBar(
              compassHeading: _compassHeading,
              isNavigating: _isNavigating,
            ),

            // ── Radar ──
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _radarController,
                    _pulseController,
                  ]),
                  builder: (_, __) {
                    return CustomPaint(
                      painter: _RadarPainter(
                        hazards: _hazards,
                        compassHeading: _compassHeading,
                        radarProgress: _radarController.value,
                        pulseProgress: _pulseController.value,
                        isNavigating: _isNavigating,
                        hazardColor: _hazardColor,
                      ),
                    );
                  },
                ),
              ),
            ),

            // ── Nearest hazard card ──
            if (_hazards.isNotEmpty)
              _NearestHazardCard(
                hazard: _hazards.first,
                color: _hazardColor(_hazards.first.type),
                icon: _hazardIcon(_hazards.first.type),
                label: _hazardLabel(_hazards.first.type),
                compassHeading: _compassHeading,
              ),

            // ── Hazard list ──
            if (_hazards.length > 1)
              SizedBox(
                height: 80,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _hazards.length,
                  itemBuilder: (_, i) => _HazardChip(
                    hazard: _hazards[i],
                    color: _hazardColor(_hazards[i].type),
                    icon: _hazardIcon(_hazards[i].type),
                  ),
                ),
              ),

            // ── Bottom status bar ──
            _BottomBar(isNavigating: _isNavigating),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ── Top bar ──────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final double compassHeading;
  final bool isNavigating;

  const _TopBar({required this.compassHeading, required this.isNavigating});

  String get _cardinal {
    if (compassHeading >= 337.5 || compassHeading < 22.5) return 'N';
    if (compassHeading < 67.5) return 'NE';
    if (compassHeading < 112.5) return 'E';
    if (compassHeading < 157.5) return 'SE';
    if (compassHeading < 202.5) return 'S';
    if (compassHeading < 247.5) return 'SW';
    if (compassHeading < 292.5) return 'W';
    return 'NW';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          // Logo
          const Icon(Icons.spatial_audio, color: Color(0xFF6AADEA), size: 24),
          const SizedBox(width: 8),
          const Text(
            'SoundMap',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
              letterSpacing: 1,
            ),
          ),

          const Spacer(),

          // Compass
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1F2E),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF2A2F3E)),
            ),
            child: Row(
              children: [
                const Icon(Icons.explore, color: Color(0xFF6AADEA), size: 14),
                const SizedBox(width: 4),
                Text(
                  '${compassHeading.toInt()}° $_cardinal',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // GPS status
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isNavigating
                  ? const Color(0xFF4ECBA9)
                  : const Color(0xFF444441),
              boxShadow: isNavigating
                  ? [
                      BoxShadow(
                        color: const Color(0xFF4ECBA9).withValues(alpha: 0.5),
                        blurRadius: 6,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Nearest hazard card ──────────────────────────────────
class _NearestHazardCard extends StatelessWidget {
  final HazardPin hazard;
  final Color color;
  final String icon;
  final String label;
  final double compassHeading;

  const _NearestHazardCard({
    required this.hazard,
    required this.color,
    required this.icon,
    required this.label,
    required this.compassHeading,
  });

  String _direction() {
    // Calculate relative bearing
    final bearing = atan2(hazard.lng - 0, hazard.lat - 0) * 180 / pi;

    final relative = (bearing - compassHeading + 360) % 360;
    if (relative <= 30 || relative >= 330) return 'Ahead ↑';
    if (relative <= 90) return 'Right →';
    if (relative <= 180) return 'Behind ↓';
    if (relative <= 270) return 'Behind ←';
    return 'Left ←';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(icon, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${hazard.distanceMetres.toInt()}m away',
                  style: const TextStyle(
                    color: Color(0xFF888580),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          // Direction
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _direction(),
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Hazard chip ──────────────────────────────────────────
class _HazardChip extends StatelessWidget {
  final HazardPin hazard;
  final Color color;
  final String icon;

  const _HazardChip({
    required this.hazard,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 4),
          Text(
            '${hazard.distanceMetres.toInt()}m',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bottom status bar ────────────────────────────────────
class _BottomBar extends StatelessWidget {
  final bool isNavigating;
  const _BottomBar({required this.isNavigating});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A2F3E)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _StatusItem(
            icon: Icons.gps_fixed,
            label: 'GPS',
            active: isNavigating,
          ),
          _StatusItem(icon: Icons.cloud, label: 'Firebase', active: true),
          _StatusItem(icon: Icons.spatial_audio, label: 'Audio', active: true),
          _StatusItem(
            icon: Icons.record_voice_over,
            label: 'TTS',
            active: true,
          ),
          _StatusItem(icon: Icons.mic, label: 'Voice', active: isNavigating),
        ],
      ),
    );
  }
}

class _StatusItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;

  const _StatusItem({
    required this.icon,
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 18,
          color: active ? const Color(0xFF4ECBA9) : const Color(0xFF444441),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: active ? const Color(0xFF4ECBA9) : const Color(0xFF444441),
          ),
        ),
      ],
    );
  }
}

// ── Radar painter ────────────────────────────────────────
class _RadarPainter extends CustomPainter {
  final List<HazardPin> hazards;
  final double compassHeading;
  final double radarProgress;
  final double pulseProgress;
  final bool isNavigating;
  final Color Function(String) hazardColor;

  _RadarPainter({
    required this.hazards,
    required this.compassHeading,
    required this.radarProgress,
    required this.pulseProgress,
    required this.isNavigating,
    required this.hazardColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = min(size.width, size.height) / 2 - 20;

    // ── Background circles ──
    for (int i = 1; i <= 3; i++) {
      final r = maxRadius * i / 3;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = const Color(0xFF2A2F3E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5,
      );
      // Distance labels
      final dist = (50 * i / 3).toInt();
      final tp = TextPainter(
        text: TextSpan(
          text: '${dist}m',
          style: const TextStyle(color: Color(0xFF444441), fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(center.dx + r - tp.width - 4, center.dy - tp.height),
      );
    }

    // ── Compass lines ──
    for (int i = 0; i < 4; i++) {
      final angle = (i * 90 - compassHeading) * pi / 180;
      canvas.drawLine(
        center,
        Offset(
          center.dx + maxRadius * cos(angle),
          center.dy + maxRadius * sin(angle),
        ),
        Paint()
          ..color = const Color(0xFF2A2F3E)
          ..strokeWidth = 0.5,
      );
    }

    // ── Cardinal labels ──
    final cardinals = ['N', 'E', 'S', 'W'];
    for (int i = 0; i < 4; i++) {
      final angle = (i * 90 - compassHeading) * pi / 180;
      final pos = Offset(
        center.dx + (maxRadius + 14) * cos(angle),
        center.dy + (maxRadius + 14) * sin(angle),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: cardinals[i],
          style: TextStyle(
            color: cardinals[i] == 'N'
                ? const Color(0xFF6AADEA)
                : const Color(0xFF444441),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
    }

    // ── Radar sweep ──
    if (isNavigating) {
      final sweepAngle = radarProgress * 2 * pi;
      final sweepPaint = Paint()
        ..shader = SweepGradient(
          startAngle: sweepAngle - 0.8,
          endAngle: sweepAngle,
          colors: [
            Colors.transparent,
            const Color(0xFF6AADEA).withValues(alpha: 0.3),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: maxRadius))
        ..style = PaintingStyle.fill;

      canvas.drawCircle(center, maxRadius, sweepPaint);
    }

    // ── Hazard dots ──
    for (final hazard in hazards) {
      // Calculate angle relative to compass heading
      final absoluteBearing = atan2(
        hazard.lng - (hazard.lng),
        hazard.lat - (hazard.lat),
      );

      // Use index-based positioning for demo
      final idx = hazards.indexOf(hazard);
      final angle = (idx * 90.0 - compassHeading) * pi / 180;
      final normalDist = (hazard.distanceMetres / 50.0).clamp(0.1, 0.95);
      final r = maxRadius * normalDist;

      final dotPos = Offset(
        center.dx + r * cos(angle),
        center.dy + r * sin(angle),
      );

      final color = hazardColor(hazard.type);

      // Outer glow
      canvas.drawCircle(
        dotPos,
        14,
        Paint()
          ..color = color.withValues(alpha: 0.2)
          ..style = PaintingStyle.fill,
      );

      // Main dot
      canvas.drawCircle(dotPos, 8, Paint()..color = color);

      // Pulse ring
      canvas.drawCircle(
        dotPos,
        8 + pulseProgress * 8,
        Paint()
          ..color = color.withValues(alpha: 1 - pulseProgress)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      // Distance label
      final tp = TextPainter(
        text: TextSpan(
          text: '${hazard.distanceMetres.toInt()}m',
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(dotPos.dx - tp.width / 2, dotPos.dy + 12));
    }

    // ── User dot (centre) ──
    // Outer ring
    canvas.drawCircle(
      center,
      16 + pulseProgress * 4,
      Paint()
        ..color = const Color(
          0xFF6AADEA,
        ).withValues(alpha: 0.2 * (1 - pulseProgress))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Main dot
    canvas.drawCircle(center, 10, Paint()..color = const Color(0xFF6AADEA));

    // Heading arrow
    if (isNavigating) {
      final arrowAngle = -pi / 2; // always pointing up (ahead)
      final arrowEnd = Offset(
        center.dx + 20 * cos(arrowAngle),
        center.dy + 20 * sin(arrowAngle),
      );
      canvas.drawLine(
        center,
        arrowEnd,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => true;
}
