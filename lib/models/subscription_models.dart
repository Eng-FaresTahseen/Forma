import '../core/l10n/app_locale.dart';
import '../core/utils/json_utils.dart';
import '../core/config/plan_labels.dart';

/// The effective subscription returned by GET /api/subscription.
/// The backend's canonical plan codes are FREE, PRO and MAX. PREMIUM is
/// accepted only as a legacy alias and is always displayed as Pro.
class SubscriptionInfo {
  static const int defaultPriceEgp = PlanLabels.proMonthlyPriceEgp;

  /// Deprecated legacy cache/test field. Customer-facing prices use EGP via
  /// [priceEgp] and [PlanLabels.proMonthlyPriceLabel], never this GBP value.
  static const double defaultPriceGbp = 6.99;

  final String planCode;
  final String serverPlanName;
  final String state;
  final bool active;
  final DateTime? expiresAt;
  final String term;
  final Map<String, String> entitlementFeatures;
  final Map<String, dynamic> entitlementData;
  final Map<String, dynamic> termDetails;

  /// Kept for source compatibility with older screens. True for both Pro and
  /// Max because both are paid/entitled tiers; use [planCode] to distinguish.
  final bool premium;
  final int priceEgp;

  /// Kept only to read older local cache objects and source callers.
  @Deprecated('Use priceEgp; Forma pricing is displayed in EGP.')
  final double priceGbp;
  final DateTime? since;
  final bool canSubscribe;

  const SubscriptionInfo({
    this.planCode = 'FREE',
    this.serverPlanName = '',
    this.state = '',
    this.active = false,
    this.expiresAt,
    this.term = '',
    this.entitlementFeatures = const {},
    this.entitlementData = const {},
    this.termDetails = const {},
    this.premium = false,
    this.priceEgp = defaultPriceEgp,
    @Deprecated('Use priceEgp; Forma pricing is displayed in EGP.')
    this.priceGbp = defaultPriceGbp,
    this.since,
    this.canSubscribe = false,
  });

  factory SubscriptionInfo.fromJson(Map<String, dynamic> j) {
    final fromPlan = asString(j['plan'], asString(j['planCode'])).trim();
    final hasPlanCode = fromPlan.isNotEmpty;
    final rawPlan = (hasPlanCode ? fromPlan : 'FREE').toUpperCase();
    final normalizedPlan = rawPlan == 'PREMIUM' ? 'PRO' : rawPlan;
    // Explicit server plan codes are authoritative. Only older cache objects
    // without a plan code may fall back to the historical `premium` boolean.
    final effectivePlan = switch (normalizedPlan) {
      'PRO' => 'PRO',
      'MAX' => 'MAX',
      'FREE' => hasPlanCode ? 'FREE' : (asBool(j['premium']) ? 'PRO' : 'FREE'),
      _ => 'FREE',
    };
    final paid = effectivePlan == 'PRO' || effectivePlan == 'MAX';

    final termValue = j['term'];
    final termDetails = asObject(
      termValue is Map ? termValue : j['termDetails'],
    );
    final legacySince = DateTime.tryParse(
      asString(j['since'], asString(termDetails['startedAt'])),
    )?.toLocal();
    final expires = DateTime.tryParse(asString(j['expiresAt']))?.toLocal();
    final rawEntitlements = asObject(j['entitlements']);
    final rawFeatures = asObject(rawEntitlements['features']);
    const featureAliases = {
      'COACH': 'COACH',
      'COACHCHAT': 'COACH',
      'WORKOUTPLAN': 'WORKOUT_PLAN',
      'NUTRITIONPLAN': 'NUTRITION_PLAN',
      'FOODIMAGE': 'FOOD_IMAGE',
      'FOODIMAGEANALYSIS': 'FOOD_IMAGE',
    };
    final normalizedFeatures = <String, String>{};
    for (final entry in rawFeatures.entries) {
      final compactKey = entry.key
          .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
          .toUpperCase();
      final key = featureAliases[compactKey] ?? entry.key.toUpperCase();
      if (entry.value is String) {
        normalizedFeatures[key] = (entry.value as String).toUpperCase();
      }
    }

    return SubscriptionInfo(
      planCode: effectivePlan,
      // Do not expose stale display names such as "Premium" from old cache/API
      // payloads. The canonical plan code controls the customer-facing label.
      serverPlanName: '',
      state: asString(j['state']),
      active: asBool(j['active'], paid),
      expiresAt: expires,
      term: asString(
        termDetails['billingInterval'],
        asString(termValue is String ? termValue : null, asString(j['period'])),
      ),
      entitlementFeatures: normalizedFeatures,
      entitlementData: rawEntitlements,
      termDetails: termDetails,
      premium: paid,
      priceEgp: asInt(j['priceEgp'], defaultPriceEgp),
      priceGbp: asDouble(j['priceGbp'], defaultPriceGbp),
      since: legacySince,
      // The current subscription API is read-only. Keep the field only for
      // backwards compatibility; the Pro request flow is not a checkout flow.
      canSubscribe: false,
    );
  }

  Map<String, dynamic> toJson() {
    // Preserve legacy construction (`SubscriptionInfo(premium: true)`) when
    // old cache writers instantiate the model without an explicit planCode.
    final storedPlanCode = premium && planCode == 'FREE' ? 'PRO' : planCode;
    return {
      'plan': storedPlanCode,
      'planCode': storedPlanCode,
      'planName': planName,
      'state': state,
      'active': active,
      if (expiresAt != null) 'expiresAt': expiresAt!.toUtc().toIso8601String(),
      'term': term,
      'entitlements': entitlementData.isNotEmpty
          ? entitlementData
          : {'features': entitlementFeatures},
      'termDetails': termDetails,
      'premium': isPaid || premium,
      'priceEgp': priceEgp,
      // Write the legacy field only for old cache readers. It is not used for
      // pricing/UI and is retained to avoid breaking pre-Pro cache formats.
      'priceGbp': priceGbp,
      if (since != null) 'since': since!.toUtc().toIso8601String(),
      'canSubscribe': false,
    };
  }

  bool get isPro => planCode == 'PRO';
  bool get isMax => planCode == 'MAX';
  bool get isFree => planCode == 'FREE';
  bool get isPaid => isPro || isMax;

  String get planKey => premium ? 'premium' : 'free';

  /// Customer-facing label follows the canonical backend plan code.
  /// Legacy instances that only set `premium: true` are treated as Pro.
  String get planName => switch (planCode) {
    'PRO' => 'Pro',
    'MAX' => 'Max',
    _ => premium ? 'Pro' : 'Free'.tr,
  };

  /// Price in Egyptian pounds
  String get priceLabel => '$priceEgp EGP';

  /// The Pro catalogue price is display information, independent of whether
  /// this account can start a subscription/checkout flow. MAX is an
  /// internally assigned tier and has no customer-facing monthly price.
  String get monthlyLabel =>
      isPro ? l10n('$priceLabel / month', '$priceLabel / شهر') : '';
}
