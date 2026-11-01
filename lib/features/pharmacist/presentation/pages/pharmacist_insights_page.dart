import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/count_up_text.dart';
import '../../../../app/presentation/widgets/mini_bar_chart.dart';
import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/presentation/widgets/stat_tile.dart';
import '../../../../app/presentation/widgets/status_chip.dart';
import '../../../../app/presentation/widgets/status_donut.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/format/money.dart';
import '../../../../core/live/live_poller.dart';
import '../../../../core/network/api_error_message.dart';
import '../../domain/entities/pharmacist_stats.dart';
import '../../domain/repositories/pharmacist_stats_repository.dart';

/// Insights from `GET /pharmacist/stats`, which the server scopes to this
/// pharmacist's own pharmacy. Revenue is what patients paid for medicines;
/// commission and payout figures are not shown here.
class PharmacistInsightsPage extends StatefulWidget {
  const PharmacistInsightsPage({
    required this.repository,
    this.pollInterval = const Duration(seconds: 15),
    this.showAppBar = true,
    super.key,
  });

  final PharmacistStatsRepository repository;
  final Duration pollInterval;
  final bool showAppBar;

  @override
  State<PharmacistInsightsPage> createState() => _PharmacistInsightsPageState();
}

class _PharmacistInsightsPageState extends State<PharmacistInsightsPage> {
  int _days = 7;
  late LivePoller<PharmacistStats> _poller;

  @override
  void initState() {
    super.initState();
    _poller = _createPoller()..start();
  }

  LivePoller<PharmacistStats> _createPoller() {
    final days = _days;
    return LivePoller<PharmacistStats>(
      fetch: () => widget.repository.getStats(days: days),
      interval: widget.pollInterval,
    );
  }

  void _select(int days) {
    if (days == _days) return;
    final old = _poller;
    setState(() {
      _days = days;
      _poller = _createPoller()..start();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  void dispose() {
    _poller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.showAppBar ? AppBar(title: const Text('Insights')) : null,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment<int>(value: 7, label: Text('7 days')),
                    ButtonSegment<int>(value: 30, label: Text('30 days')),
                  ],
                  selected: {_days},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) => _select(selection.first),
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
      ),
    );
  }

  Widget _buildBody(BuildContext context, Widget? _) {
    if (_poller.isInitialLoading) {
      return const SkeletonWithWakeHint(child: SkeletonHome());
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
    final days = stats.ordersPerDay;

    final orderBars = [
      for (var i = 0; i < days.length; i++)
        BarDatum(
          label: days.length <= 7
              ? weekdayInitial(days[i].date)
              : (i % 5 == 0
                    ? '${DateTime.tryParse(days[i].date)?.day ?? ''}'
                    : ''),
          value: days[i].orders,
        ),
    ];

    final revenueBars = [
      for (var i = 0; i < stats.revenuePerDay.length; i++)
        BarDatum(
          label: stats.revenuePerDay.length <= 7
              ? weekdayInitial(stats.revenuePerDay[i].date)
              : (i % 5 == 0
                    ? '${DateTime.tryParse(stats.revenuePerDay[i].date)?.day ?? ''}'
                    : ''),
          value: stats.revenuePerDay[i].amountKobo,
        ),
    ];

    return RefreshIndicator(
      onRefresh: _poller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xs,
          AppSpacing.xl,
          AppSpacing.xxl,
        ),
        children: [
          if (_poller.isStale) const StaleBanner(),
          OsbrontEntrance(
            child: _RevenueCard(stats: stats, days: _days),
          ),
          const SizedBox(height: AppSpacing.lg),
          OsbrontEntrance(
            delay: const Duration(milliseconds: 80),
            child: Row(
              children: [
                Expanded(
                  child: StatTile(
                    icon: Icons.pending_actions_rounded,
                    label: 'Waiting on you',
                    accent: AppTheme.warning,
                    live: true,
                    value: CountUpText(value: stats.queue.total),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: StatTile(
                    icon: Icons.assignment_outlined,
                    label: 'Prescriptions to review',
                    accent: AppTheme.osbrontBlue,
                    live: true,
                    value: CountUpText(
                      value: stats.queue.prescriptionsAwaitingReview,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OsbrontEntrance(
            delay: const Duration(milliseconds: 140),
            child: _Panel(
              title: 'Orders by status',
              child: StatusDonut(
                centerValue: '${stats.totalOrders}',
                centerLabel: 'orders',
                slices: [
                  for (final row in stats.statusBreakdown)
                    DonutSlice(
                      label: OrderStatusChip.labelFor(row.status),
                      value: row.count,
                      color: OrderStatusChip.colorFor(row.status),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OsbrontEntrance(
            delay: const Duration(milliseconds: 200),
            child: _Panel(
              title: 'Orders per day',
              child: MiniBarChart(
                data: orderBars,
                semanticsLabel: 'Orders per day for the last $_days days',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OsbrontEntrance(
            delay: const Duration(milliseconds: 240),
            child: _Panel(
              title: 'Revenue per day',
              child: MiniBarChart(
                data: revenueBars,
                color: AppTheme.success,
                semanticsLabel: 'Revenue per day for the last $_days days',
              ),
            ),
          ),
          if (stats.topMedicines.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            OsbrontEntrance(
              delay: const Duration(milliseconds: 280),
              child: _Panel(
                title: 'Most ordered',
                child: Column(
                  children: [
                    for (final medicine in stats.topMedicines)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                medicine.medicineName,
                                style: theme.textTheme.bodyMedium,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${medicine.quantity} in ${medicine.orders} '
                              '${medicine.orders == 1 ? 'order' : 'orders'}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({required this.stats, required this.days});

  final PharmacistStats stats;
  final int days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: AppGradients.hero,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Paid for medicines in the last $days days',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          CountUpText(
            value: stats.revenueKobo,
            format: formatNaira,
            style: theme.textTheme.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${stats.totalOrders} ${stats.totalOrders == 1 ? 'order' : 'orders'}'
            '  ·  ${stats.prescriptionOrders} with a prescription',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.reachCyan,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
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
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          child,
        ],
      ),
    );
  }
}
