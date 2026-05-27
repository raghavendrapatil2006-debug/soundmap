import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'layers/layer4_audio/audio_web_bridge.dart';
import 'layers/layer4_audio/spatial_audio_engine.dart';

import 'layers/layer5_output/tts_service.dart';
import 'layers/layer5_output/voice_command_service.dart';
import 'layers/layer5_output/audio_output_manager.dart';
import 'layers/layer5_output/language_service.dart';

import 'layers/layer1_sensors/gps_service.dart';
import 'layers/layer1_sensors/compass_service.dart';

import 'layers/layer2_navigation/hazard_checker.dart';

import 'layers/layer3_data/firebase_service.dart';
import 'layers/layer3_data/hazard_database.dart';

import 'services/orchestrator.dart';

import 'ui/screens/onboarding_screen.dart';
import 'ui/screens/navigation_screen.dart';
import 'ui/screens/report_screen.dart';
import 'ui/screens/session_stats_screen.dart';
import 'ui/screens/blind_home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await FirebaseService.init();

  runApp(const SoundMapApp());
}

class SoundMapApp extends StatelessWidget {
  const SoundMapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SoundMap',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1D5FA8)),
        useMaterial3: true,
      ),
      initialRoute: '/splash',
      routes: {
        '/splash': (_) => const SplashScreen(),
        '/onboarding': (_) => const OnboardingScreen(),
        '/home': (_) => const BlindHomeScreen(), // ← changed
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AudioWebBridge _audioBridge;
  late final SpatialAudioEngine _audioEngine;
  late final TtsService _tts;
  late final VoiceCommandService _voice;

  late final AnimationController _particleController;
  late final AnimationController _dangerController;

  final LanguageService _languageService = LanguageService();

  SoundMapOrchestrator? _orchestrator;

  bool _navRunning = false;
  bool _ready = false;

  String _status = 'Initialising...';

  @override
  void initState() {
    super.initState();

    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _dangerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _init();
  }

  Future<void> _init() async {
    try {
      // =====================================================
      // AUDIO WEB BRIDGE
      // =====================================================

      _audioBridge = AudioWebBridge();

      await _audioBridge.init();

      debugPrint('✅ Step 1: AudioWebBridge done');

      // =====================================================
      // AUDIO OUTPUT
      // =====================================================

      await AudioOutputManager.configure();

      debugPrint('✅ Step 2: AudioOutputManager done');

      // =====================================================
      // SPATIAL AUDIO ENGINE
      // =====================================================

      _audioEngine = SpatialAudioEngine(bridge: _audioBridge);

      await _audioEngine.init();

      debugPrint('✅ Step 3: SpatialAudioEngine done');

      // =====================================================
      // LANGUAGE SERVICE
      // =====================================================

      await _languageService.init();

      debugPrint('✅ Step 4: LanguageService done');

      // =====================================================
      // TTS
      // =====================================================

      _tts = TtsService(
        audioBridge: _audioBridge,
        languageService: _languageService,
      );

      await _tts.init();

      debugPrint('✅ Step 5: TTS done');

      // =====================================================
      // VOICE COMMANDS
      // =====================================================

      _voice = VoiceCommandService();

      await _voice.init();

      debugPrint('✅ Step 6: Voice commands done');

      // =====================================================
      // HAZARD DATABASE
      // =====================================================

      final hazardDb = HazardDatabase();

      // =====================================================
      // ORCHESTRATOR
      // =====================================================

      _orchestrator = SoundMapOrchestrator(
        gps: GpsService(),
        compass: CompassService(),
        hazardChecker: HazardChecker(database: hazardDb),
        hazardDb: hazardDb,
        audio: _audioEngine,
        tts: _tts,
      );
      debugPrint('✅ Step 7: Orchestrator done');

      // =====================================================
      // LISTENERS
      // =====================================================

      _orchestrator!.addListener(() {
        if (!mounted) return;

        setState(() {});

        if (_orchestrator!.isDangerZone) {
          _dangerController.repeat(reverse: true);
        } else {
          _dangerController.stop();
          _dangerController.reset();
        }
      });

      _voice.startListening((cmd) => _handleVoiceCommand(cmd));

      setState(() {
        _ready = true;
        _status = 'Ready — tap Start Navigation';
      });

      debugPrint('✅ SoundMap init complete');
    } catch (e) {
      debugPrint('❌ Init failed: $e');

      setState(() {
        _status = 'Init failed: $e';
      });
    }
  }

  Future<void> _toggleNavigation() async {
    if (!_ready || _orchestrator == null) return;

    // =====================================================
    // STOP NAVIGATION
    // =====================================================

    if (_navRunning) {
      final duration = _orchestrator!.sessionDuration;

      final detected = _orchestrator!.hazardsDetectedTotal;

      final reported = _orchestrator!.hazardsReportedTotal;

      final distance = _orchestrator!.distanceWalked;

      await _orchestrator!.stop();

      setState(() {
        _navRunning = false;
        _status = 'Navigation stopped';
      });

      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SessionStatsScreen(
              duration: duration,
              hazardsDetected: detected,
              hazardsReported: reported,
              distanceWalked: distance,
            ),
          ),
        );
      }
    }
    // =====================================================
    // START NAVIGATION
    // =====================================================
    else {
      await _orchestrator!.start();

      setState(() {
        _navRunning = true;
        _status = 'Navigating — listening for hazards...';
      });
    }
  }

  Future<void> _handleVoiceCommand(VoiceCommand cmd) async {
    switch (cmd) {
      case VoiceCommand.startNavigation:
        if (!_navRunning) {
          await _toggleNavigation();
        }
        break;

      case VoiceCommand.stopNavigation:
        if (_navRunning) {
          await _toggleNavigation();
        }
        break;

      case VoiceCommand.reportHazard:
        await _orchestrator?.reportHazardAtCurrentLocation();
        break;

      case VoiceCommand.repeatDirection:
        await _tts.speak(_status, priority: TtsPriority.urgent);
        break;

      case VoiceCommand.whereAmI:
        final pos = _orchestrator?.lastPosition;

        if (pos != null) {
          await _tts.speak(
            'You are at '
            '${pos.latitude.toStringAsFixed(4)} '
            '${pos.longitude.toStringAsFixed(4)}',
          );
        }
        break;

      case VoiceCommand.unknown:
        break;
    }
  }

  Future<void> _toggleLanguage() async {
    await _languageService.toggle();

    await _tts.init();

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _particleController.dispose();
    _dangerController.dispose();

    _orchestrator?.stop();

    _voice.stopListening();

    _tts.dispose();

    AudioOutputManager.deactivate();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hazardCount = _orchestrator?.nearbyHazardCount ?? 0;

    final isDanger = _orchestrator?.isDangerZone ?? false;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),

      body: SafeArea(
        child: Stack(
          children: [
            // =====================================================
            // HIDDEN WEBVIEW
            // =====================================================
            Positioned(
              left: 0,
              top: 0,
              child: SizedBox(
                width: 1,
                height: 1,
                child: _audioBridge.buildHiddenWebView(),
              ),
            ),

            // =====================================================
            // PARTICLES
            // =====================================================
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _particleController,
                builder: (_, __) {
                  return CustomPaint(
                    painter: _ParticlePainter(
                      progress: _particleController.value,
                      isActive: _navRunning,
                    ),
                  );
                },
              ),
            ),

            // =====================================================
            // DANGER BORDER
            // =====================================================
            if (isDanger)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _dangerController,
                  builder: (_, __) {
                    return Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFFB84030).withValues(
                            alpha: 0.3 + (_dangerController.value * 0.5),
                          ),
                          width: 2,
                        ),
                      ),
                    );
                  },
                ),
              ),

            // =====================================================
            // LANGUAGE SWITCH
            // =====================================================
            Positioned(
              top: 8,
              right: 16,
              child: ListenableBuilder(
                listenable: _languageService,
                builder: (_, __) {
                  return GestureDetector(
                    onTap: _toggleLanguage,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1F2E),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF2A2F3E)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _languageService.flag,
                            style: const TextStyle(fontSize: 14),
                          ),

                          const SizedBox(width: 6),

                          Text(
                            _languageService.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // =====================================================
            // MAIN CONTENT
            // =====================================================
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // =====================================================
                    // DANGER BANNER
                    // =====================================================
                    if (isDanger) ...[
                      AnimatedBuilder(
                        animation: _dangerController,
                        builder: (_, __) {
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFB84030).withValues(
                                alpha: 0.1 + (_dangerController.value * 0.15),
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(
                                  0xFFB84030,
                                ).withValues(alpha: 0.6),
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('🚨', style: TextStyle(fontSize: 16)),
                                SizedBox(width: 8),
                                Text(
                                  'DANGER ZONE — High hazard density',
                                  style: TextStyle(
                                    color: Color(0xFFB84030),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 16),
                    ],

                    // =====================================================
                    // ICON
                    // =====================================================
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          child: Icon(
                            Icons.spatial_audio,
                            size: _navRunning ? 80 : 64,
                            color: isDanger
                                ? const Color(0xFFB84030)
                                : _navRunning
                                ? const Color(0xFF4ECBA9)
                                : const Color(0xFF6AADEA),
                          ),
                        ),

                        if (_navRunning && hazardCount > 0)
                          Positioned(
                            top: -8,
                            right: -8,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: isDanger
                                    ? const Color(0xFFB84030)
                                    : const Color(0xFFC47A15),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        (isDanger
                                                ? const Color(0xFFB84030)
                                                : const Color(0xFFC47A15))
                                            .withValues(alpha: 0.5),
                                    blurRadius: 8,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Text(
                                '$hazardCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'SoundMap',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w300,
                        color: Colors.white,
                        letterSpacing: 2,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      _status,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: _navRunning
                            ? const Color(0xFF4ECBA9)
                            : const Color(0xFF888580),
                      ),
                    ),

                    // =====================================================
                    // LIVE HAZARD TEXT
                    // =====================================================
                    if (_navRunning) ...[
                      const SizedBox(height: 8),

                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          key: ValueKey(hazardCount),
                          hazardCount == 0
                              ? '✅ No hazards detected nearby'
                              : '⚠️ $hazardCount hazard${hazardCount > 1 ? "s" : ""} detected nearby',
                          style: TextStyle(
                            fontSize: 13,
                            color: hazardCount > 0
                                ? const Color(0xFFB84030)
                                : const Color(0xFF4ECBA9),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),

                    // =====================================================
                    // START BUTTON
                    // =====================================================
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _ready ? _toggleNavigation : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: !_ready
                              ? const Color(0xFF2A2F3E)
                              : _navRunning
                              ? const Color(0xFF8B0000)
                              : const Color(0xFF1D5FA8),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          !_ready
                              ? '⏳ Initialising...'
                              : _navRunning
                              ? '⏹ Stop Navigation'
                              : '▶ Start Navigation',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // =====================================================
                    // RADAR BUTTON
                    // =====================================================
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _ready && _orchestrator != null
                            ? () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => NavigationScreen(
                                      orchestrator: _orchestrator!,
                                    ),
                                  ),
                                );
                              }
                            : null,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF6AADEA),
                          side: const BorderSide(color: Color(0xFF2A2F3E)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          '🎯 Open Radar View',
                          style: TextStyle(fontSize: 15),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // =====================================================
                    // REPORT BUTTON
                    // =====================================================
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _ready && _orchestrator != null
                            ? () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ReportScreen(
                                      hazardDb: _orchestrator!.hazardDatabase,
                                      currentLocation:
                                          _orchestrator!.lastPosition,
                                    ),
                                  ),
                                );
                              }
                            : null,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF4ECBA9),
                          side: const BorderSide(color: Color(0xFF2A2F3E)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          '📍 Report a Hazard',
                          style: TextStyle(fontSize: 15),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Or say:\n'
                      '"start navigation" • "stop navigation"\n'
                      '"report hazard" • "where am I"',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF888580),
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // =====================================================
                    // STATUS DOTS
                    // =====================================================
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _StatusDot(label: 'GPS', active: _navRunning),

                        const SizedBox(width: 24),

                        const _StatusDot(label: 'Firebase', active: true),

                        const SizedBox(width: 24),

                        const _StatusDot(label: 'Audio', active: true),

                        const SizedBox(width: 24),

                        const _StatusDot(label: 'TTS', active: true),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// PARTICLE PAINTER
