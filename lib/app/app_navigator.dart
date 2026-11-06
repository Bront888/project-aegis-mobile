import 'package:flutter/widgets.dart';

/// The app's root navigator, for the few services that must show a sheet but
/// are built without a [BuildContext] (for example the file chooser).
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
