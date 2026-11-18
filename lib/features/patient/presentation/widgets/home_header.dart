import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/presentation/greeting.dart';
import '../../../../app/presentation/widgets/osbront_brand_header.dart';
import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/osbront_hero_header.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../shop/presentation/controllers/cart_controller.dart';

/// The blue header on the patient home and the guest home. Figma "03 Patient
/// home" and "03b Guest home": brand row with cart and notifications, a
/// search bar, then the greeting with a one-line prompt under it.
class HomeHeader extends StatefulWidget {
  const HomeHeader({
    required this.cart,
    required this.onCart,
    required this.onNotifications,
    required this.onSearch,
    required this.name,
    required this.subline,
    this.clock = DateTime.now,
    this.pictureUrl,
    super.key,
  });

  final CartController cart;
  final VoidCallback onCart;
  final VoidCallback onNotifications;
  final VoidCallback onSearch;

  /// First name, or "Guest". The greeting in front of it follows the time.
  final String name;
  final String subline;
  final DateTime Function() clock;
  final String? pictureUrl;

  @override
  State<HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends State<HomeHeader> with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  /// A screen left open past noon must not keep saying "Good morning".
  void _schedule() {
    _timer?.cancel();
    final now = widget.clock();
    final next = [12, 17, 24]
        .map((h) => DateTime(now.year, now.month, now.day, h))
        .firstWhere((t) => t.isAfter(now));
    _timer = Timer(next.difference(now) + const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() {});
      _schedule();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
      _schedule();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = widget.cart;
    final onCart = widget.onCart;
    final onNotifications = widget.onNotifications;
    final onSearch = widget.onSearch;
    final greeting = '${timeOfDayGreeting(widget.clock())}, ${widget.name}';
    final subline = widget.subline;
    final pictureUrl = widget.pictureUrl;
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
                    backgroundImage: pictureUrl == null
                        ? null
                        : NetworkImage(pictureUrl),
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

/// Keeps the phone's clock and battery readable on the home screens: white
/// icons over the blue header, and a solid navy strip behind them so the page
/// never scrolls up underneath and hides them.
class HomeStatusBarScope extends StatelessWidget {
  const HomeStatusBarScope({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Stack(
        children: [
          Positioned.fill(child: child),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top,
            child: const ColoredBox(color: AppTheme.deepNavy),
          ),
        ],
      ),
    );
  }
}
