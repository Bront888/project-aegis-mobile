import 'package:flutter/material.dart';


/// The attribution OpenStreetMap's licence requires on every map.
const String mapAttribution = '© OpenStreetMap contributors';

/// Where the rider is, on a map (contract update #9, B).
///
/// OSBRONT hosts its own OpenStreetMap file and the style URL comes from
/// `--dart-define=OSBRONT_MAP_STYLE_URL=https://...`. Until the backend marks
/// tracking LIVE and that URL exists, this shows a placeholder. The real
/// MapLibre view (package `maplibre_gl`) replaces [_MapPlaceholder] later;
/// callers do not change.
class RiderMapView extends StatelessWidget {
  const RiderMapView({
    required this.lat,
    required this.lng,
    this.height = 180,
    super.key,
  });

  final double lat;
  final double lng;
  final double height;

  @override
  Widget build(BuildContext context) {
    return _MapPlaceholder(height: height);
  }
}

class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      label: 'Map placeholder. Live map coming soon.',
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.primary.withValues(alpha: 0.2)),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.map_outlined, size: 32, color: colors.primary),
                  const SizedBox(height: 6),
                  Text('Live map coming soon', style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            Positioned(
              right: 8,
              bottom: 6,
              child: Text(
                mapAttribution,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
