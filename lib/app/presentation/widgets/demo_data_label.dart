import 'package:flutter/material.dart';

import '../../../core/config/app_flags.dart';
import '../../theme/app_theme.dart';

/// Puts a small "Demo data" label over every screen of a demo build
/// (`--dart-define=OSBRONT_MOCKS=true`), so sample medicines, orders and
/// inventory are never mistaken for real ones. Production builds show nothing.
class DemoDataLabel extends StatelessWidget {
  const DemoDataLabel({
    required this.child,
    this.visible = AppFlags.mocks,
    super.key,
  });

  final Widget child;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return child;
    return Stack(
      children: [
        child,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: IgnorePointer(
              child: Center(
                child: Semantics(
                  label: 'Demo data. Nothing here is real.',
                  excludeSemantics: true,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.warning,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Demo data',
                      style: TextStyle(
                        color: AppTheme.deepNavy,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
