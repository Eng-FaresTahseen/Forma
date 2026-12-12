import '../models/app_update_models.dart';

/// Asks the Spring Boot server which app version is current.
///
/// NO server contract exists yet (lib/docs/BACKEND_CONTRACT_NEEDED.md). Both
/// implementations below are placeholders. A failed or unavailable check is
/// SILENT for the user: the app never blocks or nags because an update check
/// could not run.
abstract class AppUpdateRepository {
  bool get isMock;

  /// The newest release, or null when the server has nothing to say.
  Future<AppUpdateInfo?> latest();
}

class UnavailableAppUpdateRepository implements AppUpdateRepository {
  const UnavailableAppUpdateRepository();

  @override
  bool get isMock => false;
  @override
  Future<AppUpdateInfo?> latest() async => null;
}

/// Pretends a release exists. Pick the scenario with
/// `--dart-define=FORMA_MOCK_UPDATE=optional` or `=mandatory` (default: none).
class MockAppUpdateRepository implements AppUpdateRepository {
  const MockAppUpdateRepository();

  static const _scenario =
      String.fromEnvironment('FORMA_MOCK_UPDATE', defaultValue: 'none');

  @override
  bool get isMock => true;

  @override
  Future<AppUpdateInfo?> latest() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    switch (_scenario) {
      case 'optional':
        return const AppUpdateInfo(
          latestVersion: '99.0.0',
          notes: 'Preview release: nicer workout cards and faster photo analysis.',
          downloadUrl: '/mock/forma-latest.apk',
        );
      case 'mandatory':
        return const AppUpdateInfo(
          latestVersion: '99.0.0',
          minSupportedVersion: '99.0.0',
          notes: 'Preview release: this version is required to keep syncing.',
          downloadUrl: '/mock/forma-latest.apk',
        );
      default:
        return null;
    }
  }
}
