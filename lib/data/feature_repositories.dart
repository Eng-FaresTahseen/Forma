import '../core/config/feature_flags.dart';
import '../core/network/api_client.dart';
import '../core/utils/platform_services.dart';
import 'admin_repository.dart';
import 'app_update_repository.dart';
import 'http_feature_repositories.dart';
import 'mock_backend_store.dart';
import 'pro_request_repository.dart';
import 'support_repository.dart';

/// The repositories of support tickets, admin, upgrade requests and app
/// updates.
///
/// THE one place that decides where their data comes from: the Spring Boot
/// server (`http_feature_repositories.dart`), or in-memory demo data only when
/// the app is started with `--dart-define=FORMA_MOCK_BACKEND=true`.
class FeatureRepositories {
  FeatureRepositories._(
    this.support,
    this.admin,
    this.proRequests,
    this.appUpdates,
  );

  final SupportRepository support;
  final AdminRepository admin;
  final ProRequestRepository proRequests;
  final AppUpdateRepository appUpdates;

  factory FeatureRepositories.create(ApiClient api) {
    if (FeatureFlags.useMockBackend) {
      final store = MockBackendStore();
      return FeatureRepositories._(
        MockSupportRepository(store),
        MockAdminRepository(store),
        MockProRequestRepository(store),
        const MockAppUpdateRepository(),
      );
    }
    return FeatureRepositories._(
      HttpSupportRepository(api),
      HttpAdminRepository(api),
      HttpProRequestRepository(api),
      HttpAppUpdateRepository(api, installedAppVersion),
    );
  }
}
