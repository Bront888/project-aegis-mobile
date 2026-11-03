import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Shared spacing scale. Prefer these over ad-hoc numbers in new UI.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
}

/// Shared corner radii.
class AppRadius {
  const AppRadius._();

  static const double sm = 10;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 32;
}

/// Brand gradients built only from the canonical OSBRONT colours.
class AppGradients {
  const AppGradients._();

  /// Deep navy into OSBRONT blue, used for hero headers.
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppTheme.deepNavy,
      Color(0xFF0A3A9E),
      AppTheme.osbrontBlue,
    ],
    stops: [0, 0.55, 1],
  );
}
