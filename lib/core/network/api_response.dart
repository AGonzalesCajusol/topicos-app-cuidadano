class ApiResponse<T> {
  const ApiResponse({this.success, this.message, this.data, this.errors = const <String, dynamic>{}, this.raw = const <String, dynamic>{}});

  final bool? success;
  final String? message;
  final T? data;
  final Map<String, dynamic> errors;
  final Map<String, dynamic> raw;

  factory ApiResponse.fromJson(Map<String, dynamic> json, {T Function(Object?)? parseData}) {
    return ApiResponse<T>(
      success: json['success'] as bool?,
      message: json['message'] as String?,
      data: json.containsKey('data') ? parseData?.call(json['data']) ?? json['data'] as T? : null,
      errors: _map(json['errors']),
      raw: json,
    );
  }
}

class PaginatedResponse<T> {
  const PaginatedResponse({required this.data, this.meta = const <String, dynamic>{}, this.links = const <String, dynamic>{}});

  final List<T> data;
  final Map<String, dynamic> meta;
  final Map<String, dynamic> links;

  factory PaginatedResponse.fromJson(Map<String, dynamic> json, {T Function(Object?)? parseItem}) {
    final items = json['data'] is List ? json['data'] as List : const <Object?>[];
    return PaginatedResponse<T>(
      data: items.map((item) => parseItem?.call(item) ?? item as T).toList(growable: false),
      meta: _map(json['meta']),
      links: _map(json['links']),
    );
  }
}

Map<String, dynamic> _map(Object? value) => value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
