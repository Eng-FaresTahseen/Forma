import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/utils/greeting.dart';

void main() {
  DateTime at(int h, [int m = 0, int day = 10]) =>
      DateTime(2026, 12, day, h, m);

  group('periodFor boundaries', () {
    test('morning is 05:00-11:59', () {
      expect(Greeting.periodFor(at(4, 59)), DayPeriod.night);
      expect(Greeting.periodFor(at(5)), DayPeriod.morning);
      expect(Greeting.periodFor(at(11, 59)), DayPeriod.morning);
    });
    test('afternoon is 12:00-16:59', () {
      expect(Greeting.periodFor(at(12)), DayPeriod.afternoon);
      expect(Greeting.periodFor(at(16, 59)), DayPeriod.afternoon);
    });
    test('evening is 17:00-20:59', () {
      expect(Greeting.periodFor(at(17)), DayPeriod.evening);
      expect(Greeting.periodFor(at(20, 59)), DayPeriod.evening);
    });
    test('night is 21:00-04:59 including midnight', () {
      expect(Greeting.periodFor(at(21)), DayPeriod.night);
      expect(Greeting.periodFor(at(23, 59)), DayPeriod.night);
      expect(Greeting.periodFor(at(0)), DayPeriod.night);
      expect(Greeting.periodFor(at(0, 1)), DayPeriod.night);
      expect(Greeting.periodFor(at(3)), DayPeriod.night);
    });
  });

  group('selection per period', () {
    test('every hour gets a phrase from its own period', () {
      for (var h = 0; h < 24; h++) {
        final t = at(h);
        final period = Greeting.periodFor(t);
        final result = Greeting.forTime(t, 'Fares');
        final allowed = Greeting.phrases[period]!
            .map((p) => p.replaceAll('{name}', 'Fares'))
            .map((p) => p.endsWith('?') ? p : '$p!')
            .toSet();
        expect(allowed, contains(result), reason: 'hour $h');
      }
    });

    test('no period offers a phrase from another period', () {
      final seen = <String>{};
      for (final list in Greeting.phrases.values) {
        for (final p in list) {
          expect(seen.add(p), isTrue, reason: 'duplicate phrase: $p');
        }
      }
      expect(
        Greeting.phrases[DayPeriod.afternoon]!.any(
          (p) => p.contains('Good morning'),
        ),
        isFalse,
      );
    });

    test('"Good morning" never appears outside the morning', () {
      for (var day = 1; day <= 28; day++) {
        for (var h = 0; h < 24; h++) {
          if (Greeting.periodFor(at(h, 0, day)) == DayPeriod.morning) continue;
          expect(
            Greeting.forTime(at(h, 0, day), 'Fares'),
            isNot(contains('Good morning')),
          );
        }
      }
    });

    test('the name is inserted and punctuation is kept', () {
      for (var day = 1; day <= 12; day++) {
        final text = Greeting.forTime(at(9, 0, day), 'Fares');
        expect(text, contains('Fares'));
        expect(text.endsWith('!') || text.endsWith('?'), isTrue);
      }
    });
  });

  group('missing name', () {
    test('null, empty and blank names leave no placeholder or stray comma', () {
      for (final name in <String?>[null, '', '   ']) {
        for (var day = 1; day <= 12; day++) {
          for (final h in [6, 13, 18, 22]) {
            final text = Greeting.forTime(at(h, 0, day), name);
            expect(text, isNot(contains('{name}')));
            expect(text, isNot(contains(' ,')));
            expect(text, isNot(contains(',!')));
            expect(text, isNot(contains(',?')));
            expect(text.trim(), isNotEmpty);
          }
        }
      }
    });

    test('keeps the question mark and drops the comma', () {
      // Find a day where the morning phrase is the question one.
      final results = [
        for (var day = 1; day <= 12; day++) Greeting.forTime(at(8, 0, day), null),
      ];
      expect(results, contains('Ready to make today count?'));
      expect(results, contains('Good morning!'));
    });
  });

  group('stability', () {
    test('same period and day gives the same phrase', () {
      final a = Greeting.forTime(at(12), 'Fares');
      expect(Greeting.forTime(at(12, 30), 'Fares'), a);
      expect(Greeting.forTime(at(16, 59), 'Fares'), a);
      for (var i = 0; i < 5; i++) {
        expect(Greeting.forTime(at(14), 'Fares'), a);
      }
    });

    test('night phrase does not change across midnight', () {
      final before = Greeting.forTime(DateTime(2026, 12, 10, 23, 59), 'Fares');
      final after = Greeting.forTime(DateTime(2026, 12, 11, 0, 1), 'Fares');
      final later = Greeting.forTime(DateTime(2026, 12, 11, 4, 59), 'Fares');
      expect(after, before);
      expect(later, before);
    });

    test('phrase changes on a new day', () {
      final day1 = Greeting.forTime(at(8, 0, 10), 'Fares');
      final day2 = Greeting.forTime(at(8, 0, 11), 'Fares');
      expect(day2, isNot(day1));
    });
  });

  group('nextBoundary', () {
    test('points at the next period start', () {
      expect(Greeting.nextBoundary(at(3)), at(5));
      expect(Greeting.nextBoundary(at(5)), at(12));
      expect(Greeting.nextBoundary(at(11, 59)), at(12));
      expect(Greeting.nextBoundary(at(16, 59)), at(17));
      expect(Greeting.nextBoundary(at(20)), at(21));
      expect(Greeting.nextBoundary(at(23)), DateTime(2026, 12, 11, 5));
      expect(Greeting.nextBoundary(at(0)), at(5));
    });
  });
}
