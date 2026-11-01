import 'package:flutter/material.dart';

/// Compact, role-agnostic progress indicator for the signup flow.
class SignupProgressIndicator extends StatelessWidget {
  const SignupProgressIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.currentTitle,
  }) : assert(currentStep >= 0),
       assert(totalSteps > 0),
       assert(currentStep < totalSteps);

  final int currentStep;
  final int totalSteps;
  final String currentTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress = (currentStep + 1) / totalSteps;

    return Semantics(
      container: true,
      label:
          'Step ${currentStep + 1} of $totalSteps, $currentTitle, current step',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'Step ${currentStep + 1} of $totalSteps',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              Text(
                currentTitle,
                textAlign: TextAlign.end,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeInOut,
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 5,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    colorScheme.primary,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
