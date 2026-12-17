import '../core/l10n/app_locale.dart';
import '../core/utils/json_utils.dart';

/// The user's plan. Built from GET /api/coach/usage (`plan`: FREE | PREMIUM),
/// the documented read of the plan; Forma Pro is obtained with a request or a
/// redeem code (see `ProRequestRepository`), so there is no price and no
/// self-service switch: [canSubscribe] is false then.
///
/// (The older GET /api/plan JSON -
/// {plan: 'free' | 'premium', premium, priceGbp, period, since, canSubscribe}
/// - is still understood by [SubscriptionInfo.fromJson].)
///
/// Premium unlocks meal photos: "Add food" and the AI Coach can read a photo
/// of a meal and estimate calories and macros. The price comes from the
/// server; [defaultPriceGbp] is only shown until the server has answered.
class SubscriptionInfo {
  /// Price in pounds per month, used until the server tells us the real one.
  static const double defaultPriceGbp = 6.99;

  final bool premium;
  final double priceGbp;
  final DateTime? since;

  /// False when the server cannot take a subscription (no billing set up).
  final bool canSubscribe;

  const SubscriptionInfo({
    this.premium = false,
    this.priceGbp = defaultPriceGbp,
    this.since,
    this.canSubscribe = true,
  });

  factory SubscriptionInfo.fromJson(Map<String, dynamic> j) {
    final plan = asString(j['plan'], 'free').toLowerCase();
    return SubscriptionInfo(
      premium: asBool(j['premium'], plan == 'premium'),
      priceGbp: asDouble(j['priceGbp'], defaultPriceGbp),
      since: DateTime.tryParse(asString(j['since']))?.toLocal(),
      canSubscribe: asBool(j['canSubscribe'], true),
    );
  }

  Map<String, dynamic> toJson() => {
    'plan': planKey,
    'premium': premium,
    'priceGbp': priceGbp,
    'period': 'month',
    if (since != null) 'since': since!.toUtc().toIso8601String(),
    'canSubscribe': canSubscribe,
  };

  String get planKey => premium ? 'premium' : 'free';

  /// "Premium" / "Free"
  String get planName => premium ? 'Premium' : 'Free'.tr;

  /// "£6.99"
  String get priceLabel => '£${priceGbp.toStringAsFixed(2)}';

  /// "£6.99 / month" (empty when there is no self-service price)
  String get monthlyLabel => canSubscribe ? l10n('$priceLabel / month', '$priceLabel / شهر') : '';
}
