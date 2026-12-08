import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';

import '../services/session_controller.dart';
import '../theme/finlab_theme.dart';

/// Animated loading splash screen for FinLab that restores session and routes accordingly.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _particleController;
  late final List<_Particle> _particles;
  Timer? _navigationTimer;
  bool _restoringStarted = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _particleController = AnimationController(
      vsync: this,
      duration: 3.seconds,
    );
    _particles = List.generate(
      20,
      (i) => _Particle(
        x: (i % 5) * 0.25,
        y: (i ~/ 5) * 0.33,
        size: 2.0 + (i % 3) * 2,
        delay: (i * 100).ms,
        opacity: 0.2 + (i % 4) * 0.2,
      ),
    );
    _particleController.repeat(reverse: true);
    _navigationTimer = Timer(2.8.seconds, _navigateNext);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_restoringStarted) {
      _restoringStarted = true;
      final session = FinLabScope.of(context);
      if (!session.initialized) {
        unawaited(session.restoreSession());
      }
    }
  }

  void _navigateNext() {
    if (!mounted || _navigated) return;
    _navigated = true;
    final session = FinLabScope.of(context);
    final route = session.isAuthenticated ? '/dashboard' : '/login';
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: FinLabColors.splashGradient,
          ),
        ),
        child: Stack(
          children: [
            ..._particles.map(
              (p) => AnimatedBuilder(
                animation: _particleController,
                builder: (_, __) => Positioned(
                  left: screenSize.width * p.x,
                  top: screenSize.height * p.y +
                      _particleController.value * 40,
                  child: Container(
                    width: p.size,
                    height: p.size,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(
                        alpha: p.opacity * (1 - _particleController.value * 0.5),
                      ),
                      shape: BoxShape.circle,
                    ),
                  ).animate(delay: p.delay).fadeIn().scale(),
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Icon(
                      Iconsax.wallet_3,
                      size: 48,
                      color: Colors.white,
                    ),
                  )
                      .animate()
                      .scale(duration: 800.ms, curve: Curves.easeOutBack)
                      .then()
                      .shimmer(
                        duration: 2000.ms,
                        colors: const [
                          Colors.white54,
                          Colors.white,
                          Colors.white54,
                        ],
                      ),
                  const SizedBox(height: 24),
                  Text(
                    'FinLab',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -1,
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 200.ms, duration: 700.ms)
                      .moveY(begin: 20, end: 0, curve: Curves.easeOutCubic),
                  const SizedBox(height: 8),
                  Text(
                    'Track. Plan. Prosper.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.7),
                      letterSpacing: 2,
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 500.ms, duration: 600.ms)
                      .moveY(begin: 10, end: 0),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ).animate().fadeIn(delay: 800.ms).scale(delay: 800.ms),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Particle {
  final double x;
  final double y;
  final double size;
  final Duration delay;
  final double opacity;

  const _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.delay,
    required this.opacity,
  });
}
