import 'package:dio/dio.dart';
import 'models.dart';

String describeApiError(Object error) {
  if (error is! DioException) {
    return 'Something unexpected happened. Try again.';
  }

  final status = error.response?.statusCode;
  if (status == null ||
      error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout) {
    return 'Cannot reach the API. Make sure it is running on port 8080.';
  }
  if (status == 401) {
    return 'Your session expired. Sign in again.';
  }

  final data = error.response?.data;
  if (data is Map<String, dynamic>) {
    final problem = ProblemDetail.fromJson(data);
    if (problem.errors.isNotEmpty) {
      return problem.errors.values.join(' ');
    }
    if (problem.detail != null && problem.detail!.trim().isNotEmpty) {
      return problem.detail!;
    }
    if (problem.title != null && problem.title!.trim().isNotEmpty) {
      return problem.title!;
    }
  }

  return 'Request failed with status $status.';
}
