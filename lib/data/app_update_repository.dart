import '../core/l10n/app_locale.dart';
import '../models/app_update_models.dart';

/// Asks the Spring Boot server which app version is current.
///
/// The real implementation is `HttpAppUpdateRepository`
/// (`data/http_feature_repositories.dart`, GET /api/app-updates/check).
/// A failed or unavailable check is SILENT for the user: the app never blocks
/// or nags because an update check could not run.
abstract class AppUpdateRepository {
  bool get isMock;

  /// The newest release, or null when the server has nothing to say.
  Future<AppUpdateInfo?> latest();

  /// The address the browser should open for [downloadUrl] (already on the
  /// API host), or null to open [downloadUrl] itself. The real server needs
  /// the login token for the download, which a browser cannot send, so the
  /// Http implementation asks for the redirect target on the app's behalf.
  Future<String?> resolveDownload(String downloadUrl);
}

class UnavailableAppUpdateRepository implements AppUpdateRepository {
  const UnavailableAppUpdateRepository();

  @override
  bool get isMock => false;
  @override
  Future<AppUpdateInfo?> latest() async => null;
  @override
  Future<String?> resolveDownload(String downloadUrl) async => null;
}

/// Pretends a release exists. Pick the scenario with
/// `--dart-define=FORMA_MOCK_UPDATE=optional` or `=mandatory` (default: none).
class MockAppUpdateRepository implements AppUpdateRepository {
  const MockAppUpdateRepository();

  static const _scenario = String.fromEnvironment(
    'FORMA_MOCK_UPDATE',
    defaultValue: 'none',
  );

  @override
  bool get isMock => true;

  @override
  Future<String?> resolveDownload(String downloadUrl) async => null;

  @override
  Future<AppUpdateInfo?> latest() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    switch (_scenario) {
      case 'optional':
        return AppUpdateInfo(
          latestVersion: '99.0.0',
          notes:
              'Preview release: nicer workout cards and faster photo analysis.'.tr,
          downloadUrl: '/mock/forma-latest.apk',
        );
      case 'mandatory':
        return AppUpdateInfo(
          latestVersion: '99.0.0',
          minSupportedVersion: '99.0.0',
          notes: 'Preview release: this version is required to keep syncing.'.tr,
          downloadUrl: '/mock/forma-latest.apk',
        );
      default:
        return null;
    }
  }
}
