import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'config.dart';
import 'auth_token_store.dart';
import 'dart:html' as html show window;

class DioClient {
  static Dio build() {
    final d = Dio(BaseOptions(
      baseUrl: Config.baseUrl,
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
        // Get token from localStorage for web or AuthTokenStore as fallback
        String? t = AuthTokenStore.token;
        if (kIsWeb && (t == null || t.isEmpty)) {
          t = html.window.localStorage['auth_token'];
          AuthTokenStore.token = t; // Sync with store
        }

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
