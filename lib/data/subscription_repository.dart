import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../models/subscription_models.dart';

/// /api/plan
///   GET  -> {plan, premium, priceGbp, period, since, canSubscribe}
///   POST subscribe -> same, now on Premium
///   POST cancel    -> same, back on Free
class SubscriptionRepository {
  SubscriptionRepository(this._api);
  final ApiClient _api;

  Future<SubscriptionInfo> get() async => SubscriptionInfo.fromJson(
      asObject(await _api.get(ApiConfig.url('plan'))));

  Future<SubscriptionInfo> subscribe() async => SubscriptionInfo.fromJson(
      asObject(await _api
          .post(ApiConfig.url('plan', 'subscribe'))
          .onlineOnly('Subscribing')));

  Future<SubscriptionInfo> cancel() async => SubscriptionInfo.fromJson(
      asObject(await _api
          .post(ApiConfig.url('plan', 'cancel'))
          .onlineOnly('Cancelling Premium')));
}
