import '../../../../app/presentation/widgets/emergency_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/stat_tile.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/presentation/widgets/status_chip.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/config/app_flags.dart';
import '../../../../core/format/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../tracking/data/tracking_repositories.dart';
import '../../../tracking/domain/tracking_ports.dart';
import '../../../tracking/presentation/location_sharing_controller.dart';
import '../../../tracking/presentation/widgets/sharing_indicator.dart';
import '../../../../core/network/api_error_message.dart';
import '../../domain/entities/courier_job.dart';
import '../../domain/repositories/courier_jobs_repository.dart';
import '../controllers/courier_jobs_controller.dart';

/// The courier's job board: active deliveries on top, open jobs below. It
/// refreshes by itself and every action updates the board straight away.
class CourierJobsPage extends StatefulWidget {
  const CourierJobsPage({
    required this.repository,
    this.pollInterval = const Duration(seconds: 10),
    this.sharing,
    super.key,
  });

  final CourierJobsRepository repository;
  final Duration pollInterval;

  /// Shares the rider's position during a started delivery (contract update
  /// #9, B). Null means off: it is created only when `OSBRONT_LIVE_TRACKING`
  /// is set.
  final LocationSharingController? sharing;

  @override
  State<CourierJobsPage> createState() => _CourierJobsPageState();
}

class _CourierJobsPageState extends State<CourierJobsPage> {
  late final CourierJobsController _controller = CourierJobsController(
    widget.repository,
    interval: widget.pollInterval,
    onDeliveryFinished: () => _sharing?.stop(),
  );

  late final LocationSharingController? _sharing = widget.sharing ??
      (AppFlags.liveTracking
          ? LocationSharingController(
              // A real position source needs the geolocator package; until it
              // is added nothing is read or sent.
              location: const UnavailableLocationPort(),
              reporter: LocationReportRepositoryImpl(ApiClient()),
            )
          : null);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncSharing);
    _controller.start();
  }

  /// Share only while one of this rider's deliveries is under way.
  void _syncSharing() {
    final sharing = _sharing;
    if (sharing == null) return;
    final started = _controller.snapshot.active.where((job) => job.isStarted);
    if (started.isEmpty) {
      sharing.stop();
    } else {
      sharing.start(started.first.id);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_syncSharing);
    _sharing?.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _perform(
    Future<String?> Function() action,
    String success,
  ) async {
    final failure = await action();
    if (!mounted) return;
    if (failure == null) HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failure ?? success)));
  }

  Future<void> _accept(CourierJob job) => _perform(
        () => _controller.accept(job.id),
        'Job accepted. Head to ${job.pharmacyName ?? 'the pharmacy'}.',
      );

  Future<void> _start(CourierJob job) => _perform(
        () => _controller.startDelivery(job.id),
        'Delivery started. Stay safe!',
      );

  Future<void> _complete(CourierJob job) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mark as delivered?'),
        content: const Text(
          'Only confirm once the medicine has been handed to the patient.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Not yet'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delivered'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _perform(
      () => _controller.complete(job.id),
      'Delivered. Great work!',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Deliveries'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.lg),
            child: LiveDot(),
          ),
        ],
      ),
      body: ListenableBuilder(listenable: _controller, builder: _buildBody),
    );
  }

  Widget _buildBody(BuildContext context, Widget? _) {
    final poller = _controller.poller;

    if (poller.isInitialLoading) {
      return const SkeletonWithWakeHint(child: SkeletonList());
    }
    if (_controller.notConnected) {
      return const EmptyState(
        icon: Icons.sync_alt_rounded,
        title: 'Deliveries are being connected',
        message:
            'The job board isn’t switched on in this version yet. Check back soon.',
      );
    }
    if (poller.hasBlockingError) {
      return ErrorState(
        onRetry: poller.retry,
        message: apiErrorMessage(
          poller.error!,
          fallback: 'Check your connection and try again.',
        ),
      );
    }

    final snapshot = _controller.snapshot;

    return RefreshIndicator(
      onRefresh: poller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          if (poller.isStale) const StaleBanner(),
          if (_sharing != null) SharingIndicator(controller: _sharing),
          if (snapshot.isEmpty)
            const SizedBox(
              height: 380,
              child: EmptyState(
                icon: Icons.local_shipping_outlined,
                title: 'No jobs right now',
                message:
                    'New deliveries show up here by themselves. Pull down to check now.',
              ),
            ),
          if (snapshot.active.isNotEmpty) ...[
            _SectionTitle(title: 'Active now', count: snapshot.active.length),
            for (final job in snapshot.active)
              _JobCard(
                job: job,
                busy: _controller.isBusy(job.id),
                actionLabel: job.isStarted ? 'Mark delivered' : 'Start delivery',
                actionIcon: job.isStarted
                    ? Icons.check_circle_outline_rounded
                    : Icons.navigation_outlined,
                onAction: () => job.isStarted ? _complete(job) : _start(job),
              ),
          ],
          if (snapshot.available.isNotEmpty) ...[
            _SectionTitle(
              title: 'Available jobs',
              count: snapshot.available.length,
            ),
            for (final job in snapshot.available)
              _JobCard(
                job: job,
                busy: _controller.isBusy(job.id),
                actionLabel: 'Accept job',
                actionIcon: Icons.add_task_rounded,
                onAction: () => _accept(job),
              ),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.md),
      child: Row(
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({
    required this.job,
    required this.busy,
    required this.actionLabel,
    required this.actionIcon,
    required this.onAction,
  });

  final CourierJob job;
  final bool busy;
  final String actionLabel;
  final IconData actionIcon;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return OsbrontEntrance(
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (job.isEmergency) ...[
              const EmergencyBadge(),
              const SizedBox(height: AppSpacing.sm),
              const EmergencyNotice(),
              const SizedBox(height: AppSpacing.md),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    job.summary,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                OrderStatusChip(status: job.status),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (job.pharmacyName != null)
              _DetailRow(icon: Icons.storefront_outlined, text: job.pharmacyName!),
            if (job.deliveryAddress != null || job.deliveryTown != null)
              _DetailRow(
                icon: Icons.location_on_outlined,
                text: [
                  if (job.deliveryAddress != null) job.deliveryAddress!,
                  if (job.deliveryTown != null) job.deliveryTown!,
                ].join(', '),
              ),
            if (job.earningKobo != null)
              _DetailRow(
                icon: Icons.payments_outlined,
                text: 'You earn ${formatNaira(job.earningKobo!)}',
                emphasise: true,
              ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: busy ? null : onAction,
              icon: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(actionIcon),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.text,
    this.emphasise = false,
  });

  final IconData icon;
  final String text;
  final bool emphasise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: emphasise ? FontWeight.w700 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
