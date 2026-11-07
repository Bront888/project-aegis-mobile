import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/stat_tile.dart';
import '../location_sharing_controller.dart';

/// The always-visible sign that the rider's location is being shared.
class SharingIndicator extends StatelessWidget {
  const SharingIndicator({required this.controller, super.key});

  final LocationSharingController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.isSharing) return const SizedBox.shrink();
        final theme = Theme.of(context);
        final noSignal = controller.hasNoSignal;
        final color = noSignal ? theme.colorScheme.error : theme.colorScheme.primary;

        return Semantics(
          liveRegion: true,
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                noSignal
                    ? Icon(Icons.location_off_outlined, color: color)
                    : LiveDot(color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    noSignal
                        ? 'No location signal. Turn on location so the patient can follow you.'
                        : 'Sharing your location with the patient. It stops when you finish the delivery.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
