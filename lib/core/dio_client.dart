import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'api_config.dart';
import 'auth_service.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.readToken,
    required this.onUnauthorized,
  });

  final String? Function() readToken;
  final Future<void> Function() onUnauthorized;

  bool _isProtectedApiCall(RequestOptions options) {
    final path = options.uri.path;
    return path.startsWith('/api/') && path != '/api/auth/token';
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_isProtectedApiCall(options)) {
      final token = readToken();
      if (token != null && token.isNotEmpty) {
        if (isJwtExpired(token)) {
          unawaited(onUnauthorized());
          handler.reject(
            DioException(
              requestOptions: options,
              response: Response<dynamic>(
                requestOptions: options,
                statusCode: 401,
              ),
              type: DioExceptionType.badResponse,
              message: 'Session token expired.',
            ),
          );
          return;
        }
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (_isProtectedApiCall(err.requestOptions) && err.response?.statusCode == 401) {
      unawaited(onUnauthorized());
    }
    handler.next(err);
  }
}

final dioProvider = Provider<Dio>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider).replaceAll(RegExp(r'/+$'), '');
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {'Accept': 'application/json'},
    ),
  );

  dio.interceptors.add(
    AuthInterceptor(
      readToken: () => ref.read(authProvider).token,
      onUnauthorized: () => ref.read(authProvider.notifier).logout(),
    ),
  );

  return dio;
});
