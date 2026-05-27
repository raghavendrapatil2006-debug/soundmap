// lib/ui/screens/blind_home_screen.dart
import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../layers/layer4_audio/audio_web_bridge.dart';
import '../../layers/layer4_audio/spatial_audio_engine.dart';
import '../../layers/layer5_output/tts_service.dart';
import '../../layers/layer5_output/voice_command_service.dart';
import '../../layers/layer5_output/audio_output_manager.dart';
import '../../layers/layer5_output/language_service.dart';
import '../../layers/layer1_sensors/gps_service.dart';
import '../../layers/layer1_sensors/compass_service.dart';
import '../../layers/layer2_navigation/hazard_checker.dart';
import '../../layers/layer3_data/hazard_database.dart';
import '../../layers/layer_camera/camera_hazard_service.dart';
import '../../services/orchestrator.dart';
import 'report_screen.dart';

class BlindHomeScreen extends StatefulWidget {
  const BlindHomeScreen({super.key});

  @override
  State<BlindHomeScreen> createState() => _BlindHomeScreenState();
}

class _BlindHomeScreenState extends State<BlindHomeScreen>
    with TickerProviderStateMixin {
  late final AudioWebBridge _audioBridge;
  late final SpatialAudioEngine _audioEngine;
  late final TtsService _tts;
  late final VoiceCommandService _voice;
  late final LanguageService _languageService;
  late final CameraHazardService _camera;
  late final AnimationController _pulseController;
  late final AnimationController _waveController;

  SoundMapOrchestrator? _orchestrator;

  bool _ready = false;
  bool _navRunning = false;
  bool _cameraOn = false;
  String _statusText = 'Initialising...';
  String _lastAnnouncement = '';
  int _hazardCount = 0;
  bool _isDanger = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _init();
  }

  Future<void> _init() async {
    _audioBridge = AudioWebBridge();
    await _audioBridge.init();
    await AudioOutputManager.configure();

    _audioEngine = SpatialAudioEngine(bridge: _audioBridge);
    await _audioEngine.init();

    _languageService = LanguageService();
    await _languageService.init();

    _tts = TtsService(
      audioBridge: _audioBridge,
      languageService: _languageService,
    );
    await _tts.init();

    _voice = VoiceCommandService();
    await _voice.init();

    _camera = CameraHazardService();
    await _camera.init();

    final hazardDb = HazardDatabase();
    _orchestrator = SoundMapOrchestrator(
      gps: GpsService(),
      compass: CompassService(),
      hazardChecker: HazardChecker(database: hazardDb),
      hazardDb: hazardDb,
      audio: _audioEngine,
      tts: _tts,
      // languageService removed — not a parameter of SoundMapOrchestrator
    );

    _orchestrator!.addListener(() {
      if (mounted) {
        setState(() {
          _hazardCount = _orchestrator!.nearbyHazardCount;
          _isDanger = _orchestrator!.isDangerZone;
        });
      }
    });

    _voice.startListening(_handleVoiceCommand);

    setState(() {
      _ready = true;
      _statusText = 'Ready';
    });

    await Future.delayed(const Duration(milliseconds: 500));
    await _tts.speak(
      'SoundMap ready. Tap once to start navigation. '
      'Double tap to stop. Triple tap to report hazard. '
      'Tap camera button to enable AI vision.',
    );
  }

  Future<void> _startNavigation() async {
    if (!_ready || _navRunning) return;
    await _orchestrator!.start();
    setState(() {
      _navRunning = true;
      _statusText = 'Navigating';
    });
    HapticFeedback.heavyImpact();
  }

  Future<void> _stopNavigation() async {
    if (!_navRunning) return;
    await _orchestrator!.stop();
    setState(() {
      _navRunning = false;
      _statusText = 'Stopped';
    });
    HapticFeedback.mediumImpact();
  }

  Future<void> _reportHazard() async {
    HapticFeedback.vibrate();
    await _orchestrator?.reportHazardAtCurrentLocation();
    setState(() => _lastAnnouncement = 'Hazard reported!');
  }

  Future<void> _toggleCamera() async {
    if (_cameraOn) {
      _camera.stopAnalysing();
      setState(() {
        _cameraOn = false;
        _statusText = _navRunning ? 'Navigating' : 'Ready';
      });
      await _tts.speak('Camera vision off.');
    } else {
      if (!_camera.isInitialised) {
        await _tts.speak('Camera not available.');
        return;
      }
      _camera.startAnalysing((hazard) async {
        setState(() => _lastAnnouncement = hazard);
        if (!hazard.toLowerCase().contains('clear')) {
          await _tts.speak(hazard, priority: TtsPriority.urgent);
          HapticFeedback.lightImpact();
        }
      });
      setState(() {
        _cameraOn = true;
        _statusText = 'Camera AI active';
      });
      await _tts.speak('Camera vision on. Analysing path every 4 seconds.');
    }
  }

  Future<void> _handleVoiceCommand(VoiceCommand cmd) async {
    switch (cmd) {
      case VoiceCommand.startNavigation:
        await _startNavigation();
      case VoiceCommand.stopNavigation:
        await _stopNavigation();
      case VoiceCommand.reportHazard:
        await _reportHazard();
      case VoiceCommand.whereAmI:
        final pos = _orchestrator?.lastPosition;
        if (pos != null) {
          await _tts.speak(
            'You are at ${pos.latitude.toStringAsFixed(4)}, '
            '${pos.longitude.toStringAsFixed(4)}',
          );
        }
      case VoiceCommand.repeatDirection:
        await _tts.speak(_lastAnnouncement, priority: TtsPriority.urgent);
      case VoiceCommand.unknown:
        break;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    _orchestrator?.stop();
    _voice.stopListening();
    _tts.dispose();
    _camera.dispose();
    AudioOutputManager.deactivate();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: GestureDetector(
        onTap: _ready
            ? () async {
                if (!_navRunning) {
                  await _startNavigation();
                }
              }
            : null,
        onDoubleTap: _ready
            ? () async {
                if (_navRunning) await _stopNavigation();
              }
            : null,
        onLongPress: _ready ? _reportHazard : null,
        child: SafeArea(
          child: Stack(
            children: [
              // Hidden WebView
              Positioned(
                left: 0,
                top: 0,
                child: SizedBox(
                  width: 1,
                  height: 1,
                  child: _audioBridge.buildHiddenWebView(),
                ),
              ),

              // Camera preview (when on)
              if (_cameraOn && _camera.isInitialised)
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.3,
                    child: CameraPreview(_camera.controller!),
                  ),
                ),

              // Animated wave background
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _waveController,
                  builder: (_, __) => CustomPaint(
                    painter: _WavePainter(
                      progress: _waveController.value,
                      isActive: _navRunning,
                      isDanger: _isDanger,
                      hazardCount: _hazardCount,
                    ),
                  ),
                ),
              ),

              // Danger border
              if (_isDanger)
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _pulseController,
                    builder: (_, __) => Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFFB84030).withValues(
                            alpha: 0.3 + _pulseController.value * 0.5,
                          ),
                          width: 3,
                        ),
                      ),
                    ),
                  ),
                ),

              // Main content
              Column(
                children: [
                  // Top bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Row(
                      children: [
                        // Language toggle
                        ListenableBuilder(
                          listenable: _languageService,
                          builder: (_, __) => GestureDetector(
                            onTap: () async {
                              await _languageService.toggle();
                              await _tts.init();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A1F2E),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFF2A2F3E),
                                ),
                              ),
                              child: Text(
                                '${_languageService.flag} ${_languageService.label}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const Spacer(),

                        // Hazard badge
                        if (_navRunning && _hazardCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFB84030),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '⚠️ $_hazardCount hazard${_hazardCount > 1 ? "s" : ""}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Centre — main status
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Main animated circle
                        AnimatedBuilder(
                          animation: _pulseController,
                          builder: (_, __) => Container(
                            width: 180,
                            height: 180,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _navRunning
                                  ? (_isDanger
                                        ? const Color(0xFFB84030)
                                        : const Color(0xFF1D5FA8))
                                  : const Color(0xFF1A1F2E),
                              boxShadow: _navRunning
                                  ? [
                                      BoxShadow(
                                        color:
                                            (_isDanger
                                                    ? const Color(0xFFB84030)
                                                    : const Color(0xFF1D5FA8))
                                                .withValues(
                                                  alpha:
                                                      0.2 +
                                                      _pulseController.value *
                                                          0.3,
                                                ),
                                        blurRadius:
                                            40 + _pulseController.value * 20,
                                        spreadRadius: 10,
                                      ),
                                    ]
                                  : null,
                              border: Border.all(
                                color: _navRunning
                                    ? (_isDanger
                                          ? const Color(0xFFB84030)
                                          : const Color(0xFF6AADEA))
                                    : const Color(0xFF2A2F3E),
                                width: 2,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _cameraOn
                                      ? Icons.camera_alt
                                      : _navRunning
                                      ? Icons.spatial_audio
                                      : Icons.spatial_audio_off,
                                  size: 56,
                                  color: _navRunning
                                      ? Colors.white
                                      : const Color(0xFF444441),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _statusText,
                                  style: TextStyle(
                                    color: _navRunning
                                        ? Colors.white
                                        : const Color(0xFF888580),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // App name
                        const Text(
                          'SoundMap',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w300,
                            color: Colors.white,
                            letterSpacing: 3,
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Last announcement
                        if (_lastAnnouncement.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 32),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A1F2E),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF2A2F3E),
                              ),
                            ),
                            child: Text(
                              _lastAnnouncement,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF6AADEA),
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),

                        const SizedBox(height: 32),

                        // Gesture hints
                        if (!_navRunning) ...[
                          _GestureHint(
                            icon: Icons.touch_app,
                            text: 'Tap to start navigation',
                          ),
                        ] else ...[
                          _GestureHint(
                            icon: Icons.touch_app,
                            text: 'Double tap to stop',
                          ),
                          const SizedBox(height: 8),
                          _GestureHint(
                            icon: Icons.pan_tool,
                            text: 'Long press to report hazard',
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Bottom action bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Row(
                      children: [
                        // Camera toggle
                        Expanded(
                          child: _ActionButton(
                            icon: _cameraOn
                                ? Icons.camera_alt
                                : Icons.camera_alt_outlined,
                            label: _cameraOn ? 'Camera ON' : 'Camera AI',
                            color: _cameraOn
                                ? const Color(0xFF4ECBA9)
                                : const Color(0xFF2A2F3E),
                            textColor: _cameraOn
                                ? Colors.white
                                : const Color(0xFF888580),
                            onTap: _toggleCamera,
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Report hazard
                        Expanded(
                          child: _ActionButton(
                            icon: Icons.report_problem,
                            label: 'Report',
                            color: const Color(0xFF2A2F3E),
                            textColor: const Color(0xFF888580),
                            onTap: _ready ? _reportHazard : null,
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Helper mode
                        Expanded(
                          child: _ActionButton(
                            icon: Icons.map_outlined,
                            label: 'Helper',
                            color: const Color(0xFF2A2F3E),
                            textColor: const Color(0xFF888580),
                            onTap: _ready && _orchestrator != null
                                ? () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ReportScreen(
                                        hazardDb: _orchestrator!.hazardDatabase,
                                        currentLocation:
                                            _orchestrator!.lastPosition,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GestureHint extends StatelessWidget {
  final IconData icon;
  final String text;
  const _GestureHint({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: const Color(0xFF444441), size: 16),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(color: Color(0xFF444441), fontSize: 13),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color textColor;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.textColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2A2F3E)),
        ),
        child: Column(
          children: [
            Icon(icon, color: textColor, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double progress;
  final bool isActive;
  final bool isDanger;
  final int hazardCount;

  _WavePainter({
    required this.progress,
    required this.isActive,
    required this.isDanger,
    required this.hazardCount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!isActive) return;
    final center = Offset(size.width / 2, size.height / 2);
    final color = isDanger ? const Color(0xFFB84030) : const Color(0xFF1D5FA8);

    for (int i = 0; i < 4; i++) {
      final p = ((progress + i * 0.25) % 1.0);
      final radius = p * size.width * 0.7;
      final opacity = (1 - p) * 0.15;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = color.withValues(alpha: opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => true;
}
