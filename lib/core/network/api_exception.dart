import 'package:dio/dio.dart';

/// Every failed request becomes one of these, so screens only ever show
/// [message] and never see Dio internals.
class ApiException implements Exception {
  final int? statusCode;
  final String message;

  /// Per-field messages when the server validates a body: {"email": "..."}.
  final Map<String, String> fieldErrors;

  /// True when the server could not be reached at all.
  final bool isNetwork;

  const ApiException(this.message,
      {this.statusCode, this.fieldErrors = const {}, this.isNetwork = false});

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;

  factory ApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const ApiException(
            'Cannot reach the server. Check your connection and try again.',
            isNetwork: true);
      default:
        break;
    }

    final code = e.response?.statusCode;
    final data = e.response?.data;
    String? message;
    final fields = <String, String>{};

    if (data is Map) {
      final m = data['message'] ?? data['error'] ?? data['detail'];
      if (m is String && m.trim().isNotEmpty) message = m;
      final errors = data['errors'];
      if (errors is Map) {
        errors.forEach((k, v) => fields['$k'] = '$v');
      }
    }

    message ??= switch (code) {
      400 || 422 => 'Please check the information and try again.',
      401 => 'Please log in again.',
      403 => 'You are not allowed to do that.',
      404 => 'We could not find that.',
      409 => 'That already exists.',
      429 => 'Too many attempts. Please wait a moment.',
      != null && >= 500 => 'The server had a problem. Please try again.',
      _ => 'Something went wrong. Please try again.',
    };

    return ApiException(message, statusCode: code, fieldErrors: fields);
  }
}

/// For features that cannot work without internet (AI coach, Gym Crew).
extension OnlineOnly<T> on Future<T> {
  /// Turns "cannot reach the server" into a clear message naming [feature].
  Future<T> onlineOnly(String feature) async {
    try {
      return await this;
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      throw ApiException(
          '$feature needs an internet connection. Connect and try again.',
          isNetwork: true);
    }
  }
}
