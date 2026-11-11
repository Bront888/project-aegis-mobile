import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Branded loading screen shown when the app opens fresh (first install or
/// cleared from recents) while the saved session is read.
///
/// The logo fades and scales in on the hero gradient, two rings pulse behind
/// it and a thin progress bar slides along under the name. If loading drags on
/// past [slowAfter] a short reassuring message appears. Motion is skipped when
/// the device asks for reduced animation.
class LaunchSplash extends StatefulWidget {
  const LaunchSplash({
    this.slowAfter = const Duration(seconds: 5),
    super.key,
  });

  final Duration slowAfter;

  @override
  State<LaunchSplash> createState() => _LaunchSplashState();
}

class _LaunchSplashState extends State<LaunchSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  Timer? _slowTimer;
  bool _slow = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _slowTimer = Timer(widget.slowAfter, () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!MediaQuery.disableAnimationsOf(context)) _loop.repeat();
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.deepNavy,
              Color(0xFF0A3A9E),
              AppTheme.osbrontBlue,
            ],
            stops: [0, 0.55, 1],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _LogoPulse(controller: _loop),
                const SizedBox(height: 20),
                const Text(
                  'OSBRONT',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 20),
                _ProgressSlide(controller: _loop),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  alignment: Alignment.topCenter,
                  child: _slow
                      ? const Padding(
                          padding: EdgeInsets.only(top: 24),
                          child: Column(
                            children: [
                              Text(
                                'Waking things up…',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'The first start can take up to 30 seconds. '
                                'Thanks for waiting.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xCCFFFFFF),
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoPulse extends StatelessWidget {
  const _LogoPulse({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'OSBRONT',
      child: SizedBox(
        width: 200,
        height: 200,
        child: Stack(
          alignment: Alignment.center,
          children: [
            _Ring(controller: controller, size: 200, offset: 0),
            _Ring(controller: controller, size: 150, offset: 0.5),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.scale(scale: 0.8 + 0.2 * t, child: child),
              ),
              child: Container(
                width: 104,
                height: 104,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Image.asset(
                  'assets/branding/osbront_main_logo.png',
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({
    required this.controller,
    required this.size,
    required this.offset,
  });

  final AnimationController controller;
  final double size;
  final double offset;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = (controller.value + offset) % 1;
        // Grows from 70% to 100% and fades out as it goes.
        return Opacity(
          opacity: (1 - t) * 0.5,
          child: Container(
            width: size * (0.7 + 0.3 * t),
            height: size * (0.7 + 0.3 * t),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        );
      },
    );
  }
}

class _ProgressSlide extends StatelessWidget {
  const _ProgressSlide({required this.controller});

  final AnimationController controller;

  static const double _track = 160;
  static const double _bar = 56;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _track,
      height: 4,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0x38FFFFFF),
        borderRadius: BorderRadius.circular(2),
      ),
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => Align(
          alignment: Alignment(-1 + 2 * Curves.easeInOut.transform(controller.value), 0),
          child: Container(
            width: _bar,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }
}
