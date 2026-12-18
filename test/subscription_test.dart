import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/config/plan_labels.dart';
import 'package:forma/models/coach_models.dart';
import 'package:forma/models/subscription_models.dart';

void main() {
  group('SubscriptionInfo', () {
    test('defaults to the Free plan while Pro catalogue price is 199 EGP', () {
      const subscription = SubscriptionInfo();

      expect(subscription.planCode, 'FREE');
      expect(subscription.planName, 'Free');
      expect(subscription.isFree, isTrue);
      expect(subscription.isPro, isFalse);
      expect(subscription.isMax, isFalse);
      expect(subscription.premium, isFalse);
      expect(PlanLabels.proMonthlyPriceEgp, 199);
      expect(PlanLabels.proMonthlyPriceLabel, '199 EGP / month');
    });

    test(
      'reads the canonical Pro server response and displays EGP pricing',
      () {
        final subscription = SubscriptionInfo.fromJson({
          'plan': 'PRO',
          'premium': true,
          'priceEgp': 199,
          'since': '2026-12-12T10:00:00Z',
          // Subscription checkout is not available in the current app.
          'canSubscribe': true,
        });

        expect(subscription.planCode, 'PRO');
        expect(subscription.premium, isTrue);
        expect(subscription.isPro, isTrue);
        expect(subscription.isPaid, isTrue);
        expect(subscription.planName, 'Pro');
        expect(subscription.priceEgp, 199);
        expect(subscription.priceLabel, '199 EGP');
        expect(subscription.monthlyLabel, '199 EGP / month');
        expect(subscription.since, isNotNull);
        expect(subscription.canSubscribe, isFalse);
        // The catalogue price remains visible even though checkout is disabled.
        expect(subscription.monthlyLabel, '199 EGP / month');
      },
    );


    test('accepts Premium only as a legacy alias but always displays Pro', () {
      final subscription = SubscriptionInfo.fromJson({
        'plan': 'premium',
        'premium': true,
        'priceEgp': 199,
      });

      expect(subscription.planCode, 'PRO');
      expect(subscription.planName, 'Pro');
      expect(subscription.planName, isNot('Premium'));
    });

    test('a missing plan code falls back to the legacy premium flag', () {
      final legacyPaid = SubscriptionInfo.fromJson({'premium': true});
      final explicitlyFree = SubscriptionInfo.fromJson({
        'plan': 'free',
        'premium': true,
      });
      final noPlan = SubscriptionInfo.fromJson({});

      expect(legacyPaid.planCode, 'PRO');
      expect(legacyPaid.isPro, isTrue);
      expect(explicitlyFree.planCode, 'FREE');
      expect(explicitlyFree.isFree, isTrue);
      expect(noPlan.planCode, 'FREE');
      expect(noPlan.premium, isFalse);
    });

    test('keeps Max entitlements for database-assigned users without offering purchase', () {
      final subscription = SubscriptionInfo.fromJson({
        'plan': 'MAX',
        'premium': true,
        'active': true,
        // Even if an old server/cache payload says this, the app does not
        // expose Max as a purchasable tier.
        'canSubscribe': true,
      });

      expect(subscription.planCode, 'MAX');
      expect(subscription.planName, 'Max');
      expect(subscription.isMax, isTrue);
      expect(subscription.isPaid, isTrue);
      expect(subscription.premium, isTrue);
      expect(subscription.active, isTrue);
      expect(subscription.canSubscribe, isFalse);
      // MAX is admin-assigned and does not display the public Pro price.
      expect(subscription.monthlyLabel, isEmpty);
    });

    test('survives a round trip through the phone cache for Pro', () {
      const original = SubscriptionInfo(
        planCode: 'PRO',
        premium: true,
        active: true,
        priceEgp: 199,
      );

      final restored = SubscriptionInfo.fromJson(original.toJson());

      expect(restored.planCode, 'PRO');
      expect(restored.premium, isTrue);
      expect(restored.isPro, isTrue);
      expect(restored.priceEgp, 199);
      expect(restored.planName, 'Pro');
    });

    test('survives a round trip through the phone cache for Max', () {
      const original = SubscriptionInfo(
        planCode: 'MAX',
        premium: true,
        active: true,
      );

      final restored = SubscriptionInfo.fromJson(original.toJson());

      expect(restored.planCode, 'MAX');
      expect(restored.isMax, isTrue);
      expect(restored.isPaid, isTrue);
      expect(restored.planName, 'Max');
    });
  });

  group('ChatMessage photo flag', () {
    test('is saved as hadPhoto, but the picture itself is not', () {
      final json = const ChatMessage(
        'Photo of my meal',
        isUser: true,
        hadPhoto: true,
      ).toJson();

      expect(json['hadPhoto'], isTrue);
      expect(ChatMessage.fromJson(json).hadPhoto, isTrue);
      expect(ChatMessage.fromJson(json).photo, isNull);
    });

    test('is left out of the saved chat when there was no photo', () {
      expect(
        const ChatMessage('Hi', isUser: true).toJson().containsKey('hadPhoto'),
        isFalse,
      );
    });
  });
}
