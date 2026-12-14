import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sales_orders_flutter/core/dio_client.dart';

String _makeJwt(Map<String, Object?> payload) {
  String encode(Map<String, Object?> obj) =>
      base64Url.encode(utf8.encode(jsonEncode(obj))).replaceAll('=', '');
  return '${encode({'alg': 'HS256', 'typ': 'JWT'})}.${encode(payload)}.sig';
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.onFetch);

  final ResponseBody Function(RequestOptions options) onFetch;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('AuthInterceptor', () {
    test('attaches Bearer token to protected API routes', () async {
      final adapter = _StubAdapter((_) => ResponseBody.fromString('[]', 200));
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
        ..httpClientAdapter = adapter
        ..interceptors.add(
          AuthInterceptor(readToken: () => 'jwt-abc', onUnauthorized: () async {}),
        );

      await dio.get<String>('/api/items');
      expect(adapter.lastRequest?.headers['Authorization'], 'Bearer jwt-abc');
    });

    test('does not attach Bearer token to /api/auth/token even with query params', () async {
      final adapter = _StubAdapter((_) => ResponseBody.fromString('{}', 200));
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
        ..httpClientAdapter = adapter
        ..interceptors.add(
          AuthInterceptor(readToken: () => 'jwt-abc', onUnauthorized: () async {}),
        );

      await dio.post<String>('/api/auth/token', queryParameters: {'source': 'mobile'});
      expect(adapter.lastRequest?.headers.containsKey('Authorization'), isFalse);
    });

    test('triggers onUnauthorized when a protected API call returns 401', () async {
      var loggedOut = false;
      final adapter = _StubAdapter((_) => ResponseBody.fromString('{"title":"Unauthorized"}', 401));
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
        ..httpClientAdapter = adapter
        ..interceptors.add(
          AuthInterceptor(
            readToken: () => 'jwt-abc',
            onUnauthorized: () async {
              loggedOut = true;
            },
          ),
        );

      await expectLater(dio.get<String>('/api/orders'), throwsA(isA<DioException>()));
      expect(loggedOut, isTrue);
    });

    test('rejects expired JWT locally before hitting the network and logs out', () async {
      var loggedOut = false;
      var networkCalled = false;
      final adapter = _StubAdapter((_) {
        networkCalled = true;
        return ResponseBody.fromString('[]', 200);
      });
      final expiredJwt = _makeJwt({'exp': 1});
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
        ..httpClientAdapter = adapter
        ..interceptors.add(
          AuthInterceptor(
            readToken: () => expiredJwt,
            onUnauthorized: () async {
              loggedOut = true;
            },
          ),
        );

      await expectLater(
        dio.get<String>('/api/orders'),
        throwsA(
          isA<DioException>().having((e) => e.response?.statusCode, 'statusCode', 401),
        ),
      );
      expect(networkCalled, isFalse);
      expect(loggedOut, isTrue);
    });
  });
}
