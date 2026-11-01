import 'package:flutter/material.dart';

class OsbrontBrandHeader extends StatelessWidget {
  const OsbrontBrandHeader({this.onDark = false, super.key});

  /// Use on the dark hero gradient: white wordmark and a white badge behind
  /// the logo so it stays legible.
  final bool onDark;

  static Widget _logo(double size) => Image.asset(
        'assets/branding/osbront_main_logo.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onDark)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: _logo(22),
          )
        else
          _logo(30),
        const SizedBox(width: 7),
        Text(
          'OSBRONT',
          style: theme.textTheme.titleMedium?.copyWith(
            color: onDark ? Colors.white : theme.colorScheme.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}
