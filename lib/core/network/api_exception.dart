import '../l10n/app_locale.dart';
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

  /// The server's stable machine-readable code, e.g. `EMAIL_NOT_VERIFIED`.
  final String? code;

  /// From the `Retry-After` header (sent with some 429 answers).
  final int? retryAfterSeconds;

  static const emailNotVerified = 'EMAIL_NOT_VERIFIED';

  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
    this.isNetwork = false,
    this.code,
    this.retryAfterSeconds,
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isPaymentRequired => statusCode == 402;
  bool get isForbidden => statusCode == 403;
  bool get isTooManyRequests => statusCode == 429;

  @override
  String toString() => message;

  factory ApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return ApiException(
          'Cannot reach the server. Check your connection and try again.'.tr,
          isNetwork: true,
        );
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

    // Never show a stack trace, an exception class name or an HTML error page.
    if (message != null && looksTechnical(message)) message = null;

    message ??= fallbackMessageFor(code);

    final serverCode = data is Map ? data['code'] : null;

    return ApiException(
      message,
      statusCode: code,
      fieldErrors: fields,
      code: serverCode is String ? serverCode : null,
      retryAfterSeconds: int.tryParse(
        e.response?.headers.value('retry-after') ?? '',
      ),
    );
  }
}

/// The friendly sentence for an HTTP status when the server gave none (or gave
/// something that is not meant for people).
String fallbackMessageFor(int? code) => switch (code) {
  400 || 422 => 'Please check the information and try again.'.tr,
  401 => 'Please log in again.'.tr,
  402 => 'This feature needs the paid plan.'.tr,
  403 => 'You are not allowed to do that.'.tr,
  404 => 'We could not find that.'.tr,
  409 => 'That already exists.'.tr,
  429 => 'Too many attempts. Please wait a moment.'.tr,
  != null && >= 500 => 'The server had a problem. Please try again.'.tr,
  _ => 'Something went wrong. Please try again.'.tr,
};

final _technical = <RegExp>[
  RegExp(
    r'\b[a-z]+(\.[a-z0-9_]+){2,}[A-Z]\w*',
  ), // java.lang.NullPointerException
  RegExp(r'Exception|Traceback|StackTrace|stack trace', caseSensitive: true),
  RegExp(r'\bat [\w.$]+\([\w.]+:\d+\)'), // "at com.x.Y.method(Y.java:42)"
  RegExp(
    r'org\.springframework|org\.hibernate|jakarta\.|javax\.|com\.fasterxml',
  ),
  RegExp(
    r'\b(SQL|JDBC|PSQL|constraint|could not execute|DataIntegrity)\w*',
    caseSensitive: false,
  ),
  RegExp(r'<\s*(html|!doctype|body|pre)\b', caseSensitive: false),
  RegExp(
    r'Internal Server Error|Bad Gateway|Service Unavailable|Gateway Time-?out',
    caseSensitive: false,
  ),
];

/// True when a server message looks like an internal error that must not be
/// shown to a user: exception names, stack frames, SQL, HTML, raw JSON dumps,
/// or an unreasonably long text.
bool looksTechnical(String message) {
  final m = message.trim();
  if (m.length > 240) return true;
  if (m.startsWith('{') || m.startsWith('[')) return true;
  for (final r in _technical) {
    if (r.hasMatch(m)) return true;
  }
  return false;
}

/// One call for any `catch`: the text a screen may show for [error].
/// [ApiException]s already carry a safe sentence. Anything else (a bug, a
/// parsing problem, a platform error) becomes [fallback]: its details go to
/// the debug console, never to the user.
String friendlyError(
  Object error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  if (error is ApiException) {
    if (error.isUnauthorized) {
      return 'Your session has expired. Please log in again.'.tr;
    }
    if (error is FeatureUnavailableException) {
      return l10n(error.message, 'ميزة ${error.feature.tr} غير متاحة بعد.');
    }
    return error.message.tr;
  }
  assert(() {
    // ignore: avoid_print
    print('[friendlyError] ${error.runtimeType}');
    return true;
  }());
  return fallback.tr;
}

/// The feature has no server endpoint yet (see `FeatureFlags`). Screens show a
/// calm "not available yet" state for it instead of an error with Retry.
class FeatureUnavailableException extends ApiException {
  final String feature;
  const FeatureUnavailableException(this.feature)
    : super('$feature is not available yet.', statusCode: 501);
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
        l10n('$feature needs an internet connection. Connect and try again.', '${feature.tr} تتطلب اتصالًا بالإنترنت. اتصل وحاول مرة أخرى.'),
        isNetwork: true,
      );
    }
  }
}
