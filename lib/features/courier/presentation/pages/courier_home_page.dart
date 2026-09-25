import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/courier_deliveries_repository_impl.dart';
import '../../domain/entities/courier_delivery.dart';
import '../../domain/repositories/courier_deliveries_repository.dart';

class CourierHomePage extends StatefulWidget {
  const CourierHomePage({required this.userName, this.repository, this.onOpenDeliveries, super.key});
  final String userName;
  final CourierDeliveriesRepository? repository;
  final VoidCallback? onOpenDeliveries;

  @override
  State<CourierHomePage> createState() => _CourierHomePageState();
}

class _CourierHomePageState extends State<CourierHomePage> {
  late final CourierDeliveriesRepository _repository =
      widget.repository ?? CourierDeliveriesRepositoryImpl(ApiClient());
  late Future<List<CourierDelivery>> _deliveriesFuture = _repository.getDeliveries();

  void _refresh() => setState(() => _deliveriesFuture = _repository.getDeliveries());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final firstName = widget.userName.trim().split(' ').first;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.surface,
                      colors.primary.withValues(alpha: 0.16),
                      colors.primary.withValues(alpha: 0.82),
                    ],
                    stops: const [0, 0.38, 1],
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Welcome $firstName', style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text('Courier workspace', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70)),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
              sliver: SliverToBoxAdapter(
                child: FutureBuilder<List<CourierDelivery>>(
                  future: _deliveriesFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(padding: EdgeInsets.symmetric(vertical: 48), child: Center(child: CircularProgressIndicator()));
                    }
                    if (snapshot.hasError) {
                      return _CourierMessage(title: 'We couldn’t load deliveries', message: 'Check your connection and try again.', actionLabel: 'Try again', onAction: _refresh);
                    }
                    final deliveries = snapshot.data ?? const <CourierDelivery>[];
                    final available = deliveries.where((d) => d.status == 'ready_for_delivery').length;
                    final active = deliveries.where((d) => d.status == 'out_for_delivery').length;
                    final readyDeliveries = deliveries
                        .where((d) => d.status == 'ready_for_delivery')
                        .toList(growable: false);
                    final activeDeliveries = deliveries
                        .where((d) => d.status == 'out_for_delivery')
                        .toList(growable: false);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(child: _MetricCard(label: 'Available', value: '$available')),
                          const SizedBox(width: 12),
                          Expanded(child: _MetricCard(label: 'Active', value: '$active')),
                        ]),
                        const SizedBox(height: 28),
                        Text(
                          'Quick Actions',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _CourierActionCard(
                                icon: Icons.local_shipping_outlined,
                                label: 'Deliveries',
                                onTap: widget.onOpenDeliveries ?? () {},
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _CourierActionCard(
                                icon: Icons.qr_code_scanner_rounded,
                                label: 'Scan package',
                                onTap: () {},
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _CourierActionCard(
                                icon: Icons.account_balance_wallet_outlined,
                                label: 'Earnings',
                                onTap: () {},
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _CourierActionCard(
                                icon: Icons.support_agent_outlined,
                                label: 'Support',
                                onTap: () {},
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Text('Delivery queue', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        if (activeDeliveries.isNotEmpty)
                          _DeliveryPreview(delivery: activeDeliveries.first)
                        else if (readyDeliveries.isNotEmpty)
                          _DeliveryPreview(delivery: readyDeliveries.first)
                        else
                          const _CourierMessage(
                            title: 'No active delivery',
                            message: 'Your next ready-for-pickup order will appear here.',
                          ),
                        const SizedBox(height: 28),
                        Text(
                          'Delivery queue',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (deliveries.isEmpty)
                          const _CourierMessage(title: 'No deliveries yet', message: 'Ready-for-delivery orders will appear here.')
                        else
                          ...deliveries.map((delivery) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _DeliveryPreview(delivery: delivery),
                              )),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CourierActionCard extends StatelessWidget {
  const _CourierActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      elevation: 2,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 92,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: colors.primary, size: 26),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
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
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(18), boxShadow: const [BoxShadow(blurRadius: 12, offset: Offset(0, 4))]),
      child: Column(children: [
        Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(label),
      ]),
    );
  }
}

class _DeliveryPreview extends StatelessWidget {
  const _DeliveryPreview({required this.delivery});
  final CourierDelivery delivery;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = switch (delivery.status) {
      'ready_for_delivery' => 'Ready for pickup',
      'out_for_delivery' => 'Out for delivery',
      'delivered' => 'Delivered',
      _ => delivery.status.replaceAll('_', ' '),
    };
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: colors.primary.withValues(alpha: 0.10), child: Icon(Icons.local_shipping_outlined, color: colors.primary)),
        title: Text(delivery.medicineName, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('Order #${delivery.id} • Qty ${delivery.quantity}'),
        trailing: Text(label, style: TextStyle(color: colors.primary, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _CourierMessage extends StatelessWidget {
  const _CourierMessage({required this.title, required this.message, this.actionLabel, this.onAction});
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.local_shipping_outlined, size: 56, color: theme.colorScheme.primary),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ]),
      ),
    );
  }
}
