import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import 'dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
  );

  late final Animation<double> _textFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.30, 0.78, curve: Curves.easeOutCubic),
  );

  late final Animation<Offset> _textSlide = Tween<Offset>(
    begin: const Offset(0, 0.25),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.30, 0.78, curve: Curves.easeOutCubic),
    ),
  );

  late final Animation<double> _dotsFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1750), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (_, _, _) => const DashboardScreen(),
          transitionsBuilder: (_, animation, _, child) => FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
            child: child,
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? AppColors.background : const Color(0xFFF4F6F8),
      body: SizedBox.expand(
        child: Stack(
          alignment: Alignment.center,
          children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final glowScale = 0.7 + 0.4 * _controller.value;
              return Transform.scale(
                scale: glowScale,
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF3E72F2).withValues(alpha: dark ? .28 : .18),
                        AppColors.mint.withValues(alpha: dark ? .10 : .08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _logoScale,
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6B97F8), Color(0xFF3E72F2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF3E72F2).withValues(alpha: .42),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              FadeTransition(
                opacity: _textFade,
                child: SlideTransition(
                  position: _textSlide,
                  child: Column(
                    children: [
                      ShaderMask(
                        blendMode: BlendMode.srcIn,
                        shaderCallback: (bounds) => LinearGradient(
                          colors: dark
                              ? const [Color(0xFF5D9BFF), Color(0xFFEAF2FF)]
                              : const [Color(0xFF2B62E8), Color(0xFF0F172A)],
                        ).createShader(bounds),
                        child: const Text(
                          'dailyhub',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Your connected world, unified',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              FadeTransition(
                opacity: _dotsFade,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ServiceDot(
                      icon: Icons.wb_sunny_rounded,
                      color: Color(0xFFFFC861),
                    ),
                    SizedBox(width: 10),
                    _ServiceDot(
                      icon: Icons.mail_rounded,
                      color: AppColors.coral,
                    ),
                    SizedBox(width: 10),
                    _ServiceDot(
                      icon: Icons.two_wheeler_rounded,
                      color: AppColors.blue,
                    ),
                    SizedBox(width: 10),
                    _ServiceDot(
                      icon: Icons.graphic_eq_rounded,
                      color: AppColors.mint,
                    ),
                  ],
                ),
              ),
            ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _ServiceDot extends StatelessWidget {
  const _ServiceDot({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Icon(icon, color: color, size: 17),
    );
  }
}
