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
              label: const Text('Back'),
            ),
          )
        else
          const Spacer(),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: isLoading ? null : onNext,
            icon: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(nextIcon),
            label: Text(nextLabel),
          ),
        ),
      ],
    );
  }
}
