/// One place that knows where the server is and how URLs are built:
///
///   {API_BASE_URL}/api/{feature}/{part}
///   e.g. https://example.com/api/workout/plan
///
/// The domain comes from the `.env` file in the project root (API_BASE_URL),
/// which Flutter reads at build time:
///
///   flutter run --dart-define-from-file=.env
///   flutter build apk --dart-define-from-file=.env
///
/// To change the domain, edit `.env` and run again. No code changes needed.
/// If nothing is passed, the fallback below is used.
/// (Android emulator talking to your own computer: http://10.0.2.2:8080)
class ApiConfig {
  ApiConfig._();

  static const String _raw = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://formabackend.vercel.app',
  );

  /// The domain without a trailing "/", so "https://x.com/" and
  /// "https://x.com" both work.
  static final String baseUrl = _raw.trim().endsWith('/')
      ? _raw.trim().substring(0, _raw.trim().length - 1)
      : _raw.trim();

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// ApiConfig.url('auth', 'login') -> /api/auth/login
  static String url(String feature, [String part = '']) =>
      part.isEmpty ? '/api/$feature' : '/api/$feature/$part';
}
