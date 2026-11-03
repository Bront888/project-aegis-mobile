import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/app_tokens.dart';

/// Branded gradient header used at the top of role home and section pages.
///
/// Content placed inside is drawn on a dark background, so use light text and
/// icons.
class OsbrontHeroHeader extends StatelessWidget {
  const OsbrontHeroHeader({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 28),
    this.bottomRadius = AppRadius.xl,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double bottomRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppGradients.hero,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(bottomRadius),
          bottomRight: Radius.circular(bottomRadius),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -50,
            top: -40,
            child: _Glow(
              size: 190,
              color: AppTheme.reachCyan.withValues(alpha: 0.35),
            ),
          ),
          Positioned(
            left: -70,
            bottom: -90,
            child: _Glow(
              size: 220,
              color: AppTheme.osbrontBlue.withValues(alpha: 0.55),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
