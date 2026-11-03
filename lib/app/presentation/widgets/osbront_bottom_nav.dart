import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';

class AuthenticatedShellScope extends InheritedWidget {
  const AuthenticatedShellScope({required super.child, super.key});

  static bool isActive(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthenticatedShellScope>() != null;

  @override
  bool updateShouldNotify(AuthenticatedShellScope oldWidget) => false;
}

class OsbrontNavItem {
  const OsbrontNavItem({
    required this.icon,
    required this.label,
    this.selectedIcon,
    this.badge,
  });

  final IconData icon;
  final String label;

  /// Shown instead of [icon] while this item is selected (usually the filled
  /// version of the same icon).
  final IconData? selectedIcon;

  /// A small count bubble on the icon, for example orders waiting on you.
  /// Null or zero shows nothing.
  final int? badge;
}

/// The floating bottom bar: frosted glass over a soft aurora, with a gradient
/// "lens" that glides to the selected item.
///
/// - The glass is a real blur of what is behind it, a translucent white fill
///   and a thin gradient edge, with a faint blue glow underneath.
/// - Switching items slides the lens, bounces the icon, dims the others and
///   gives a light haptic tick.
/// - With the system "reduce motion" setting on, nothing animates.
class OsbrontBottomNav extends StatelessWidget {
  const OsbrontBottomNav({
    required this.items,
    required this.currentIndex,
    required this.onSelected,
    super.key,
  });

  final List<OsbrontNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  static const double barHeight = 66;
  static const double _radius = 28;
  static const Duration slide = Duration(milliseconds: 320);

  void _select(int index) {
    if (index == currentIndex) return;
    HapticFeedback.selectionClick();
    onSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    // Pages inside the shell do not draw a bar of their own.
    if (AuthenticatedShellScope.isActive(context)) return const SizedBox.shrink();

    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final duration = reduceMotion ? Duration.zero : slide;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: barHeight + 28,
        // Clipped to the bar's own strip so the colour never spills onto the
        // page above it.
        child: ClipRect(
          child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Soft colour behind the glass, so the blur has something to bend.
            const Positioned(left: 8, bottom: -50, child: _Orb(AppTheme.reachCyan, 120)),
            const Positioned(right: 4, bottom: -56, child: _Orb(AppTheme.osbrontBlue, 130)),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              height: barHeight,
              child: _Glass(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final inner = constraints.maxWidth - 12;
                    final width = inner / items.length;
                    return Padding(
                      padding: const EdgeInsets.all(6),
                      child: Stack(
                        children: [
                          AnimatedPositioned(
                            duration: duration,
                            curve: Curves.easeOutCubic,
                            left: width * currentIndex,
                            top: 0,
                            bottom: 0,
                            width: width,
                            child: const _Lens(),
                          ),
                          Row(
                            children: [
                              for (var i = 0; i < items.length; i++)
                                Expanded(
                                  child: _NavButton(
                                    item: items[i],
                                    selected: i == currentIndex,
                                    animate: !reduceMotion,
                                    onTap: () => _select(i),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb(this.color, this.size);

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.34), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

/// Frosted glass: blur, translucent fill, bright rim and a blue glow.
class _Glass extends StatelessWidget {
  const _Glass({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(OsbrontBottomNav._radius));

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppTheme.osbrontBlue.withValues(alpha: 0.20),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.80),
                  Colors.white.withValues(alpha: 0.50),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.85),
                width: 1.2,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The gradient highlight behind the selected item.
class _Lens extends StatelessWidget {
  const _Lens();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.osbrontBlue, AppTheme.reachCyan],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.reachCyan.withValues(alpha: 0.55),
            blurRadius: 18,
            spreadRadius: -2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.animate,
    required this.onTap,
  });

  final OsbrontNavItem item;
  final bool selected;
  final bool animate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = animate ? const Duration(milliseconds: 280) : Duration.zero;
    final color = selected ? Colors.white : AppTheme.deepNavy.withValues(alpha: 0.62);
    final count = item.badge ?? 0;

    return Semantics(
      button: true,
      selected: selected,
      label: count > 0 ? '${item.label}, $count waiting' : item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedScale(
                  scale: selected ? 1.16 : 1,
                  duration: animate ? const Duration(milliseconds: 420) : Duration.zero,
                  curve: Curves.easeOutBack,
                  child: Icon(
                    selected ? (item.selectedIcon ?? item.icon) : item.icon,
                    size: 22,
                    color: color,
                  ),
                ),
                if (count > 0)
                  Positioned(
                    right: -9,
                    top: -6,
                    child: _Badge(count: count, animate: animate),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: duration,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                letterSpacing: selected ? 0.2 : 0,
              ),
              child: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

/// A count bubble that pops when the number changes.
class _Badge extends StatelessWidget {
  const _Badge({required this.count, required this.animate});

  final int count;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : '$count';
    return AnimatedSwitcher(
      duration: animate ? const Duration(milliseconds: 260) : Duration.zero,
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
        child: child,
      ),
      child: Container(
        key: ValueKey(label),
        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.error,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}
