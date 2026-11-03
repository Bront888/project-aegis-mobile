import 'package:flutter/material.dart';

/// A number that counts up from zero the first time it appears, then glides to
/// each new value. Shows the final value straight away when the device asks
/// to reduce motion.
class CountUpText extends StatelessWidget {
  const CountUpText({
    required this.value,
    this.format = _plain,
    this.style,
    this.duration = const Duration(milliseconds: 700),
    super.key,
  });

  final int value;

  /// Turns the animated whole number into text, for example `formatNaira`.
  final String Function(int) format;
  final TextStyle? style;
  final Duration duration;

  static String _plain(int value) => value.toString();

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(format(value), style: style);
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) =>
          Text(format(animated.round()), style: style),
    );
  }
}
