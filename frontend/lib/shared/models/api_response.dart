/// Standard API envelope returned by the Nikkoo Curtains backend.
class ApiResponse<T> {
  const ApiResponse({
    required this.data,
    this.meta,
  });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromDataJson,
  ) {
    final rawData = json['data'];
    if (rawData is! Map<String, dynamic>) {
      throw const FormatException('Expected object in ApiResponse.data');
    }

    final rawMeta = json['meta'];
    return ApiResponse<T>(
      data: fromDataJson(rawData),
      meta: rawMeta is Map<String, dynamic> ? rawMeta : null,
    );
  }

  final T data;
  final Map<String, dynamic>? meta;
}
