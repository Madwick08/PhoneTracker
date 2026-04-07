import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _progressController;
  late AnimationController _dotController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);

    // Pulse ring animation for logo
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: false);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Smooth progress bar animation
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    _progressAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeInOutCubic),
    );

    // Dot bounce animation
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);

    // Start progress after a short delay
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _progressController.forward();
    });

    _navigateAfterDelay();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _progressController.dispose();
    _dotController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _navigateAfterDelay() async {
    await Future.delayed(AppConstants.splashDuration);
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();
    if (authProvider.isLoggedIn) {
      Navigator.pushReplacementNamed(context, AppConstants.routeDashboard);
    } else {
      Navigator.pushReplacementNamed(context, AppConstants.routeLogin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
        child: Stack(
          children: [
            // ── Background mesh / orbs ──────────────────────────────────
            // Top-right large orb
            Positioned(
              top: -size.width * 0.35,
              right: -size.width * 0.25,
              child: Container(
                width: size.width * 0.78,
                height: size.width * 0.78,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withAlpha(18),
                      Colors.white.withAlpha(0),
                    ],
                  ),
                ),
              ),
            ),
            // Bottom-left orb
            Positioned(
              bottom: -size.width * 0.30,
              left: -size.width * 0.20,
              child: Container(
                width: size.width * 0.72,
                height: size.width * 0.72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.deepPurple.withAlpha(80),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Subtle mid horizontal shimmer band
            Positioned(
              top: size.height * 0.38,
              left: 0,
              right: 0,
              child: Container(
                height: size.height * 0.28,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withAlpha(0),
                      Colors.white.withAlpha(8),
                      Colors.white.withAlpha(0),
                    ],
                  ),
                ),
              ),
            ),

            // ── Main content ────────────────────────────────────────────
            SafeArea(
              child: Column(
                children: [
                  // Top spacer — pushes logo to upper-center golden area
                  SizedBox(height: size.height * 0.14),

                  // Logo with animated pulse ring
                  _buildLogoSection(),

                  SizedBox(height: size.height * 0.055),

                  // Brand text block
                  _buildBrandText(),

                  const Spacer(),

                  // Bottom loading section
                  _buildLoadingSection(),

                  SizedBox(height: size.height * 0.07),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoSection() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer animated pulse ring
        AnimatedBuilder(
          animation: _pulseController,
          builder: (_, __) {
            final t = _pulseController.value;
            final scale = 1.0 + (t * 0.22);
            final opacity = (1.0 - t) * 0.18;
            return Transform.scale(
              scale: scale,
              child: Container(
                width: 148,
                height: 148,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(opacity),
                    width: 2,
                  ),
                ),
              ),
            );
          },
        ),

        // Second inner ring (offset phase)
        AnimatedBuilder(
          animation: _pulseController,
          builder: (_, __) {
            final t = (_pulseController.value + 0.4) % 1.0;
            final scale = 1.0 + (t * 0.22);
            final opacity = (1.0 - t) * 0.12;
            return Transform.scale(
              scale: scale,
              child: Container(
                width: 148,
                height: 148,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(opacity),
                    width: 1.5,
                  ),
                ),
              ),
            );
          },
        ),

        // Frosted glass circle backing
        Container(
          width: 132,
          height: 132,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withAlpha(22),
            border: Border.all(
              color: Colors.white.withAlpha(40),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(30),
                blurRadius: 32,
                spreadRadius: 2,
                offset: const Offset(0, 8),
              ),
            ],
          ),
        ),

        // Logo image
        SizedBox(
          width: 92,
          height: 92,
          child: Image.asset(
            'assets/images/logo.png',
            fit: BoxFit.contain,
          ),
        )
            .animate()
            .scale(
              begin: const Offset(0.4, 0.4),
              end: const Offset(1.0, 1.0),
              duration: 900.ms,
              curve: Curves.elasticOut,
            )
            .fadeIn(duration: 500.ms),
      ],
    )
        .animate()
        .fadeIn(duration: 400.ms);
  }

  Widget _buildBrandText() {
    return Column(
      children: [
        // App name with subtle letter-spacing
        const Text(
          'PhoneTracker',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: -1.0,
            height: 1.05,
          ),
        )
            .animate()
            .fadeIn(delay: 450.ms, duration: 600.ms)
            .slideY(begin: 0.25, end: 0, curve: Curves.easeOutCubic),

        const SizedBox(height: 10),

        // Thin divider accent
        Container(
          width: 36,
          height: 2,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(120),
            borderRadius: BorderRadius.circular(2),
          ),
        )
            .animate()
            .fadeIn(delay: 600.ms, duration: 500.ms)
            .scaleX(begin: 0, end: 1, curve: Curves.easeOut),

        const SizedBox(height: 12),

        // Tagline
        Text(
          'Always know where your phone is',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: Colors.white.withAlpha(175),
            fontWeight: FontWeight.w400,
            letterSpacing: 0.4,
          ),
        )
            .animate()
            .fadeIn(delay: 650.ms, duration: 600.ms)
            .slideY(begin: 0.2, end: 0, curve: Curves.easeOut),
      ],
    );
  }

  Widget _buildLoadingSection() {
    return Column(
      children: [
        // Version / status label
        Text(
          'INITIALIZING SECURE CONNECTION',
          style: TextStyle(
            fontSize: 9.5,
            color: Colors.white.withAlpha(110),
            fontWeight: FontWeight.w600,
            letterSpacing: 1.8,
          ),
        )
            .animate()
            .fadeIn(delay: 900.ms, duration: 500.ms),

        const SizedBox(height: 14),

        // Animated progress bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: AnimatedBuilder(
            animation: _progressAnimation,
            builder: (_, __) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Track
                  Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(28),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: FractionallySizedBox(
                      widthFactor: 1.0,
                      alignment: Alignment.centerLeft,
                      child: Stack(
                        children: [
                          // Fill
                          FractionallySizedBox(
                            widthFactor: _progressAnimation.value,
                            alignment: Alignment.centerLeft,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(100),
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.white.withAlpha(160),
                                    Colors.white.withAlpha(230),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.white.withAlpha(80),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Shimmer glint on fill
                          if (_progressAnimation.value > 0.05)
                            Positioned(
                              right: 0,
                              top: 0,
                              bottom: 0,
                              child: Container(
                                width: 12,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(100),
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      Colors.white.withAlpha(200),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Percentage label
                  Text(
                    '${(_progressAnimation.value * 100).toInt()}%',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white.withAlpha(130),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              );
            },
          ),
        )
            .animate()
            .fadeIn(delay: 1000.ms, duration: 500.ms),

        const SizedBox(height: 18),

        // Animated dot-pulse status indicator
        _buildDotPulse()
            .animate()
            .fadeIn(delay: 1100.ms, duration: 500.ms),
      ],
    );
  }

  Widget _buildDotPulse() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _dotController,
          builder: (_, __) {
            // Stagger each dot
            final phase = (i / 3.0);
            final t = (_dotController.value + phase) % 1.0;
            final scale = 0.6 + (t * 0.7);
            final opacity = 0.35 + (t * 0.65);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(opacity),
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}