import 'package:dio/dio.dart';
import 'api_config.dart';
import 'auth_token_store.dart';

class DioClient {
  static Dio build() {
    final d = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
    ));
    // LogInterceptor disabled for production
    // d.interceptors.add(LogInterceptor(
    //   request: true, requestHeader: false, requestBody: true,
    //   responseHeader: false, responseBody: true, error: true
    // ));

    d.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final t = AuthTokenStore.token;
        if (t != null && t.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $t';
        }
        handler.next(options);
      },
      onError: (e, handler) {
        if (e.response?.statusCode == 401) {
          final cb = AuthTokenStore.onUnauthorized;
          if (cb != null) cb();
        }
        handler.next(e);
      },
    ));
    return d;
  }
}
