import 'package:flutter_test/flutter_test.dart';
import 'package:forma/models/coach_models.dart';
import 'package:forma/models/nutrition_models.dart';

void main() {
  aiUsageTests();
  aiUsageNewContractTests();
  aiKeyTests();
  group('historyForServer', () {
    test('maps roles and skips error bubbles', () {
      final h = historyForServer(const [
        ChatMessage('Hi', isUser: false),
        ChatMessage('Plan my week', isUser: true),
        ChatMessage('Sure...', isUser: false),
        ChatMessage('No internet', isUser: false, isError: true),
      ]);
      expect(h.map((e) => e['role']), ['coach', 'user', 'coach']);
      expect(h[1]['text'], 'Plan my week');
    });

    test('keeps only the most recent turns', () {
      final many = [
        for (var i = 0; i < 30; i++) ChatMessage('m$i', isUser: i.isEven),
      ];
      final h = historyForServer(many, maxTurns: 10);
      expect(h.length, 10);
      expect(h.last['text'], 'm29');
    });
  });

  test(
    'ChatMessage round trip drops the error flag but keeps the safety flag',
    () {
      final m = ChatMessage.fromJson(
        const ChatMessage('x', isUser: false, flagged: true).toJson(),
      );
      expect(m.flagged, isTrue);
      expect(m.isError, isFalse);
    },
  );

  group('MealEstimate', () {
    test('calories come from the grams, never from the server', () {
      final e = MealEstimate.fromJson({
        'name': 'Chicken rice',
        'proteinG': 40,
        'carbsG': 60,
        'fatG': 10,
        'kcal': 999,
        'confidence': 'HIGH',
      });
      expect(e.kcal, 490);
      expect(e.confidence, 'high');
      expect(e.toFood().proteinG, 40);
    });

    test('unknown confidence becomes medium; missing fields do not crash', () {
      final e = MealEstimate.fromJson({'confidence': 'banana'});
      expect(e.confidence, 'medium');
      expect(e.name, 'Meal');
      expect(e.kcal, 0);
    });
  });
}

void aiUsageTests() {
  group('AiUsage', () {
    test('reads the server answer and clamps the percentage', () {
      final u = AiUsage.fromJson({
        'plan': 'free',
        'percentLeft': 150,
        'resetsAt': '2026-12-01T00:00:00Z',
      });
      expect(u.percentLeft, 100);
      expect(u.resetsAt, isNotNull);
      expect(u.exhausted, isFalse);
    });

    test('exhausted and low flags', () {
      expect(AiUsage.fromJson({'percentLeft': 0}).exhausted, isTrue);
      expect(AiUsage.fromJson({'percentLeft': 15}).low, isTrue);
      expect(AiUsage.fromJson({'percentLeft': 60}).low, isFalse);
      expect(AiUsage.fromJson({}).percentLeft, 100);
    });
  });
}

void aiKeyTests() {
  group('own AI key', () {
    test('status is read from the server answer', () {
      final s = AiKeyStatus.fromJson({
        'enabled': true,
        'hasOwnKey': true,
        'hint': '...ab12',
      });
      expect(s.enabled, isTrue);
      expect(s.hasOwnKey, isTrue);
      expect(s.hint, '...ab12');
      expect(AiKeyStatus.fromJson({}).hasOwnKey, isFalse);
    });

    test('with an own key the app limit never blocks', () {
      final u = AiUsage.fromJson({
        'plan': 'own-key',
        'percentLeft': 0,
        'usingOwnKey': true,
      });
      expect(u.usingOwnKey, isTrue);
      expect(u.exhausted, isFalse);
    });
  });
}

void aiUsageNewContractTests() {
  group('AiUsage (remaining / dailyLimit)', () {
    test('derives percent and counters from the documented shape', () {
      final u = AiUsage.fromJson(
          {'plan': 'FREE', 'remaining': 9, 'dailyLimit': 10});
      expect(u.plan, 'free');
      expect(u.percentLeft, 90);
      expect(u.requestsUsed, 1);
      expect(u.requestsLimit, 10);
    });

    test('no allowance left means exhausted', () {
      final u = AiUsage.fromJson(
          {'plan': 'PREMIUM', 'remaining': 0, 'dailyLimit': 100});
      expect(u.exhausted, isTrue);
    });
  });
}
