import 'package:flutter/material.dart';

import '../core/update/app_update.dart';
import 'app_navigator.dart';
import 'auth_gate.dart';
import 'presentation/widgets/demo_data_label.dart';
import 'theme/app_theme.dart';

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OSBRONT',
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // Light only: the device's dark mode setting is ignored on purpose.
      themeMode: ThemeMode.light,
      builder: (context, child) =>
          DemoDataLabel(child: child ?? const SizedBox.shrink()),
      home: UpdateGate(
        child: AuthGate(splashMinimum: const Duration(milliseconds: 1400)),
      ),
    );
  }
}
