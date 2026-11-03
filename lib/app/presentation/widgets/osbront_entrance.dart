import 'package:flutter/material.dart';

/// Fades and lifts [child] into place the first time it is built.
///
/// The delay is part of a single animation (no timers), so it is safe in
/// widget tests. Motion is skipped when the device asks to reduce animations.
class OsbrontEntrance extends StatelessWidget {
  const OsbrontEntrance({
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
    this.offset = 16,
    super.key,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offset;

  @override
  Widget build(BuildContext context) {
    final total = delay + duration;
    if (MediaQuery.disableAnimationsOf(context) || total == Duration.zero) {
      return child;
    }

    final start = delay.inMilliseconds / total.inMilliseconds;
    final curve = Interval(start, 1.0, curve: Curves.easeOutCubic);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: total,
      child: child,
      builder: (context, progress, child) {
        final value = curve.transform(progress);
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * offset),
            child: child,
          ),
        );
      },
    );
  }
}
