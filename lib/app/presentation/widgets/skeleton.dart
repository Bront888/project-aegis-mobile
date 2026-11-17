import 'package:flutter/material.dart';

import '../../theme/app_tokens.dart';

/// Skeleton loading system. Use these instead of a spinner whenever a whole
/// screen, list or panel is waiting for data.
///
/// Wrap placeholder shapes ([SkeletonBox], [SkeletonLine], [SkeletonCircle]) in
/// one [SkeletonShimmer]. The presets ([SkeletonList], [SkeletonDetail],
/// [SkeletonHome]) already do that.
class SkeletonShimmer extends StatefulWidget {
  const SkeletonShimmer({required this.child, super.key});

  final Widget child;

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the system "reduce motion" setting: show a still placeholder.
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _controller.stop();
      _started = false;
    } else if (!_started) {
      // A bounded number of sweeps (about 40 s): a load that never answers
      // leaves a still placeholder instead of animating forever.
      _controller.repeat(count: 30);
      _started = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final base = Color.alphaBlend(
      colors.onSurface.withValues(alpha: 0.08),
      colors.surface,
    );
    final highlight = Color.alphaBlend(
      colors.onSurface.withValues(alpha: 0.02),
      colors.surface,
    );

    return Semantics(
      label: 'Loading',
      container: true,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          child: widget.child,
          builder: (context, child) {
            return ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) {
                return LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [base, highlight, base],
                  stops: const [0.3, 0.5, 0.7],
                  transform: _SlideGradient(-1 + 2 * _controller.value),
                ).createShader(bounds);
              },
              child: child,
            );
          },
        ),
      ),
    );
  }
}

class _SlideGradient extends GradientTransform {
  const _SlideGradient(this.percent);

  final double percent;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * percent, 0, 0);
  }
}

/// A rounded placeholder rectangle.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    this.width,
    this.height = 16,
    this.radius = AppRadius.sm,
    super.key,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        // The shimmer paints over this, only its shape matters.
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A placeholder line of text. [widthFactor] is a fraction of the available
/// width, so lines of different lengths look natural.
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({this.widthFactor = 1, this.height = 12, super.key});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: SkeletonBox(height: height, radius: 6),
    );
  }
}

/// A placeholder avatar or icon circle.
class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({this.size = 44, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
    );
  }
}

/// One list row: avatar, two lines of text and a trailing chip.
class SkeletonListRow extends StatelessWidget {
  const SkeletonListRow({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: const Row(
        children: [
          SkeletonCircle(),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLine(widthFactor: 0.7, height: 14),
                SizedBox(height: AppSpacing.sm),
                SkeletonLine(widthFactor: 0.45),
              ],
            ),
          ),
          SizedBox(width: AppSpacing.md),
          SkeletonBox(width: 56, height: 24, radius: 12),
        ],
      ),
    );
  }
}

/// Placeholder for a scrolling list of cards.
class SkeletonList extends StatelessWidget {
  const SkeletonList({
    this.itemCount = 6,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    super.key,
  });

  final int itemCount;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (_, _) => const SkeletonListRow(),
      ),
    );
  }
}

/// Non-scrolling stack of placeholder rows, safe inside slivers, cards and
/// other places where a [ListView] would have unbounded height.
class SkeletonRows extends StatelessWidget {
  const SkeletonRows({this.count = 3, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: Column(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            const SkeletonListRow(),
          ],
        ],
      ),
    );
  }
}

/// Placeholder for a detail page: a header block, a few lines, two panels.
class SkeletonDetail extends StatelessWidget {
  const SkeletonDetail({
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    super.key,
  });

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SkeletonBox(height: 110, radius: AppRadius.md),
            SizedBox(height: AppSpacing.xl),
            SkeletonLine(widthFactor: 0.5, height: 16),
            SizedBox(height: AppSpacing.md),
            SkeletonLine(),
            SizedBox(height: AppSpacing.sm),
            SkeletonLine(widthFactor: 0.9),
            SizedBox(height: AppSpacing.sm),
            SkeletonLine(widthFactor: 0.6),
            SizedBox(height: AppSpacing.xl),
            SkeletonBox(height: 90, radius: AppRadius.md),
            SizedBox(height: AppSpacing.md),
            SkeletonBox(height: 90, radius: AppRadius.md),
          ],
        ),
      ),
    );
  }
}

/// Placeholder for a role home screen: greeting, a stat row and a list.
class SkeletonHome extends StatelessWidget {
  const SkeletonHome({
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    super.key,
  });

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SkeletonBox(height: 140, radius: AppRadius.lg),
            SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(child: SkeletonBox(height: 84, radius: AppRadius.md)),
                SizedBox(width: AppSpacing.md),
                Expanded(child: SkeletonBox(height: 84, radius: AppRadius.md)),
              ],
            ),
            SizedBox(height: AppSpacing.xl),
            SkeletonListRow(),
            SizedBox(height: AppSpacing.md),
            SkeletonListRow(),
            SizedBox(height: AppSpacing.md),
            SkeletonListRow(),
          ],
        ),
      ),
    );
  }
}
