import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Branded loading screen shown when the app opens fresh (first install or
/// cleared from recents) while the saved session is read. Figma frame
/// "01 Launch splash" (approved 16 Nov).
///
/// White background, the transparent OSBRONT mark inside two soft rings that
/// pulse outward, and "Getting things ready" with three dots that light up in
/// turn. If loading drags on past [slowAfter] the line changes to a short
/// reassuring message. Motion is skipped when the device asks for reduced
/// animation. The native splash before it is white too, so there is no flash.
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
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(child: _LogoPulse(controller: _loop)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 56),
              child: Column(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      _slow
                          ? 'Waking things up… this can take up to 30 seconds.'
                          : 'Getting things ready',
                      key: ValueKey(_slow),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppTheme.deepNavy,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Dots(controller: _loop),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoPulse extends StatelessWidget {
  const _LogoPulse({required this.controller});

  final AnimationController controller;

  static const double _size = 240;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'OSBRONT',
      child: SizedBox(
        width: _size,
        height: _size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            _Ring(controller: controller, size: _size, offset: 0),
            _Ring(controller: controller, size: 180, offset: 0.5),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.scale(scale: 0.85 + 0.15 * t, child: child),
              ),
              child: Image.asset(
                'assets/branding/osbront_mark.png',
                width: 140,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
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
        // Grows from 75% to 100% and fades as it goes.
        final scale = 0.75 + 0.25 * t;
        return Opacity(
          opacity: 1 - t,
          child: Container(
            width: size * scale,
            height: size * scale,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.osbrontBlue.withValues(alpha: 0.05),
              border: Border.all(
                color: AppTheme.osbrontBlue.withValues(alpha: 0.18),
                width: 2,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Three dots that light up one after another.
class _Dots extends StatelessWidget {
  const _Dots({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final active = (controller.value * 3).floor() % 3;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.osbrontBlue
                      .withValues(alpha: i == active ? 1 : 0.25),
                ),
              ),
          ],
        );
      },
    );
  }
}
