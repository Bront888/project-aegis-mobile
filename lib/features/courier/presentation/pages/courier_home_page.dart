import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/count_up_text.dart';
import '../../../../app/presentation/widgets/mini_bar_chart.dart';
import '../../../../app/presentation/widgets/osbront_brand_header.dart';
import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/osbront_hero_header.dart';
import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/stat_tile.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/format/money.dart';
import '../../../../core/live/live_poller.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../auth/domain/entities/authenticated_user.dart';
import '../../domain/entities/courier_stats.dart';
import '../../domain/repositories/courier_stats_repository.dart';

/// Courier home: live job counts, this week's numbers and a bar chart.
class CourierHomePage extends StatefulWidget {
  const CourierHomePage({
    required this.user,
    required this.statsRepository,
    required this.onOpenTab,
    this.pollInterval = const Duration(seconds: 10),
    super.key,
  });

  final AuthenticatedUser user;
  final CourierStatsRepository statsRepository;

  /// Switches the shell to another tab (1 is Deliveries).
  final ValueChanged<int> onOpenTab;
  final Duration pollInterval;

  @override
  State<CourierHomePage> createState() => _CourierHomePageState();
}

class _CourierHomePageState extends State<CourierHomePage> {
  late final LivePoller<CourierStats> _poller = LivePoller<CourierStats>(
    fetch: () => widget.statsRepository.getStats(days: 7),
    interval: widget.pollInterval,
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

  static String _jobs(int count) => '$count ${count == 1 ? 'job' : 'jobs'}';

  String _subtitle() {
    if (!_poller.hasData) return 'Checking for jobs…';
    final waiting = _poller.data!.availableJobs;
    return waiting > 0
        ? '${_jobs(waiting)} waiting for you'
        : 'No new jobs right now';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final firstName = widget.user.fullName.trim().split(' ').first;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Column(
        children: [
          OsbrontHeroHeader(
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const OsbrontBrandHeader(onDark: true),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    firstName.isEmpty ? 'Hello' : 'Hello, $firstName',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ListenableBuilder(
                    listenable: _poller,
                    builder: (context, _) => Text(
                      _subtitle(),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _poller,
              builder: _buildBody,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, Widget? _) {
    if (_poller.isInitialLoading) {
      return const SkeletonWithWakeHint(child: _HomeSkeleton());
    }
    if (_poller.hasBlockingError) {
      return ErrorState(
        onRetry: _poller.retry,
        message: apiErrorMessage(
          _poller.error!,
          fallback: 'Check your connection and try again.',
        ),
      );
    }

    final stats = _poller.data!;
    final theme = Theme.of(context);
    final bars = [
      for (final day in stats.deliveriesPerDay)
        BarDatum(label: weekdayInitial(day.date), value: day.deliveries),
    ];

    return RefreshIndicator(
      onRefresh: _poller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          if (_poller.isStale) const StaleBanner(),
          OsbrontEntrance(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: StatTile(
                      icon: Icons.work_outline_rounded,
                      label: 'Available jobs',
                      live: true,
                      value: CountUpText(value: stats.availableJobs),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: StatTile(
                      icon: Icons.local_shipping_outlined,
                      label: 'Active deliveries',
                      accent: AppTheme.reachCyan,
                      live: true,
                      value: CountUpText(value: stats.activeDeliveries),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OsbrontEntrance(
            delay: const Duration(milliseconds: 80),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: StatTile(
                      icon: Icons.check_circle_outline_rounded,
                      label: 'Delivered, 7 days',
                      accent: AppTheme.success,
                      value: CountUpText(value: stats.deliveries),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: StatTile(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Earned, 7 days',
                      accent: AppTheme.warning,
                      value: CountUpText(
                        value: stats.earningsKobo,
                        format: formatNaira,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          OsbrontEntrance(
            delay: const Duration(milliseconds: 160),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Deliveries this week',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  MiniBarChart(
                    data: bars,
                    semanticsLabel: 'Deliveries per day for the last 7 days',
                  ),
                  if (stats.deliveries == 0) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'No deliveries yet. Accept a job to get started.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: () => widget.onOpenTab(1),
            icon: const Icon(Icons.local_shipping_outlined),
            label: Text(
              stats.availableJobs > 0
                  ? 'See ${_jobs(stats.availableJobs)} available'
                  : 'Open deliveries',
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return const SkeletonShimmer(
      child: SingleChildScrollView(
        physics: NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: SkeletonBox(height: 112, radius: AppRadius.md)),
                SizedBox(width: AppSpacing.md),
                Expanded(child: SkeletonBox(height: 112, radius: AppRadius.md)),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(child: SkeletonBox(height: 112, radius: AppRadius.md)),
                SizedBox(width: AppSpacing.md),
                Expanded(child: SkeletonBox(height: 112, radius: AppRadius.md)),
              ],
            ),
            SizedBox(height: AppSpacing.xl),
            SkeletonBox(height: 190, radius: AppRadius.md),
          ],
        ),
      ),
    );
  }
}
