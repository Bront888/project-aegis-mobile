import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/osbront_brand_header.dart';
import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/osbront_hero_header.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../shop/presentation/controllers/cart_controller.dart';

/// The blue header on the patient home and the guest home. Figma "03 Patient
/// home" and "03b Guest home": brand row with cart and notifications, a
/// search bar, then the greeting with a one-line prompt under it.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    required this.cart,
    required this.onCart,
    required this.onNotifications,
    required this.onSearch,
    required this.greeting,
    required this.subline,
    this.pictureUrl,
    super.key,
  });

  final CartController cart;
  final VoidCallback onCart;
  final VoidCallback onNotifications;
  final VoidCallback onSearch;
  final String greeting;
  final String subline;
  final String? pictureUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return OsbrontHeroHeader(
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const OsbrontBrandHeader(onDark: true),
                const Spacer(),
                ListenableBuilder(
                  listenable: cart,
                  builder: (context, _) => IconButton(
                    onPressed: onCart,
                    tooltip: 'Cart, ${cart.itemCount} items',
                    color: Colors.white,
                    icon: Badge(
                      isLabelVisible: cart.itemCount > 0,
                      label: Text('${cart.itemCount}'),
                      child: const Icon(Icons.shopping_bag_outlined),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onNotifications,
                  tooltip: 'Care updates',
                  color: Colors.white,
                  icon: const Icon(Icons.notifications_none_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Material(
              color: colors.surface,
              borderRadius: BorderRadius.circular(25),
              child: InkWell(
                onTap: onSearch,
                borderRadius: BorderRadius.circular(25),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  height: 50,
                  child: Row(
                    children: [
                      Icon(Icons.search, color: colors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Search medicines',
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OsbrontEntrance(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 23,
                    backgroundColor: Colors.white,
                    backgroundImage:
                        pictureUrl == null ? null : NetworkImage(pictureUrl!),
                    child: pictureUrl == null
                        ? Icon(Icons.person, color: colors.primary)
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greeting,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
