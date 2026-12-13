import 'package:flutter_test/flutter_test.dart';
import 'package:forma/models/coach_models.dart';
import 'package:forma/models/subscription_models.dart';

void main() {
  group('SubscriptionInfo', () {
    test('defaults to the Free plan with a price in pounds', () {
      const i = SubscriptionInfo();
      expect(i.premium, false);
      expect(i.planName, 'Free');
      expect(i.priceLabel, '£6.99');
      expect(i.monthlyLabel, '£6.99 / month');
    });

    test('reads the server answer', () {
      final i = SubscriptionInfo.fromJson({
        'plan': 'premium',
        'premium': true,
        'priceGbp': 7.5,
        'since': '2026-12-12T10:00:00Z',
        'canSubscribe': true,
      });
      expect(i.premium, true);
      expect(i.planName, 'Premium');
      expect(i.priceLabel, '£7.50');
      expect(i.since, isNotNull);
    });

    test('a missing premium flag falls back to the plan name', () {
      expect(SubscriptionInfo.fromJson({'plan': 'premium'}).premium, true);
      expect(SubscriptionInfo.fromJson({'plan': 'free'}).premium, false);
      expect(SubscriptionInfo.fromJson({}).premium, false);
    });

    test('survives a round trip through the phone cache', () {
      final i = SubscriptionInfo.fromJson(
        const SubscriptionInfo(premium: true, priceGbp: 5.5).toJson(),
      );
      expect(i.premium, true);
      expect(i.priceGbp, 5.5);
    });
  });

  group('ChatMessage photo flag', () {
    test('is saved as hadPhoto, but the picture itself is not', () {
      final json = const ChatMessage(
        'Photo of my meal',
        isUser: true,
        hadPhoto: true,
      ).toJson();
      expect(json['hadPhoto'], true);
      expect(ChatMessage.fromJson(json).hadPhoto, true);
      expect(ChatMessage.fromJson(json).photo, isNull);
    });

    test('is left out of the saved chat when there was no photo', () {
      expect(
        const ChatMessage('Hi', isUser: true).toJson().containsKey('hadPhoto'),
        false,
      );
    });
  });
}
