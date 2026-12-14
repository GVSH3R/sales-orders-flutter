import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sales_orders_flutter/core/api_error.dart';

DioException _dioError({int? status, Object? data, DioExceptionType type = DioExceptionType.badResponse}) {
  final request = RequestOptions(path: '/api/orders');
  return DioException(
    requestOptions: request,
    type: type,
    response: status == null ? null : Response(requestOptions: request, statusCode: status, data: data),
  );
}

void main() {
  group('describeApiError', () {
    test('handles unexpected non-Dio errors', () {
      expect(describeApiError(Exception('boom')), 'Something unexpected happened. Try again.');
    });

    test('handles connection errors', () {
      expect(
        describeApiError(_dioError(type: DioExceptionType.connectionError)),
        contains('Cannot reach the API'),
      );
    });

    test('handles 401 unauthorized', () {
      expect(describeApiError(_dioError(status: 401)), 'Your session expired. Sign in again.');
    });

    test('extracts field errors and detail from RFC 9457 ProblemDetail', () {
      final fieldErr = _dioError(
        status: 400,
        data: {'title': 'Bad Request', 'errors': {'customerName': 'must not be blank'}},
      );
      expect(describeApiError(fieldErr), 'must not be blank');

      final detailErr = _dioError(
        status: 409,
        data: {'title': 'Conflict', 'detail': 'Item was modified concurrently.'},
      );
      expect(describeApiError(detailErr), 'Item was modified concurrently.');
    });
  });
}
