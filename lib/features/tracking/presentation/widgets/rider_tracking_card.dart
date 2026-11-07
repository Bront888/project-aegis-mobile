import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/stat_tile.dart';
import '../../../../core/live/live_poller.dart';
import '../../domain/tracking.dart';
import '../../domain/tracking_ports.dart';
import 'rider_map_view.dart';

/// "Where is my rider?" for the patient (contract update #9, B).
///
/// It polls every 12 seconds while it is on screen. No map yet: it shows the
/// rider's first name and how long ago the last position arrived. Riders on
/// ordinary phones, or any delivery that has ended, show status only.
class RiderTrackingCard extends StatefulWidget {
  const RiderTrackingCard({
    required this.orderId,
    required this.repository,
    this.interval = const Duration(seconds: 12),
    this.clock = DateTime.now,
    super.key,
  });

  final int orderId;
  final TrackingRepository repository;
  final Duration interval;
  final DateTime Function() clock;

  /// "just now", "35 seconds ago", "4 minutes ago".
  static String ago(Duration age) {
    if (age.inSeconds < 15) return 'just now';
    if (age.inSeconds < 60) return '${age.inSeconds} seconds ago';
    final minutes = age.inMinutes;
    return minutes == 1 ? '1 minute ago' : '$minutes minutes ago';
  }

  @override
  State<RiderTrackingCard> createState() => _RiderTrackingCardState();
}

class _RiderTrackingCardState extends State<RiderTrackingCard> {
  late final LivePoller<OrderTracking> _poller = LivePoller<OrderTracking>(
    fetch: () => widget.repository.getTracking(widget.orderId),
    interval: widget.interval,
  );

  @override
  void initState() {
    super.initState();
    _poller.start();
  }

  @override
  void dispose() {
    _poller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _poller,
      builder: (context, _) {
        if (_poller.isInitialLoading) {
          return const SkeletonShimmer(child: SkeletonBox(height: 72));
        }
        final tracking = _poller.data;
        // A failed first load shows nothing: tracking is a bonus, and the
        // order timeline above already tells the patient the status.
        if (tracking == null) return const SizedBox.shrink();

        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final location = tracking.lastLocation;
        final name = tracking.courierFirstName;

        final String title;
        final String? detail;
        if (tracking.trackingAvailable && location != null) {
          title = name == null ? 'Your rider is on the way' : '$name is on the way';
          detail = 'Last seen ${RiderTrackingCard.ago(widget.clock().toUtc().difference(location.recordedAt))}';
        } else if (tracking.trackingAvailable) {
          title = name == null ? 'Your rider is on the way' : '$name is on the way';
          detail = 'Waiting for the rider’s location…';
        } else {
          title = 'Your order is on the way';
          detail = 'Live location isn’t available for this delivery. '
              'You’ll still see every status update here.';
        }

        final card = Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.primary.withValues(alpha: 0.25)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tracking.trackingAvailable && location != null
                  ? LiveDot(color: colors.primary)
                  : Icon(Icons.local_shipping_outlined, color: colors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        if (!tracking.trackingAvailable || location == null) return card;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            card,
            const SizedBox(height: 12),
            RiderMapView(lat: location.lat, lng: location.lng),
          ],
        );
      },
    );
  }
}
