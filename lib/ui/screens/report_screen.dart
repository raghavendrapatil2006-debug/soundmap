// lib/ui/screens/report_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../../layers/layer3_data/hazard_database.dart';
import '../../core/models/app_latlng.dart';
import '../../core/models/hazard_pin.dart';

class ReportScreen extends StatefulWidget {
  final HazardDatabase hazardDb;
  final AppLatLng? currentLocation;

  const ReportScreen({
    super.key,
    required this.hazardDb,
    this.currentLocation,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  String? _selectedType;
  int _severity = 2;
  bool _submitting = false;
  bool _submitted = false;
  List<HazardPin> _nearbyPins = [];
  bool _loadingPins = true;
  AppLatLng? _currentLocation;
  Timer? _locationTimer;

  final List<Map<String, dynamic>> _hazardTypes = [
    {
      'type': 'open_drain',
      'label': 'Open Drain',
      'icon': '🕳️',
      'desc': 'Uncovered drain or pit',
      'color': const Color(0xFF1D5FA8),
    },
    {
      'type': 'construction',
      'label': 'Construction',
      'icon': '🚧',
      'desc': 'Roadwork or building site',
      'color': const Color(0xFFB84030),
    },
    {
      'type': 'vendor_cart',
      'label': 'Vendor Cart',
      'icon': '🛒',
      'desc': 'Street vendor blocking path',
      'color': const Color(0xFF0D7A5F),
    },
    {
      'type': 'broken_path',
      'label': 'Broken Path',
      'icon': '⚠️',
      'desc': 'Uneven or damaged footpath',
      'color': const Color(0xFFC47A15),
    },
  ];

  @override
  void initState() {
    super.initState();
    _currentLocation = widget.currentLocation;
    _loadNearbyPins();
    // Refresh location every 3 seconds
    _locationTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadNearbyPins() async {
    if (widget.currentLocation == null) {
      setState(() => _loadingPins = false);
      return;
    }
    final pins = await widget.hazardDb.getHazardsNear(
      widget.currentLocation!,
      radiusMetres: 200,
    );
    if (mounted) {
      setState(() {
        _nearbyPins = pins;
        _loadingPins = false;
      });
    }
  }

  Future<void> _submit() async {
    if (_selectedType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a hazard type'),
          backgroundColor: Color(0xFF8B0000),
        ),
      );
      return;
    }

    final location = _currentLocation ?? widget.currentLocation;
    if (location == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location not available. Please try again.'),
          backgroundColor: Color(0xFF8B0000),
        ),
      );
      return;
    }

    setState(() => _submitting = true);

    await widget.hazardDb.addPin(
      location: location,
      type: _selectedType!,
      severity: _severity,
      reportedByUser: true,
    );

    if (mounted) {
      setState(() {
        _submitting = false;
        _submitted = true;
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: SafeArea(
        child: _submitted
            ? _buildSuccessScreen()
            : _buildReportForm(),
      ),
    );
  }

  Widget _buildSuccessScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('✅', style: TextStyle(fontSize: 72)),
          const SizedBox(height: 24),
          const Text(
            'Hazard Reported!',
            style: TextStyle(
              color: Color(0xFF4ECBA9),
              fontSize: 28,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Thank you for helping others.\nYour pin is now visible to all users nearby.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF888580),
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportForm() {
    final location = _currentLocation ?? widget.currentLocation;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios,
                    color: Color(0xFF888580), size: 20),
              ),
              const Expanded(
                child: Text(
                  'Report a Hazard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Location indicator
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1F2E),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF2A2F3E)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on,
                          color: Color(0xFF4ECBA9), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          location != null
                              ? 'Live location: ${location.latitude.toStringAsFixed(5)}, '
                                '${location.longitude.toStringAsFixed(5)}'
                              : 'Getting location...',
                          style: const TextStyle(
                            color: Color(0xFF888580),
                            fontSize: 12,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                      Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: location != null
                              ? const Color(0xFF4ECBA9)
                              : const Color(0xFF8B0000),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'What type of hazard?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.2,
                  children: _hazardTypes.map((h) {
                    final isSelected = _selectedType == h['type'];
                    final color = h['color'] as Color;
                    return GestureDetector(
                      onTap: () => setState(
                          () => _selectedType = h['type'] as String),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color.withValues(alpha: 0.25)
                              : color.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? color
                                : color.withValues(alpha: 0.25),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(h['icon'] as String,
                                style: const TextStyle(fontSize: 32)),
                            const SizedBox(height: 8),
                            Text(
                              h['label'] as String,
                              style: TextStyle(
                                color: isSelected
                                    ? color
                                    : Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              h['desc'] as String,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF888580),
                                fontSize: 11,
                              ),
                            ),
                            if (isSelected) ...[
                              const SizedBox(height: 6),
                              Icon(Icons.check_circle,
                                  color: color, size: 16),
                            ],
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 24),

                const Text(
                  'How severe is it?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Low',
                      style: TextStyle(
                          color: Color(0xFF4ECBA9), fontSize: 12)),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: const Color(0xFF1D5FA8),
                          thumbColor: const Color(0xFF6AADEA),
                          overlayColor: const Color(0xFF6AADEA)
                              .withValues(alpha: 0.2),
                          inactiveTrackColor: const Color(0xFF2A2F3E),
                        ),
                        child: Slider(
                          value: _severity.toDouble(),
                          min: 1,
                          max: 3,
                          divisions: 2,
                          onChanged: (v) =>
                              setState(() => _severity = v.toInt()),
                        ),
                      ),
                    ),
                    const Text('High',
                      style: TextStyle(
                          color: Color(0xFFB84030), fontSize: 12)),
                  ],
                ),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: _severityColor().withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _severityLabel(),
                      style: TextStyle(
                        color: _severityColor(),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D5FA8),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          const Color(0xFF2A2F3E),
                      padding:
                          const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 20, height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            '📍  Report Hazard',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 24),

                if (!_loadingPins) ...[
                  Row(
                    children: [
                      const Text(
                        'Active pins nearby (200m)',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1D5FA8)
                              .withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${_nearbyPins.length}',
                          style: const TextStyle(
                            color: Color(0xFF6AADEA),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_nearbyPins.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1F2E),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle,
                              color: Color(0xFF4ECBA9), size: 18),
                          SizedBox(width: 8),
                          Text(
                            'No active hazards in 200m radius',
                            style: TextStyle(
                              color: Color(0xFF888580),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._nearbyPins.map((pin) => _buildPinCard(pin)),
                ],

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPinCard(HazardPin pin) {
    final typeData = _hazardTypes.firstWhere(
      (h) => h['type'] == pin.type,
      orElse: () => {
        'icon': '📍',
        'label': 'Hazard',
        'color': const Color(0xFF888580),
      },
    );
    final color = typeData['color'] as Color;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Text(typeData['icon'] as String,
              style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(typeData['label'] as String,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  )),
                Text(
                  '${pin.distanceMetres.toInt()}m away • Severity ${pin.severity}',
                  style: const TextStyle(
                    color: Color(0xFF888580),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 8, height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Color _severityColor() {
    switch (_severity) {
      case 1:  return const Color(0xFF4ECBA9);
      case 2:  return const Color(0xFFC47A15);
      case 3:  return const Color(0xFFB84030);
      default: return const Color(0xFF888580);
    }
  }

  String _severityLabel() {
    switch (_severity) {
      case 1:  return '🟢 Low — Minor inconvenience';
      case 2:  return '🟡 Medium — Needs attention';
      case 3:  return '🔴 High — Dangerous';
      default: return '';
    }
  }
}
