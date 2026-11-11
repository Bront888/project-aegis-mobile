import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../network/api_client.dart';

/// True when [current] is older than [minimum] (both "1.2.3"; any build
/// suffix after "+" is ignored; missing parts count as 0).
bool isOlder(String current, String minimum) {
  List<int> parts(String v) => v
      .split('+')
      .first
      .split('.')
      .map((p) => int.tryParse(p.trim()) ?? 0)
      .toList();
  final a = parts(current), b = parts(minimum);
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x < y;
  }
  return false;
}

/// The lowest app version the server still supports, per platform.
abstract class MinVersionSource {
  /// Null when unknown: the app then never blocks (fail open).
  Future<String?> minimumFor(String platform);
}

/// `GET /app/min-version` -> `{"android": "1.0.0", "ios": "1.0.0"}`.
/// Proposed contract: until the backend serves it, every call fails and the
/// app simply carries on.
class ApiMinVersionSource implements MinVersionSource {
  ApiMinVersionSource(this._api);
  final ApiClient _api;

  @override
  Future<String?> minimumFor(String platform) async {
    try {
      final r = await _api.dio.get<Object?>('/app/min-version');
      final v = r.data is Map ? (r.data as Map)[platform] : null;
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    } catch (_) {
      return null;
    }
  }
}

/// Android only: downloads a Play Store update quietly in the background
/// and installs it on the next start (flexible update). Does nothing on
/// other platforms or for builds not installed from Google Play.
Future<void> runQuietAndroidUpdate() async {
  if (kIsWeb || !Platform.isAndroid) return;
  try {
    final info = await InAppUpdate.checkForUpdate();
    if (info.installStatus == InstallStatus.downloaded) {
      await InAppUpdate.completeFlexibleUpdate();
    } else if (info.updateAvailability == UpdateAvailability.updateAvailable &&
        info.flexibleUpdateAllowed) {
      await InAppUpdate.startFlexibleUpdate();
    }
  } catch (_) {
    // Not from Play, offline, or refused: try again next start.
  }
}

/// Shows [child], unless the installed version is below the server's
/// minimum: then a single "Update to continue" screen.
class UpdateGate extends StatefulWidget {
  const UpdateGate({
    required this.child,
    this.source,
    this.currentVersion,
    this.platform,
    this.storeUrl,
    super.key,
  });

  final Widget child;
  final MinVersionSource? source;

  /// For tests; defaults to the installed version.
  final Future<String> Function()? currentVersion;
  final String? platform;

  /// Where "Update" goes. Defaults to the Play listing on Android and to
  /// `--dart-define=OSBRONT_APP_STORE_URL` on iOS.
  final Uri? storeUrl;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> {
  bool _blocked = false;
  Uri? _store;

  String get _platform =>
      widget.platform ??
      (kIsWeb ? 'web' : (Platform.isIOS ? 'ios' : 'android'));

  @override
  void initState() {
    super.initState();
    _check();
    if (widget.source == null) runQuietAndroidUpdate();
  }

  Future<void> _check() async {
    try {
      final source = widget.source ?? ApiMinVersionSource(ApiClient());
      final minimum = await source.minimumFor(_platform);
      if (minimum == null) return;
      String current;
      Uri? store = widget.storeUrl;
      if (widget.currentVersion != null) {
        current = await widget.currentVersion!();
      } else {
        final info = await PackageInfo.fromPlatform();
        current = info.version;
        store ??= _platform == 'android'
            ? Uri.parse(
                'https://play.google.com/store/apps/details?id=${info.packageName}',
              )
            : Uri.tryParse(
                const String.fromEnvironment('OSBRONT_APP_STORE_URL'),
              );
      }
      if (mounted && isOlder(current, minimum)) {
        setState(() {
          _blocked = true;
          _store = store;
        });
      }
    } catch (_) {
      // Never lock someone out because the check itself failed.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_blocked) return widget.child;
    final theme = Theme.of(context);
    final store = _store;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.system_update_rounded,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Update to continue',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'This version of OSBRONT is no longer supported. '
                  'Please install the latest version.',
                  textAlign: TextAlign.center,
                ),
                if (store != null && store.scheme == 'https') ...[
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () =>
                        launchUrl(store, mode: LaunchMode.externalApplication),
                    child: const Text('Update'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
