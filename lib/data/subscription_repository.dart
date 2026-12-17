import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../models/subscription_models.dart';

/// The user's plan.
///   GET /api/coach/usage -> {plan: FREE | PREMIUM, remaining, dailyLimit}
///        (documented, does not use a message). There is no documented price
///        or switch endpoint: Forma Pro comes from a request or a redeem code
///        (`ProRequestRepository`), so [canSubscribe] is false.
///
/// [subscribe] and [cancel] call /api/plan/*, which the current API document
/// does not list. They are unreachable while [canSubscribe] is false (the
/// screens hide / disable them) and kept for servers that still offer them.
class SubscriptionRepository {
  SubscriptionRepository(this._api);
  final ApiClient _api;

  Future<SubscriptionInfo> get() async {
    final j = asObject(await _api.get(ApiConfig.url('coach', 'usage')));
    return SubscriptionInfo(
      // The server sends FREE, PRO or MAX (PREMIUM: older servers).
      premium: const {
        'PRO',
        'MAX',
        'PREMIUM',
      }.contains(asString(j['plan']).toUpperCase()),
      canSubscribe: false,
    );
  }

  Future<SubscriptionInfo> subscribe() async => SubscriptionInfo.fromJson(
    asObject(
      await _api
          .post(ApiConfig.url('plan', 'subscribe'))
          .onlineOnly('Subscribing'),
    ),
  );

  Future<SubscriptionInfo> cancel() async => SubscriptionInfo.fromJson(
    asObject(
      await _api
          .post(ApiConfig.url('plan', 'cancel'))
          .onlineOnly('Cancelling Premium'),
    ),
  );
}
