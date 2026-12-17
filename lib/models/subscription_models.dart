import '../core/utils/json_utils.dart';

/// The effective subscription returned by GET /api/subscription.
///
/// The current backend uses FREE, PRO and MAX. Older cached values using
/// FREE/PREMIUM are still understood so an app upgrade does not break the
/// offline plan display.
class SubscriptionInfo {
  /// Legacy display price. The current subscription API is read-only and
  /// does not expose a self-service billing price.
  static const double defaultPriceGbp = 6.99;

  final String planCode;
  final String serverPlanName;
  final String state;
  final bool active;
  final DateTime? expiresAt;
  final String term;
  final Map<String, String> entitlementFeatures;
  /// Full subscription-entitlement payload, preserved for future plan UI.
  final Map<String, dynamic> entitlementData;
  /// Current term object returned by the backend (plan, interval, dates, status).
  final Map<String, dynamic> termDetails;

  /// Backward-compatible flag used by current screens for paid-plan access.
  final bool premium;
  final double priceGbp;
  final DateTime? since;

  /// The current API is read-only; billing actions are not available here.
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
    this.priceGbp = defaultPriceGbp,
    this.since,
    this.canSubscribe = false,
  });

  factory SubscriptionInfo.fromJson(Map<String, dynamic> j) {
    final rawPlan = asString(j['plan'], asString(j['planCode'], 'FREE'))
        .trim()
        .toUpperCase();
    final normalizedPlan = rawPlan == 'PREMIUM' ? 'PRO' : rawPlan;

    // `premium` belongs to the older client/cache contract. The current
    // /api/subscription DTO does not send it, so the plan code remains the
    // source of truth for current backend responses. When it is present,
    // honour it for legacy cached values (including old objects created with
    // `SubscriptionInfo(premium: true)` before planCode existed).
    final hasLegacyPremiumFlag = j['premium'] is bool;
    final legacyPremium = hasLegacyPremiumFlag
        ? j['premium'] as bool
        : false;
    final paidFromPlan = normalizedPlan == 'PRO' || normalizedPlan == 'MAX';
    final paid = hasLegacyPremiumFlag ? legacyPremium : paidFromPlan;
    final effectivePlan = paid && normalizedPlan == 'FREE'
        ? 'PRO'
        : normalizedPlan;
    final termValue = j['term'];
    final termDetails = asObject(termValue is Map ? termValue : j['termDetails']);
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
      final compactKey = entry.key.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
      final key = featureAliases[compactKey] ?? entry.key.toUpperCase();
      if (entry.value is String) {
        normalizedFeatures[key] = (entry.value as String).toUpperCase();
      }
    }

    return SubscriptionInfo(
      planCode: switch (effectivePlan) {
        'PRO' => 'PRO',
        'MAX' => 'MAX',
        _ => 'FREE',
      },
      // Preserve the old user-facing name for legacy PREMIUM payloads while
      // displaying the current backend's explicit planName when supplied.
      serverPlanName: asString(
        j['planName'],
        rawPlan == 'PREMIUM' ? 'Premium' : '',
      ),
      state: asString(j['state']),
      active: asBool(j['active'], paid),
      expiresAt: expires,
      term: asString(
        termDetails['billingInterval'],
        asString(
          termValue is String ? termValue : null,
          asString(j['period']),
        ),
      ),
      entitlementFeatures: normalizedFeatures,
      entitlementData: rawEntitlements,
      termDetails: termDetails,
      premium: paid,
      priceGbp: asDouble(j['priceGbp'], defaultPriceGbp),
      since: legacySince,
      // The current subscription DTO is read-only. Older plan payloads
      // retain their historical self-service default for backwards
      // compatibility; current /api/subscription responses have none of
      // these legacy billing fields and therefore remain read-only.
      canSubscribe: asBool(
        j['canSubscribe'],
        j.containsKey('priceGbp') || j.containsKey('period'),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    // Keep legacy construction (`SubscriptionInfo(premium: true)`) coherent
    // when it is saved before a server response has supplied a planCode.
    final storedPlanCode = premium && planCode == 'FREE' ? 'PRO' : planCode;
    return {
      'plan': storedPlanCode,
      'planCode': storedPlanCode,
      'planName': serverPlanName,
      'state': state,
      'active': active,
      if (expiresAt != null) 'expiresAt': expiresAt!.toUtc().toIso8601String(),
      'term': term,
      'entitlements': entitlementData.isNotEmpty
          ? entitlementData
          : {'features': entitlementFeatures},
      'termDetails': termDetails,
      'premium': premium,
      'priceGbp': priceGbp,
      if (since != null) 'since': since!.toUtc().toIso8601String(),
      'canSubscribe': canSubscribe,
    };
  }

  /// Legacy key kept for existing screens/tests and locally cached data.
  String get planKey => premium ? 'premium' : 'free';

  String get planName {
    if (serverPlanName.trim().isNotEmpty) return serverPlanName;
    return switch (planCode) {
      // Forma's user-facing tier label remains Premium; PRO is the backend
      // identifier introduced when the old PREMIUM code was renamed.
      'PRO' => 'Premium',
      'MAX' => 'Max',
      _ => 'Free',
    };
  }

  /// "£6.99"
  String get priceLabel => '£${priceGbp.toStringAsFixed(2)}';

  /// Legacy price label. Screens must still gate purchase actions and price
  /// visibility with [canSubscribe], because the current backend is read-only.
  String get monthlyLabel => '$priceLabel / month';
}
