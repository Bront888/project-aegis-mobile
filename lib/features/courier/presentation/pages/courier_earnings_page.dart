import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/count_up_text.dart';
import '../../../../app/presentation/widgets/mini_bar_chart.dart';
import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/format/money.dart';
import '../../../../core/live/live_poller.dart';
import '../../../../core/network/api_error_message.dart';
import '../../domain/entities/courier_balance.dart';
import '../../domain/entities/courier_stats.dart';
import '../../domain/repositories/courier_stats_repository.dart';

/// Earnings for the last 7 or 30 days, from `GET /courier/stats`.
class CourierEarningsPage extends StatefulWidget {
  const CourierEarningsPage({
    required this.repository,
    this.balanceRepository,
    this.pollInterval = const Duration(seconds: 15),
    super.key,
  });

  final CourierStatsRepository repository;

  /// `GET /courier/balance`. When null the balance card is left out.
  final CourierBalanceRepository? balanceRepository;
  final Duration pollInterval;

  @override
  State<CourierEarningsPage> createState() => _CourierEarningsPageState();
}

class _CourierEarningsPageState extends State<CourierEarningsPage> {
  int _days = 7;
  late LivePoller<CourierStats> _poller;

  @override
  void initState() {
    super.initState();
    _poller = _createPoller()..start();
  }

  LivePoller<CourierStats> _createPoller() {
    final days = _days;
    return LivePoller<CourierStats>(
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
    // Dispose after the frame so nothing is listening to it any more.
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
      appBar: AppBar(title: const Text('Earnings')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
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
            child: ListenableBuilder(listenable: _poller, builder: _buildBody),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, Widget? _) {
    if (_poller.isInitialLoading) {
      return const SkeletonWithWakeHint(child: SkeletonDetail());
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
    final days = stats.deliveriesPerDay;

    final bars = [
      for (var i = 0; i < days.length; i++)
        BarDatum(
          label: days.length <= 7
              ? weekdayInitial(days[i].date)
              : (i % 5 == 0 ? '${DateTime.tryParse(days[i].date)?.day ?? ''}' : ''),
          value: days[i].earningsKobo,
        ),
    ];

    return RefreshIndicator(
      onRefresh: _poller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          if (_poller.isStale) const StaleBanner(),
          if (widget.balanceRepository != null)
            _BalanceCard(repository: widget.balanceRepository!),
          OsbrontEntrance(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                gradient: AppGradients.hero,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Earned in the last $_days days',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  CountUpText(
                    value: stats.earningsKobo,
                    format: formatNaira,
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    '${stats.deliveries} ${stats.deliveries == 1 ? 'delivery' : 'deliveries'}'
                    '  ·  ${formatNaira(stats.averageEarningKobo)} average',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.reachCyan,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          OsbrontEntrance(
            delay: const Duration(milliseconds: 100),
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
                    'Earnings per day',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  MiniBarChart(
                    data: bars,
                    semanticsLabel: 'Earnings per day for the last $_days days',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Day by day',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (days.isEmpty)
            Text(
              'No activity in this period yet.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            for (final day in days.reversed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(shortDate(day.date)),
                subtitle: Text(
                  '${day.deliveries} ${day.deliveries == 1 ? 'delivery' : 'deliveries'}',
                ),
                trailing: Text(
                  formatNaira(day.earningsKobo),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// What OSBRONT owes the rider and the next payout date. A failure just hides
/// the card; the stats below still work.
class _BalanceCard extends StatefulWidget {
  const _BalanceCard({required this.repository});

  final CourierBalanceRepository repository;

  @override
  State<_BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<_BalanceCard> {
  late final Future<CourierBalance?> _future =
      widget.repository.getBalance().then<CourierBalance?>((b) => b).catchError((_) => null);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<CourierBalance?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: SkeletonBox(height: 88),
          );
        }
        final balance = snapshot.data;
        if (balance == null) return const SizedBox.shrink();
        final date = balance.nextPayoutDate;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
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
              Text('Balance to be paid', style: theme.textTheme.labelLarge),
              const SizedBox(height: 4),
              Text(
                formatNaira(balance.balanceKobo),
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Earned this month: ${formatNaira(balance.earnedThisMonthKobo)}'
                '${date == null ? '' : ' · Next payout ${date.day}/${date.month}/${date.year}'}',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        );
      },
    );
  }
}
