import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/app_tokens.dart';

/// Where an order is on its way to the patient: five steps, with what is done
/// ticked, the current one highlighted and the rest still to come.
///
/// `rejected` shows no steps (the status card already says so). A failed
/// delivery shows every step up to "On the way" done and the last one marked
/// as not completed.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({required this.status, super.key});

  final String status;

  static const steps = <String>[
    'Received',
    'Preparing',
    'Ready for courier',
    'On the way',
    'Delivered to you',
  ];

  /// Index of the step the order is on, or null when the steps do not apply.
  static int? currentStep(String status) => switch (status) {
        'pending' => 0,
        'processing' => 1,
        'ready_for_delivery' => 2,
        'out_for_delivery' => 3,
        'delivered' => 4,
        'delivery_failed' => 3,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final current = currentStep(status);
    if (current == null) return const SizedBox.shrink();

    final failed = status == 'delivery_failed';
    final theme = Theme.of(context);

    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _StepRow(
            label: steps[i],
            isFirst: i == 0,
            isLast: i == steps.length - 1,
            state: _stateOf(i, current, failed),
            textStyle: theme.textTheme.bodyMedium,
          ),
      ],
    );
  }

  static _StepState _stateOf(int index, int current, bool failed) {
    final isFinal = index == steps.length - 1;
    if (failed && isFinal) return _StepState.failed;
    if (_isDone(index, current, failed)) return _StepState.done;
    if (index == current && !failed) return _StepState.current;
    return _StepState.upcoming;
  }

  // The delivered order has every step done, including the last.
  static bool _isDone(int index, int current, bool failed) {
    if (index < current) return true;
    // Delivered: current is the last step and it is complete.
    if (index == current && current == steps.length - 1) return true;
    // A failed delivery still completed the step it failed on.
    if (failed && index == current) return true;
    return false;
  }
}

enum _StepState { done, current, upcoming, failed }

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.label,
    required this.isFirst,
    required this.isLast,
    required this.state,
    required this.textStyle,
  });

  final String label;
  final bool isFirst;
  final bool isLast;
  final _StepState state;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reached = state == _StepState.done || state == _StepState.current;
    final color = switch (state) {
      _StepState.done => AppTheme.success,
      _StepState.current => colors.primary,
      _StepState.failed => AppTheme.error,
      _StepState.upcoming => colors.outlineVariant,
    };
    final description = switch (state) {
      _StepState.done => 'done',
      _StepState.current => 'in progress',
      _StepState.failed => 'not completed',
      _StepState.upcoming => 'to come',
    };

    return Semantics(
      label: '$label, $description',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 28,
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: 2,
                      color: isFirst ? Colors.transparent : color.withValues(alpha: reached ? 1 : 0.5),
                    ),
                  ),
                  _Dot(state: state, color: color),
                  Expanded(
                    child: Container(
                      width: 2,
                      color: isLast
                          ? Colors.transparent
                          : (state == _StepState.done
                              ? AppTheme.success
                              : colors.outlineVariant),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    style: textStyle?.copyWith(
                      fontWeight: state == _StepState.current
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: state == _StepState.upcoming
                          ? colors.onSurfaceVariant
                          : (state == _StepState.failed ? AppTheme.error : null),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.state, required this.color});

  final _StepState state;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final filled = state != _StepState.upcoming;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? color : Colors.transparent,
        border: Border.all(color: color, width: 2),
      ),
      child: switch (state) {
        _StepState.done =>
          const Icon(Icons.check_rounded, size: 14, color: Colors.white),
        _StepState.failed =>
          const Icon(Icons.close_rounded, size: 14, color: Colors.white),
        _ => null,
      },
    );
  }
}
