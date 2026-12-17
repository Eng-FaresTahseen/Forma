import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../models/subscription_models.dart';

/// Read-only access to the user's effective subscription.
/// AI usage remains in CoachRepository; this repository is for plan display.
class SubscriptionRepository {
  SubscriptionRepository(this._api);
  final ApiClient _api;

  Future<SubscriptionInfo> get() async => SubscriptionInfo.fromJson(
    asObject(await _api.get(ApiConfig.url('subscription'))),
  );

  /// The current API has no self-service subscribe route.
  Future<SubscriptionInfo> subscribe() async =>
      throw const FeatureUnavailableException('Self-service subscriptions');

  /// The current API has no self-service cancellation route.
  Future<SubscriptionInfo> cancel() async =>
      throw const FeatureUnavailableException('Self-service cancellation');
}
