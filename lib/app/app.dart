import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import 'theme/app_theme.dart';

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OSBRONT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: FutureBuilder<bool>(
        future: ApiClient().checkHealth(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          return Scaffold(
            body: Center(
              child: Text(
                snapshot.data == true
                    ? 'API CONNECTED'
                    : 'API CONNECTION FAILED',
              ),
            ),
          );
        },
      ),
    );
  }
}
