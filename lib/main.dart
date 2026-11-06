import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app/app.dart';
import 'core/config/api_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Fail at once on a build given an address it must not use.
  ApiConfig.baseUrl;
  const FlutterSecureStorage();
  runApp(const AegisApp());
}
