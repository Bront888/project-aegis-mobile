import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/osbront_bottom_nav.dart';
import '../../../../app/presentation/pages/authenticated_section_page.dart';
import '../../../../app/presentation/widgets/osbront_brand_header.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/domain/entities/authenticated_user.dart';
import '../../data/repositories/pharmacist_orders_repository_impl.dart';
import '../../domain/entities/pharmacist_order.dart';
import '../../domain/repositories/pharmacist_orders_repository.dart';
import 'pharmacist_orders_page.dart';

class PharmacistHomePage extends StatefulWidget {
  const PharmacistHomePage({
    required this.user,
    required this.onLogout,
    this.ordersRepository,
    super.key,
  });

  final AuthenticatedUser user;
  final VoidCallback onLogout;
  final PharmacistOrdersRepository? ordersRepository;

  @override
  State<PharmacistHomePage> createState() => _PharmacistHomePageState();
}

class _PharmacistHomePageState extends State<PharmacistHomePage> {
  late final PharmacistOrdersRepository _repository =
      widget.ordersRepository ?? PharmacistOrdersRepositoryImpl(ApiClient());

  late Future<List<PharmacistOrder>> _ordersFuture = _repository.getOrders();

  int _currentIndex = 0;

  void _refresh() {
    setState(() {
      _ordersFuture = _repository.getOrders();
    });
  }

  void _selectNavigation(int index) {
    if (index == 4) {
      return;
    }
    setState(() => _currentIndex = index);
  }

  void _openQuickAction(Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final firstName = widget.user.fullName.trim().split(' ').first;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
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
                    const Row(
                      children: [
                        OsbrontBrandHeader(),
                        Spacer(),
                        Icon(Icons.notifications_none_rounded),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Welcome $firstName',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pharmacist workspace',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
              sliver: SliverToBoxAdapter(
                child: FutureBuilder<List<PharmacistOrder>>(
                  future: _ordersFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (snapshot.hasError) {
                      return _ErrorState(onRetry: _refresh);
                    }

                    final orders = snapshot.data ?? const <PharmacistOrder>[];
                    final pending = orders.where((order) => order.status == 'pending').length;
                    final processing = orders.where((order) => order.status == 'processing').length;
                    final ready = orders.where((order) => order.status == 'ready_for_delivery').length;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _MetricCard(
                                label: 'Pending',
                                value: '$pending',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _MetricCard(
                                label: 'Processing',
                                value: '$processing',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _MetricCard(
                                label: 'Ready',
                                value: '$ready',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'Quick Actions',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _ActionCard(
                                icon: Icons.receipt_long_outlined,
                                title: 'Orders',
                                onTap: () => _openQuickAction(
                                  const PharmacistOrdersPage(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _ActionCard(
                                icon: Icons.inventory_2_outlined,
                                title: 'Inventory',
                                onTap: () => _openQuickAction(
                                  const AuthenticatedSectionPage(
                                    title: 'Inventory',
                                    subtitle: 'Inventory management is not connected yet.',
                                    icon: Icons.inventory_2_outlined,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _ActionCard(
                                icon: Icons.people_outline,
                                title: 'Customers',
                                onTap: () => _openQuickAction(
                                  const AuthenticatedSectionPage(
                                    title: 'Customers',
                                    subtitle: 'Customer management will appear here.',
                                    icon: Icons.people_outline,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _ActionCard(
                                icon: Icons.storefront_outlined,
                                title: 'Pharmacy',
                                onTap: () => _openQuickAction(
                                  const AuthenticatedSectionPage(
                                    title: 'Pharmacy',
                                    subtitle: 'Pharmacy profile and management will appear here.',
                                    icon: Icons.storefront_outlined,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (orders.isNotEmpty) ...[
                          const SizedBox(height: 28),
                          Text(
                            'Recent orders',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...orders.take(3).map(
                                (order) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _OrderPreview(order: order),
                                ),
                              ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: OsbrontBottomNav(
        currentIndex: _currentIndex,
        onSelected: _selectNavigation,
        items: const [
          OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
          OsbrontNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
          OsbrontNavItem(icon: Icons.inventory_2_outlined, label: 'Inventory'),
          OsbrontNavItem(icon: Icons.bar_chart_outlined, label: 'Reports'),
          OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(label),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      elevation: 3,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 118,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: colors.primary, size: 28),
              const SizedBox(height: 10),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderPreview extends StatelessWidget {
  const _OrderPreview({required this.order});

  final PharmacistOrder order;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: 0.10),
          child: Icon(Icons.medication_outlined, color: colors.primary),
        ),
        title: Text(order.medicineName),
        subtitle: Text('Order #${order.id} · Qty ${order.quantity}'),
        trailing: Text(
          _statusLabel(order.status),
          style: TextStyle(
            color: _statusColor(order.status, colors),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('We couldn’t load your pharmacy orders.'),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    );
  }
}

String _statusLabel(String status) {
  return switch (status) {
    'ready_for_delivery' => 'Ready',
    'out_for_delivery' => 'Out for delivery',
    _ => status.replaceAll('_', ' '),
  };
}

Color _statusColor(String status, ColorScheme colors) {
  return switch (status) {
    'pending' => colors.primary,
    'processing' => colors.secondary,
    'ready_for_delivery' => colors.tertiary,
    'delivered' => colors.primary,
    'rejected' => colors.error,
    _ => colors.onSurfaceVariant,
  };
}
