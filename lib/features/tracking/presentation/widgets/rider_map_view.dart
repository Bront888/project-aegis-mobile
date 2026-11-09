import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../../../core/config/app_flags.dart';

/// The attribution OpenStreetMap's licence requires on every map.
const String mapAttribution = '© OpenStreetMap contributors';

/// Where the rider is, on a map (contract update #9, B).
///
/// OSBRONT hosts its own OpenStreetMap file; the style URL comes only from
/// `--dart-define=OSBRONT_MAP_STYLE_URL=https://...` and never from source
/// control. There is no API key. With no https style URL this shows a
/// placeholder. The map never shows the viewer's own location: it shows one
/// marker, the rider.
class RiderMapView extends StatelessWidget {
  const RiderMapView({
    required this.lat,
    required this.lng,
    this.height = 180,
    this.styleUrl = AppFlags.mapStyleUrl,
    @visibleForTesting this.mapBuilder,
    super.key,
  });

  final double lat;
  final double lng;
  final double height;
  final String styleUrl;

  /// Replaces the native map in widget tests, which cannot host it.
  final Widget Function(String styleUrl, LatLng rider)? mapBuilder;

  /// Only an https style with a host is ever loaded.
  static bool isUsableStyle(String url) {
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    if (!isUsableStyle(styleUrl)) return _MapPlaceholder(height: height);

    final rider = LatLng(lat, lng);
    return Semantics(
      label: 'Map showing where the rider is.',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(
            children: [
              Positioned.fill(
                child:
                    mapBuilder?.call(styleUrl.trim(), rider) ??
                    _LiveRiderMap(styleUrl: styleUrl.trim(), rider: rider),
              ),
              const Positioned(right: 6, bottom: 4, child: _Attribution()),
            ],
          ),
        ),
      ),
    );
  }
}

/// The MapLibre settings, kept in one place so they can be checked: no own
/// location layer, no compass, no rotation or tilt.
@visibleForTesting
MapLibreMap buildRiderMap({
  required String styleUrl,
  required LatLng rider,
  MapCreatedCallback? onMapCreated,
  OnStyleLoadedCallback? onStyleLoaded,
}) => MapLibreMap(
  styleString: styleUrl,
  initialCameraPosition: CameraPosition(target: rider, zoom: 15),
  onMapCreated: onMapCreated,
  onStyleLoadedCallback: onStyleLoaded,
  myLocationEnabled: false,
  compassEnabled: false,
  rotateGesturesEnabled: false,
  tiltGesturesEnabled: false,
  // The Flutter overlay shows the attribution text at all times.
  attributionButtonPosition: AttributionButtonPosition.topRight,
);

class _LiveRiderMap extends StatefulWidget {
  const _LiveRiderMap({required this.styleUrl, required this.rider});

  final String styleUrl;
  final LatLng rider;

  @override
  State<_LiveRiderMap> createState() => _LiveRiderMapState();
}

class _LiveRiderMapState extends State<_LiveRiderMap> {
  MapLibreMapController? _map;
  Circle? _marker;

  Future<void> _placeMarker() async {
    final map = _map;
    if (map == null) return;
    final options = CircleOptions(
      geometry: widget.rider,
      circleRadius: 8,
      circleColor: '#0B63F6',
      circleStrokeColor: '#FFFFFF',
      circleStrokeWidth: 3,
    );
    final marker = _marker;
    if (marker == null) {
      _marker = await map.addCircle(options);
    } else {
      await map.updateCircle(marker, options);
    }
  }

  @override
  void didUpdateWidget(_LiveRiderMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rider != widget.rider) {
      _placeMarker();
      _map?.animateCamera(CameraUpdate.newLatLng(widget.rider));
    }
  }

  @override
  Widget build(BuildContext context) => buildRiderMap(
    styleUrl: widget.styleUrl,
    rider: widget.rider,
    onMapCreated: (map) => _map = map,
    onStyleLoaded: _placeMarker,
  );
}

class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        child: Text(
          mapAttribution,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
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
                  Text(
                    'Live map coming soon',
                    style: theme.textTheme.bodyMedium,
                  ),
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