// =====================================================

class _ParticlePainter extends CustomPainter {
  final double progress;
  final bool isActive;

  static final List<_Particle> _particles = List.generate(
    30,
    (i) => _Particle(
      x: (i * 37.0 % 100) / 100,
      y: (i * 53.0 % 100) / 100,
      speed: 0.02 + (i % 5) * 0.01,
      size: 1.0 + (i % 3) * 0.8,
    ),
  );

  _ParticlePainter({required this.progress, required this.isActive});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in _particles) {
      final y = (p.y + progress * p.speed) % 1.0;

      final x = p.x + sin((progress * 2 * pi) + (p.y * 10)) * 0.02;

      final opacity = isActive ? 0.15 : 0.07;

      canvas.drawCircle(
        Offset(x * size.width, y * size.height),
        p.size,
        Paint()..color = const Color(0xFF6AADEA).withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isActive != isActive;
  }
}

class _Particle {
  final double x;
  final double y;
  final double speed;
  final double size;

  const _Particle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
  });
}

// =====================================================
// STATUS DOT
// =====================================================

class _StatusDot extends StatelessWidget {
  final String label;
  final bool active;

  const _StatusDot({required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? const Color(0xFF4ECBA9) : const Color(0xFF444441),
          ),
        ),

        const SizedBox(height: 4),

        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF888580)),
        ),
      ],
    );
  }
}
