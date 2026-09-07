import 'package:flutter/material.dart';

/// Reusable navigation controls for the signup flow.
class SignupNavigation extends StatelessWidget {
  const SignupNavigation({
    super.key,
    required this.onNext,
    this.onBack,
    this.nextLabel = 'Next',
    this.isLoading = false,
    this.nextIcon = Icons.arrow_forward,
  });

  final VoidCallback onNext;
  final VoidCallback? onBack;
  final String nextLabel;
  final bool isLoading;
  final IconData nextIcon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (onBack != null)
          Expanded(
            child: OutlinedButton.icon(
              onPressed: isLoading ? null : onBack,
              icon: const Icon(Icons.arrow_back),
              label: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Back'),
              ),
            ),
          )
        else
          const Spacer(),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: isLoading ? null : onNext,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(scale: animation, child: child),
              ),
              child: isLoading
                  ? const SizedBox(
                      key: ValueKey('loading'),
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      nextIcon,
                      key: ValueKey(nextIcon),
                    ),
            ),
            label: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: child,
              ),
              child: Text(
                nextLabel,
                key: ValueKey(nextLabel),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
