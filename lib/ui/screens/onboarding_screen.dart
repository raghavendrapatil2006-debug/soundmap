// lib/ui/screens/onboarding_screen.dart
import 'package:flutter/material.dart';
import '../../layers/layer4_audio/audio_web_bridge.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _waveController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);

    _fadeController.forward();

    // Auto-advance to onboarding after 2.5 seconds
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const OnboardingScreen(),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 600),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _waveController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated logo
              SizedBox(
                width: 120,
                height: 120,
                child: AnimatedBuilder(
                  animation: _waveController,
                  builder: (_, __) {
                    return CustomPaint(
                      painter: _RadarPainter(progress: _waveController.value),
                      child: const Center(
                        child: Icon(
                          Icons.spatial_audio,
                          size: 48,
                          color: Color(0xFF6AADEA),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'SoundMap',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w300,
                  color: Colors.white,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Navigate by sound',
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF6AADEA),
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Radar wave painter for splash
class _RadarPainter extends CustomPainter {
  final double progress;
  _RadarPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    for (int i = 0; i < 3; i++) {
      final delay = i / 3;
      final p = ((progress + delay) % 1.0);
      final radius = p * maxRadius;
      final opacity = (1.0 - p) * 0.6;

      final paint = Paint()
        ..color = const Color(0xFF6AADEA).withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.progress != progress;
}

// ══════════════════════════════════════════════════════════
// ONBOARDING SCREEN
// ══════════════════════════════════════════════════════════

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  late final AudioWebBridge _audioBridge;

  @override
  void initState() {
    super.initState();
    _audioBridge = AudioWebBridge();
    _audioBridge.init();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _goToMain();
    }
  }

  void _goToMain() {
    Navigator.of(context).pushReplacementNamed('/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: SafeArea(
        child: Stack(
          children: [
            // Hidden WebView for audio in slide 2
            Positioned(
              left: 0,
              top: 0,
              child: SizedBox(
                width: 1,
                height: 1,
                child: _audioBridge.buildHiddenWebView(),
              ),
            ),

            Column(
              children: [
                // Skip button
                Align(
                  alignment: Alignment.topRight,
                  child: TextButton(
                    onPressed: _goToMain,
                    child: const Text(
                      'Skip',
                      style: TextStyle(color: Color(0xFF888580), fontSize: 14),
                    ),
                  ),
                ),

                // Page content
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (i) => setState(() => _currentPage = i),
                    children: [
                      _Slide1(),
                      _Slide2(audioBridge: _audioBridge),
                      _Slide3(),
                    ],
                  ),
                ),

                // Dots + Next button
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 16, 32, 32),
                  child: Column(
                    children: [
                      // Page dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(3, (i) {
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: _currentPage == i ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _currentPage == i
                                  ? const Color(0xFF6AADEA)
                                  : const Color(0xFF2A2F3E),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 24),

                      // Next / Get Started button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _nextPage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1D5FA8),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _currentPage == 2 ? '🚀  Get Started' : 'Next  →',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
    );
  }
}

// ── Slide 1: Hear your surroundings ──────────────────────
class _Slide1 extends StatefulWidget {
  @override
  State<_Slide1> createState() => _Slide1State();
}

class _Slide1State extends State<_Slide1> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated ear with sound waves
          SizedBox(
            width: 160,
            height: 160,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, __) => CustomPaint(
                painter: _SoundWavePainter(progress: _controller.value),
                child: const Center(
                  child: Icon(
                    Icons.hearing,
                    size: 64,
                    color: Color(0xFF6AADEA),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
          const Text(
            'SoundMap guides\nyou by sound',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w300,
              color: Colors.white,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Hazards around you play as spatial tones\nin your earphones — left, right, ahead.\nNo screen needed.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: Color(0xFF888580),
              height: 1.6,
            ),
          ),
          const SizedBox(height: 32),
          // Direction indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _DirectionChip(label: '← Left', color: const Color(0xFF1D5FA8)),
              _DirectionChip(label: '↑ Ahead', color: const Color(0xFF0D7A5F)),
              _DirectionChip(label: 'Right →', color: const Color(0xFFB84030)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DirectionChip extends StatelessWidget {
  final String label;
  final Color color;
  const _DirectionChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ── Slide 2: Learn the sounds ────────────────────────────
class _Slide2 extends StatelessWidget {
  final AudioWebBridge audioBridge;
  const _Slide2({required this.audioBridge});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.music_note, size: 48, color: Color(0xFF6AADEA)),
          const SizedBox(height: 16),
          const Text(
            'Tap each to learn\nthe sounds',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w300,
              color: Colors.white,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Use earphones for the best experience',
            style: TextStyle(fontSize: 14, color: Color(0xFF888580)),
          ),
          const SizedBox(height: 32),

          // Sound buttons grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: [
              _SoundButton(
                icon: '🕳️',
                label: 'Open Drain',
                sublabel: 'Deep rumble',
                color: const Color(0xFF1D5FA8),
                onTap: () => audioBridge.playHazard(
                  hazardType: 'open_drain',
                  pan: -0.5,
                  gain: 0.8,
                ),
              ),
              _SoundButton(
                icon: '🚧',
                label: 'Construction',
                sublabel: 'Triple beep',
                color: const Color(0xFFB84030),
                onTap: () => audioBridge.playHazard(
                  hazardType: 'construction',
                  pan: 0.0,
                  gain: 0.8,
                ),
              ),
              _SoundButton(
                icon: '🛒',
                label: 'Vendor Cart',
                sublabel: 'Soft chime',
                color: const Color(0xFF0D7A5F),
                onTap: () => audioBridge.playHazard(
                  hazardType: 'vendor_cart',
                  pan: 0.5,
                  gain: 0.8,
                ),
              ),
              _SoundButton(
                icon: '⚠️',
                label: 'Broken Path',
                sublabel: 'Gravel burst',
                color: const Color(0xFFC47A15),
                onTap: () => audioBridge.playHazard(
                  hazardType: 'broken_path',
                  pan: 1.0,
                  gain: 0.8,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SoundButton extends StatefulWidget {
  final String icon;
  final String label;
  final String sublabel;
  final Color color;
  final VoidCallback onTap;

  const _SoundButton({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.color,
    required this.onTap,
  });

  @override
  State<_SoundButton> createState() => _SoundButtonState();
}

class _SoundButtonState extends State<_SoundButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() async {
    setState(() => _playing = true);
    _controller.forward().then((_) => _controller.reverse());
    widget.onTap();
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: _playing
              ? widget.color.withValues(alpha: 0.3)
              : widget.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: widget.color.withValues(alpha: _playing ? 0.8 : 0.3),
            width: _playing ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(widget.icon, style: const TextStyle(fontSize: 28)),
            const SizedBox(height: 6),
            Text(
              widget.label,
              style: TextStyle(
                color: widget.color,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.sublabel,
              style: const TextStyle(color: Color(0xFF888580), fontSize: 11),
            ),
            if (_playing) ...[
              const SizedBox(height: 4),
              Text(
                '▶ playing',
                style: TextStyle(color: widget.color, fontSize: 10),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Slide 3: Community powered ───────────────────────────
class _Slide3 extends StatefulWidget {
  @override
  State<_Slide3> createState() => _Slide3State();
}

class _Slide3State extends State<_Slide3> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Crowdsource animation
          SizedBox(
            width: 160,
            height: 160,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, __) => CustomPaint(
                painter: _CrowdsourcePainter(progress: _controller.value),
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Everyone makes\nit safer',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w300,
              color: Colors.white,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Say "report hazard" to warn others instantly.\nYour pin appears on everyone\'s map\nwithin seconds.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: Color(0xFF888580),
              height: 1.6,
            ),
          ),
          const SizedBox(height: 32),

          // Feature list
          _FeatureRow(
            icon: Icons.mic,
            text: 'Say "report hazard" — hands free',
          ),
          const SizedBox(height: 12),
          _FeatureRow(
            icon: Icons.people,
            text: 'Visible to all users within 50m',
          ),
          const SizedBox(height: 12),
          _FeatureRow(icon: Icons.timer, text: 'Auto-expires after 24 hours'),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _FeatureRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFF1D5FA8).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: const Color(0xFF6AADEA), size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Color(0xFFB0ADA7), fontSize: 14),
          ),
        ),
      ],
    );
  }
}

// ── Custom painters ──────────────────────────────────────
class _SoundWavePainter extends CustomPainter {
  final double progress;
  _SoundWavePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (int i = 0; i < 4; i++) {
      final p = ((progress + i * 0.25) % 1.0);
      final radius = 40 + p * 40;
      final opacity = (1.0 - p) * 0.5;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = const Color(0xFF6AADEA).withValues(alpha: opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_SoundWavePainter old) => old.progress != progress;
}

class _CrowdsourcePainter extends CustomPainter {
  final double progress;
  _CrowdsourcePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Centre user dot
    canvas.drawCircle(center, 12, Paint()..color = const Color(0xFF6AADEA));

    // Orbiting user dots
    final positions = [
      Offset(center.dx + 55, center.dy),
      Offset(center.dx - 55, center.dy),
      Offset(center.dx, center.dy - 55),
      Offset(center.dx + 38, center.dy + 38),
    ];

    for (int i = 0; i < positions.length; i++) {
      canvas.drawCircle(
        positions[i],
        7,
        Paint()..color = const Color(0xFF4ECBA9),
      );

      // Animated signal line
      final p = ((progress + i * 0.25) % 1.0);
      final start = positions[i];
      final end = center;
      final current = Offset(
        start.dx + (end.dx - start.dx) * p,
        start.dy + (end.dy - start.dy) * p,
      );

      canvas.drawCircle(
        current,
        3,
        Paint()..color = const Color(0xFF6AADEA).withValues(alpha: 1.0 - p),
      );
    }
  }

  @override
  bool shouldRepaint(_CrowdsourcePainter old) => old.progress != progress;
}
