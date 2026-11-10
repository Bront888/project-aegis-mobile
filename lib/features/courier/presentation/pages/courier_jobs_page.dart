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
import '../../../tracking/data/geolocator_location_port.dart';
import '../../../tracking/data/tracking_repositories.dart';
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
              // Foreground-only GPS, used only on live-tracking builds.
              location: const GeolocatorLocationPort(),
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
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _DeliveryCodeDialog(),
    );
    if (code == null || !mounted) return;
    await _perform(
      () => _controller.complete(job.id, code),
      'Delivered. Great work!',
    );
  }

  Future<void> _failed(CourierJob job) async {
    final result = await showDialog<_FailedReport>(
      context: context,
      builder: (_) => const _FailedDeliveryDialog(),
    );
    if (result == null || !mounted) return;
    await _perform(
      () => _controller.reportFailed(
        job.id,
        reason: result.reason,
        calledPatient: true,
        note: result.note,
      ),
      'Reported. OSBRONT will follow up.',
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
                onFailed: job.isStarted ? () => _failed(job) : null,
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
    this.onFailed,
  });

  final CourierJob job;
  final bool busy;
  final String actionLabel;
  final IconData actionIcon;
  final VoidCallback onAction;

  /// Shown on a started delivery: "I couldn't deliver".
  final VoidCallback? onFailed;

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
            if (onFailed != null)
              TextButton(
                onPressed: busy ? null : onFailed,
                child: const Text('I couldn’t deliver'),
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

/// Asks for the patient's 4-digit code. Held only in this dialog; never
/// stored, logged or shown again.
class _DeliveryCodeDialog extends StatefulWidget {
  const _DeliveryCodeDialog();

  @override
  State<_DeliveryCodeDialog> createState() => _DeliveryCodeDialogState();
}

class _DeliveryCodeDialogState extends State<_DeliveryCodeDialog> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = RegExp(r'^\d{4}$').hasMatch(_code.text);
    return AlertDialog(
      title: const Text('Enter the delivery code'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ask the patient for their 4-digit code once the medicine is in their hands.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            maxLength: 4,
            enableSuggestions: false,
            autocorrect: false,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Delivery code',
              counterText: '',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: ready ? () => Navigator.of(context).pop(_code.text) : null,
          child: const Text('Delivered'),
        ),
      ],
    );
  }
}

class _FailedReport {
  const _FailedReport(this.reason, this.note);
  final FailureReason reason;
  final String? note;
}

/// The rider must confirm they called the patient before reporting a failure.
class _FailedDeliveryDialog extends StatefulWidget {
  const _FailedDeliveryDialog();

  @override
  State<_FailedDeliveryDialog> createState() => _FailedDeliveryDialogState();
}

class _FailedDeliveryDialogState extends State<_FailedDeliveryDialog> {
  final _note = TextEditingController();
  FailureReason? _reason;
  bool _called = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delivery failed'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final reason in FailureReason.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _reason == reason
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(reason.label),
                onTap: () => setState(() => _reason = reason),
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _called,
              onChanged: (v) => setState(() => _called = v ?? false),
              title: const Text('I called the patient'),
            ),
            TextField(
              controller: _note,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Back'),
        ),
        FilledButton(
          onPressed: _reason != null && _called
              ? () {
                  final note = _note.text.trim();
                  Navigator.of(context).pop(
                    _FailedReport(_reason!, note.isEmpty ? null : note),
                  );
                }
              : null,
          child: const Text('Report'),
        ),
      ],
    );
  }
}
