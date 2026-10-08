import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/courier_earnings_repository_impl.dart';
import '../../domain/entities/courier_earnings.dart';
import '../../domain/repositories/courier_earnings_repository.dart';

class CourierEarningsPage extends StatefulWidget {
  const CourierEarningsPage({this.repository, super.key});
  final CourierEarningsRepository? repository;

  @override
  State<CourierEarningsPage> createState() => _CourierEarningsPageState();
}

class _CourierEarningsPageState extends State<CourierEarningsPage> {
  late final CourierEarningsRepository _repository =
      widget.repository ?? CourierEarningsRepositoryImpl(ApiClient());
  late Future<CourierEarningsSummary> _summaryFuture = _repository.getSummary();

  Future<void> _refresh() async {
    setState(() => _summaryFuture = _repository.getSummary());
    await _summaryFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Earnings'),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh earnings',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<CourierEarningsSummary>(
        future: _summaryFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _Message(
              title: 'We couldn’t load your earnings',
              message: 'Check your connection and try again.',
              actionLabel: 'Try again',
              onAction: () {
                _refresh();
              },
            );
          }
          final summary = snapshot.data;
          if (summary == null) {
            return const _Message(
              title: 'Earnings unavailable',
              message: 'Your earnings summary could not be loaded.',
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                _BalanceCard(summary: summary),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'Total earned',
                        value: _formatMoney(summary.totalEarnedKobo, summary.currency),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        label: 'Pending',
                        value: _formatMoney(summary.pendingEarningsKobo, summary.currency),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Recent earnings',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                if (summary.recentEarnings.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('Completed delivery earnings will appear here.'),
                    ),
                  )
                else
                  ...summary.recentEarnings.map(_earningTile),
                const SizedBox(height: 24),
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.account_balance_outlined),
                    title: Text('Withdrawal schedule'),
                    subtitle: Text(
                      'Withdrawals will be available on Mondays and Fridays '
                      'when the withdrawal service is activated.',
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _earningTile(CourierEarning earning) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.local_shipping_outlined),
        title: Text('+ ' + _formatMoney(earning.amountKobo, earning.currency)),
        subtitle: Text(
          'Delivery #' + earning.orderId.toString() + ' · ' + earning.medicineName,
        ),
        trailing: Text(_formatDate(earning.createdAt)),
      ),
    );
  }

  String _formatMoney(int kobo, String currency) {
    final amount = (kobo / 100).toStringAsFixed(2);
    return currency == 'NGN' ? '₦' + amount : currency + ' ' + amount;
  }

  String _formatDate(DateTime value) =>
      value.year.toString().padLeft(4, '0') + '-' +
      value.month.toString().padLeft(2, '0') + '-' +
      value.day.toString().padLeft(2, '0');
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.summary});
  final CourierEarningsSummary summary;

  @override
  Widget build(BuildContext context) {
    final amount = (summary.availableBalanceKobo / 100).toStringAsFixed(2);
    final value =
        summary.currency == 'NGN' ? '₦' + amount : summary.currency + ' ' + amount;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Available balance'),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label),
              const SizedBox(height: 6),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      );
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.account_balance_wallet_outlined, size: 52),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      );
}
