/// One place that knows where the server is and how URLs are built:
///
///   {API_BASE_URL}/api/{feature}/{part}
///   e.g. https://example.com/api/workout/plan
///
/// The default is the deployed server. To test against a backend running on
/// your own computer, override it for that run only:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
/// (10.0.2.2 = the host machine, as seen from the Android emulator)
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://forma-ft.vercel.app',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// ApiConfig.url('auth', 'login') -> /api/auth/login
  static String url(String feature, [String part = '']) =>
      part.isEmpty ? '/api/$feature' : '/api/$feature/$part';
}
