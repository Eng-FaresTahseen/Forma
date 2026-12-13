/// Switches for demo data.
///
/// Support tickets, admin tools, subscription requests and app-update checks
/// talk to the Spring Boot server (see `data/http_feature_repositories.dart`).
/// Demo data exists only for presentations:
///
///   * `--dart-define=FORMA_MOCK_BACKEND=true` -> in-memory mock data (a
///     "Preview data" banner says so)
///   * every other build (debug and release)   -> the real server
class FeatureFlags {
  FeatureFlags._();

  static const bool _forceMock = bool.fromEnvironment(
    'FORMA_MOCK_BACKEND',
    defaultValue: false,
  );

  /// True only when demo data was asked for explicitly.
  static bool get useMockBackend => _forceMock;

  /// Shows the Admin entry in More for the MOCK admin demo
  /// (`--dart-define=FORMA_MOCK_ADMIN=true`, and only with mock data on).
  ///
  /// Against the real server the entry appears when `GET /api/admin/me`
  /// accepts the user (`AdminRepository.isAdmin`). Real protection is the
  /// server's authorization on every admin endpoint; hiding a button is a
  /// convenience, never a security control.
  static const bool _mockAdmin = bool.fromEnvironment(
    'FORMA_MOCK_ADMIN',
    defaultValue: false,
  );
  static bool get showAdminEntry => _mockAdmin && useMockBackend;
}
