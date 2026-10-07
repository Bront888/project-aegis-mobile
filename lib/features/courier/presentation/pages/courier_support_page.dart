import 'package:flutter/material.dart';

class CourierSupportPage extends StatelessWidget {
  const CourierSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Courier support')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text('How can we help?', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('Get help with deliveries, verification, account access, or a delivery issue.', style: theme.textTheme.bodyLarge),
          const SizedBox(height: 20),
          _SupportTile(icon: Icons.local_shipping_outlined, title: 'Delivery issue', subtitle: 'Report a problem with an active delivery.'),
          _SupportTile(icon: Icons.verified_user_outlined, title: 'Verification', subtitle: 'Questions about courier verification or documents.'),
          _SupportTile(icon: Icons.account_circle_outlined, title: 'Account support', subtitle: 'Get help with your courier account.'),
          _SupportTile(icon: Icons.help_outline_rounded, title: 'General help', subtitle: 'Find assistance for anything else.'),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.support_agent_rounded, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text('OSBRONT support channels will be connected here as the support service is activated.', style: theme.textTheme.bodyMedium)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SupportTile extends StatelessWidget {
  const _SupportTile({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: colors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
