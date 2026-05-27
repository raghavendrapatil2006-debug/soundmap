// lib/ui/screens/session_stats_screen.dart
import 'package:flutter/material.dart';

class SessionStatsScreen extends StatefulWidget {
  final Duration duration;
  final int hazardsDetected;
  final int hazardsReported;
  final double distanceWalked;

  const SessionStatsScreen({
    super.key,
    required this.duration,
    required this.hazardsDetected,
    required this.hazardsReported,
    required this.distanceWalked,
  });

  @override
  State<SessionStatsScreen> createState() => _SessionStatsScreenState();
}

class _SessionStatsScreenState extends State<SessionStatsScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _countController;
  late Animation<double> _fadeAnim;

  int _displayHazards = 0;
  int _displayReported = 0;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);
    _countController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeController.forward();

    // Animate counters
    _countController.addListener(() {
      setState(() {
        _displayHazards = (widget.hazardsDetected * _countController.value)
            .toInt();
        _displayReported = (widget.hazardsReported * _countController.value)
            .toInt();
      });
    });
    _countController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _countController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    if (m == 0) return '${s}s';
    return '${m}m ${s}s';
  }

  String _safetyScore() {
    if (widget.hazardsDetected == 0) return '100';
    final score = 100 - (widget.hazardsDetected * 8).clamp(0, 60);
    return '$score';
  }

  Color _safetyColor() {
    final score = int.parse(_safetyScore());
    if (score >= 80) return const Color(0xFF4ECBA9);
    if (score >= 60) return const Color(0xFFC47A15);
    return const Color(0xFFB84030);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    const Text('📊', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Session Complete',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Here\'s how your navigation went',
                            style: TextStyle(
                              color: Color(0xFF888580),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Safety score big card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _safetyColor().withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _safetyColor().withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Route Safety Score',
                        style: TextStyle(
                          color: _safetyColor(),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_safetyScore()}%',
                        style: TextStyle(
                          color: _safetyColor(),
                          fontSize: 64,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      Text(
                        _safetyScore() == '100'
                            ? '🌟 Perfect — no hazards on your route!'
                            : int.parse(_safetyScore()) >= 80
                            ? '✅ Good — stay alert'
                            : '⚠️ Caution — hazardous area',
                        style: TextStyle(
                          color: _safetyColor().withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Stats grid
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: '⏱️',
                        value: _formatDuration(widget.duration),
                        label: 'Duration',
                        color: const Color(0xFF6AADEA),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: '🚶',
                        value: '${widget.distanceWalked.toStringAsFixed(0)}m',
                        label: 'Distance',
                        color: const Color(0xFF4ECBA9),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: '⚠️',
                        value: '$_displayHazards',
                        label: 'Hazards detected',
                        color: const Color(0xFFC47A15),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: '📍',
                        value: '$_displayReported',
                        label: 'Hazards reported',
                        color: const Color(0xFF1D5FA8),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Community impact
                if (widget.hazardsReported > 0)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1D5FA8).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF1D5FA8).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Text('🌍', style: TextStyle(fontSize: 24)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Community Impact',
                                style: TextStyle(
                                  color: Color(0xFF6AADEA),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Your ${widget.hazardsReported} report${widget.hazardsReported > 1 ? "s are" : " is"} now protecting others nearby.',
                                style: const TextStyle(
                                  color: Color(0xFF888580),
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                const Spacer(),

                // Done button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D5FA8),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String icon;
  final String value;
  final String label;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.w300,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Color(0xFF888580), fontSize: 11),
          ),
        ],
      ),
    );
  }
}
