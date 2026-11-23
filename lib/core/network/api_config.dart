/// One place that knows where the server is and how URLs are built:
///
///   {API_BASE_URL}/api/{feature}/{part}
///   e.g. https://example.com/api/workout/plan
///
/// Set the server per build, never in code:
///   flutter run --dart-define=API_BASE_URL=https://api.example.com
/// The default only works for the Android emulator talking to a backend on
/// the same computer (10.0.2.2 = the host machine).
class ApiConfig {
  ApiConfig._();

  static const String baseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'https://forma-ft.vercel.app');

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// ApiConfig.url('auth', 'login') -> /api/auth/login
  static String url(String feature, [String part = '']) =>
      part.isEmpty ? '/api/$feature' : '/api/$feature/$part';
}
