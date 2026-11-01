import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/format/money.dart';

/// Subtotal, service fee, delivery fee and total as separate lines, exactly as
/// the server priced them.
class FeeBreakdown extends StatelessWidget {
  const FeeBreakdown({
    required this.subtotalKobo,
    required this.serviceFeeKobo,
    required this.deliveryFeeKobo,
    required this.totalKobo,
    super.key,
  });

  final int subtotalKobo;
  final int serviceFeeKobo;
  final int deliveryFeeKobo;
  final int totalKobo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget row(String label, int kobo, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: bold
                  ? theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    )
                  : theme.textTheme.bodyMedium,
            ),
          ),
          Text(
            formatNaira(kobo),
            style: bold
                ? theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  )
                : theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );

    return Column(
      children: [
        row('Medicines', subtotalKobo),
        row('Service fee', serviceFeeKobo),
        row('Delivery fee', deliveryFeeKobo),
        const Divider(height: AppSpacing.xl),
        row('Total', totalKobo, bold: true),
      ],
    );
  }
}

/// Shows the 4-digit code the rider asks for. Hidden until the patient taps
/// Show. It is never written to disk or logs and is not selectable, so it is
/// not copied into other apps by accident.
class DeliveryCodeCard extends StatefulWidget {
  const DeliveryCodeCard({required this.code, super.key});

  final String code;

  @override
  State<DeliveryCodeCard> createState() => _DeliveryCodeCardState();
}

class _DeliveryCodeCardState extends State<DeliveryCodeCard> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = _visible ? widget.code.split('').join(' ') : '• • • •';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppGradients.hero,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delivery code',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 4),
                Semantics(
                  label: _visible
                      ? 'Delivery code ${widget.code.split('').join(' ')}'
                      : 'Delivery code hidden',
                  child: ExcludeSemantics(
                    child: Text(
                      shown,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Only give this to your rider when your medicine is in your hands.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: _visible ? 'Hide code' : 'Show code',
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _visible = !_visible);
            },
            icon: Icon(
              _visible
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    required this.quantity,
    required this.onChanged,
    this.max = 99,
    super.key,
  });

  final int quantity;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.osbrontBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: quantity <= 1 ? 'Remove' : 'Fewer',
            visualDensity: VisualDensity.compact,
            onPressed: () => onChanged(quantity - 1),
            icon: Icon(
              quantity <= 1
                  ? Icons.delete_outline_rounded
                  : Icons.remove_rounded,
            ),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'More',
            visualDensity: VisualDensity.compact,
            onPressed: quantity >= max ? null : () => onChanged(quantity + 1),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class RxBadge extends StatelessWidget {
  const RxBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: AppTheme.warning.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      'Prescription',
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: const Color(0xFFB45309),
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
