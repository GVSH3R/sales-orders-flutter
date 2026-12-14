class PageResponse<T> {
  const PageResponse({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  final List<T> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  factory PageResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromItemJson,
  ) {
    final rawContent = json['content'];
    final items = rawContent is List
        ? rawContent
            .whereType<Map<String, dynamic>>()
            .map(fromItemJson)
            .toList(growable: false)
        : <T>[];
    return PageResponse<T>(
      content: items,
      page: (json['page'] as num?)?.toInt() ?? 0,
      size: (json['size'] as num?)?.toInt() ?? items.length,
      totalElements: (json['totalElements'] as num?)?.toInt() ?? items.length,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
    );
  }
}

class TokenResponse {
  const TokenResponse({
    required this.tokenType,
    required this.accessToken,
    required this.expiresInSeconds,
  });

  final String tokenType;
  final String accessToken;
  final int expiresInSeconds;

  factory TokenResponse.fromJson(Map<String, dynamic> json) {
    return TokenResponse(
      tokenType: (json['tokenType'] as String?) ?? 'Bearer',
      accessToken: (json['accessToken'] as String?) ?? '',
      expiresInSeconds: (json['expiresInSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}

class ProblemDetail {
  const ProblemDetail({
    this.title,
    this.detail,
    this.status,
    this.errors = const {},
  });

  final String? title;
  final String? detail;
  final int? status;
  final Map<String, String> errors;

  factory ProblemDetail.fromJson(Map<String, dynamic> json) {
    final rawErrors = json['errors'];
    final parsedErrors = <String, String>{};
    if (rawErrors is Map) {
      for (final entry in rawErrors.entries) {
        if (entry.key is String && entry.value != null) {
          parsedErrors[entry.key as String] = entry.value.toString();
        }
      }
    }
    return ProblemDetail(
      title: json['title'] as String?,
      detail: json['detail'] as String?,
      status: (json['status'] as num?)?.toInt(),
      errors: parsedErrors,
    );
  }
}
