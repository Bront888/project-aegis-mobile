import 'package:flutter/material.dart';
import 'theme/app_theme.dart';

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OSBRONT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const Scaffold(
        body: Center(
          child: Text('OSBRONT'),
        ),
      ),
    );
  }
}
