import 'package:flutter/foundation.dart';

/// Switches for features whose Spring Boot endpoints are not ready yet.
///
/// Support tickets, admin tools, subscription requests and app-update checks
/// have no API contract on the server yet (see lib/docs/BACKEND_CONTRACT_NEEDED.md).
/// Until they do, the app uses clearly separated MOCK repositories, and only
/// where it is safe:
///
///   * debug builds                      -> mock data (a banner says so)
///   * release builds                    -> NO fake data: the screens show a
///                                          calm "not available yet" state
///   * `--dart-define=FORMA_MOCK_BACKEND=true` -> force mock data (demos)
///
/// When a real endpoint exists, write an Http repository for it and change the
/// one line in `data/feature_repositories.dart`. No screen changes.
class FeatureFlags {
  FeatureFlags._();

  static const bool _forceMock =
      bool.fromEnvironment('FORMA_MOCK_BACKEND', defaultValue: false);

  /// True when the not-yet-built endpoints are answered by mock repositories.
  static bool get useMockBackend => _forceMock || kDebugMode;

  /// Shows the Admin entry in More while the backend has no role information.
  ///
  /// The server's `UserDto` carries no role, so the app CANNOT know who is an
  /// administrator. It therefore never shows Admin tools on its own: this is
  /// only for demoing the mock admin screens
  /// (`--dart-define=FORMA_MOCK_ADMIN=true`, and only with mock data on).
  /// Real protection is the server's authorization on every admin endpoint;
  /// hiding a button is a convenience, never a security control.
  static const bool _mockAdmin =
      bool.fromEnvironment('FORMA_MOCK_ADMIN', defaultValue: false);
  static bool get showAdminEntry => _mockAdmin && useMockBackend;
}
