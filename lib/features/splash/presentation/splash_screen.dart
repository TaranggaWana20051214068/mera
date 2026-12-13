import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/mera_theme.dart';

/// Menampilkan splash loader beranimasi singkat saat aplikasi pertama dibuka,
/// lalu transisi halus (fade) menuju konten utama [child].
class MeraSplashGate extends StatefulWidget {
  const MeraSplashGate({super.key, required this.child});
  final Widget child;

  @override
  State<MeraSplashGate> createState() => _MeraSplashGateState();
}

class _MeraSplashGateState extends State<MeraSplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  bool _ready = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _scale = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
    _timer = Timer(const Duration(milliseconds: 1050), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _ready
          ? KeyedSubtree(key: const ValueKey('app'), child: widget.child)
          : _SplashBody(
              key: const ValueKey('splash'),
              scale: _scale,
              fade: _fade,
              slide: _slide,
            ),
    );
  }
}

class _SplashBody extends StatelessWidget {
  const _SplashBody({
    super.key,
    required this.scale,
    required this.fade,
    required this.slide,
  });

  final Animation<double> scale;
  final Animation<double> fade;
  final Animation<Offset> slide;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Stack(
          children: [
            // Soft ambient rose glow behind logo
            Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      MeraColors.seed.withValues(alpha: isDark ? 0.24 : 0.14),
                      scheme.surface.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Center(
              child: FadeTransition(
                opacity: fade,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScaleTransition(
                      scale: scale,
                      child: Image.asset(
                        'assets/images/AppIcons/android/adaptive-foreground.png',
                        width: 132,
                        height: 132,
                        errorBuilder: (_, __, ___) => Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: MeraColors.seed.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.water_drop_rounded,
                            size: 48,
                            color: MeraColors.seed,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SlideTransition(
                      position: slide,
                      child: Column(
                        children: [
                          Text(
                            'Mera',
                            style: text.headlineLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Teman Pribadi Siklusmu',
                            style: text.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 44,
              child: Center(
                child: SizedBox(
                  width: 120,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      backgroundColor:
                          MeraColors.seed.withValues(alpha: isDark ? 0.2 : 0.14),
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(MeraColors.seed),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
