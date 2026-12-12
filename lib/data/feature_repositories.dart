import '../core/config/feature_flags.dart';
import 'admin_repository.dart';
import 'app_update_repository.dart';
import 'mock_backend_store.dart';
import 'pro_request_repository.dart';
import 'support_repository.dart';

/// The repositories of features whose Spring Boot endpoints are not published
/// yet: support tickets, admin, upgrade requests, app updates.
///
/// THE one place that decides where their data comes from. When the backend
/// publishes a contract, write e.g. `HttpSupportRepository(api)` and use it
/// here instead of the mock / unavailable one: no screen or controller changes.
class FeatureRepositories {
  FeatureRepositories._(
      this.support, this.admin, this.proRequests, this.appUpdates);

  final SupportRepository support;
  final AdminRepository admin;
  final ProRequestRepository proRequests;
  final AppUpdateRepository appUpdates;

  factory FeatureRepositories.create() {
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
      const UnavailableSupportRepository(),
      const UnavailableAdminRepository(),
      const UnavailableProRequestRepository(),
      const UnavailableAppUpdateRepository(),
    );
  }
}
