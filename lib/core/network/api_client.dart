import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../storage/secure_storage.dart';
import 'auth_interceptor.dart';

class ApiClient {
  ApiClient({Dio? client, SecureStorage? secureStorage})
      : dio = client ??
            Dio(
              BaseOptions(
                baseUrl: ApiConfig.baseUrl,
                connectTimeout: const Duration(seconds: 60),
                receiveTimeout: const Duration(seconds: 60),
                sendTimeout: const Duration(seconds: 60),
                headers: {
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    if (client == null) {
      dio.interceptors.add(
        AuthInterceptor(secureStorage ?? SecureStorage())..attach(dio),
      );
    }
  }

  final Dio dio;

  Future<bool> checkHealth() async {
    final response = await dio.get('/health');
    return response.statusCode == 200 &&
        response.data['status'] == 'healthy';
  }
}
