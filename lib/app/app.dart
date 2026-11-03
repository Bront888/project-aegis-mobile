import 'package:flutter/material.dart';

import 'auth_gate.dart';
import 'theme/app_theme.dart';

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OSBRONT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // Light only: the device's dark mode setting is ignored on purpose.
      themeMode: ThemeMode.light,
      home: AuthGate(),
    );
  }
}
