import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class BarDatum {
  const BarDatum({required this.label, required this.value});

  final String label;
  final num value;
}

/// A compact animated bar chart with no dependencies. The last bar is drawn
/// in full colour and earlier bars are softer, so "today" stands out.
class MiniBarChart extends StatelessWidget {
  const MiniBarChart({
    required this.data,
    this.height = 120,
    this.color = AppTheme.osbrontBlue,
    this.semanticsLabel,
    super.key,
  });

  final List<BarDatum> data;
  final double height;
  final Color color;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);

    Widget chart(double progress) {
      return CustomPaint(
        size: Size.infinite,
        painter: _BarPainter(
          values: [for (final d in data) d.value.toDouble()],
          color: color,
          track: theme.colorScheme.onSurface.withValues(alpha: 0.06),
          progress: progress,
        ),
      );
    }

    return Semantics(
      label: semanticsLabel ?? 'Bar chart',
      child: ExcludeSemantics(
        child: Column(
          children: [
            SizedBox(
              height: height,
              width: double.infinity,
              child: reduce
                  ? chart(1)
                  : TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutCubic,
                      builder: (context, progress, _) => chart(progress),
                    ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final d in data)
                  Expanded(
                    child: Text(
                      d.label,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.values,
    required this.color,
    required this.track,
    required this.progress,
  });

  final List<double> values;
  final Color color;
  final Color track;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    var maxValue = 0.0;
    for (final v in values) {
      if (v > maxValue) maxValue = v;
    }

    final slot = size.width / values.length;
    final barWidth = slot * 0.56;
    const minBar = 4.0;

    for (var i = 0; i < values.length; i++) {
      final left = slot * i + (slot - barWidth) / 2;
      final radius = Radius.circular(barWidth / 2.5);

      // Faint full-height track behind every bar.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, 0, barWidth, size.height),
          radius,
        ),
        Paint()..color = track,
      );

      final ratio = maxValue <= 0 ? 0.0 : values[i] / maxValue;
      final target = ratio * size.height;
      final barHeight =
          (target < minBar && values[i] > 0 ? minBar : target) * progress;
      if (barHeight <= 0) continue;

      final isLast = i == values.length - 1;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, size.height - barHeight, barWidth, barHeight),
          radius,
        ),
        Paint()..color = isLast ? color : color.withValues(alpha: 0.45),
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.track != track ||
      old.values.length != values.length ||
      !_sameValues(old.values, values);

  static bool _sameValues(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
