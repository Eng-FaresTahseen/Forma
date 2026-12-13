import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/utils/reminders.dart';
import 'package:forma/data/reminder_local_store.dart' show ReminderLocalStore;
import 'package:forma/state/reminder_controller.dart';

void main() {
  const s = ReminderSettings(); // 08:00 - 22:00
  DateTime at(int h, [int m = 0]) => DateTime(2026, 11, 30, h, m);

  group('hydrationNudge', () {
    test('nothing outside the window', () {
      expect(
        hydrationNudge(now: at(6), settings: s, drankMl: 0, goalMl: 2500),
        isNull,
      );
      expect(
        hydrationNudge(now: at(22), settings: s, drankMl: 0, goalMl: 2500),
        isNull,
      );
    });

    test('nothing when on pace', () {
      // 15:00 = half the window -> expected 1250 ml
      expect(
        hydrationNudge(now: at(15), settings: s, drankMl: 1200, goalMl: 2500),
        isNull,
      );
    });

    test('nudges when behind', () {
      final n = hydrationNudge(
        now: at(15),
        settings: s,
        drankMl: 250,
        goalMl: 2500,
      );
      expect(n, isNotNull);
      expect(n!.kind, ReminderKind.hydration);
      expect(n.addMl, 500); // 1000 ml behind
      expect(n.message, contains('1000 ml'));
    });

    test('small gap suggests one glass', () {
      final n = hydrationNudge(
        now: at(15),
        settings: s,
        drankMl: 900,
        goalMl: 2500,
      );
      expect(n!.addMl, 250);
    });

    test('nothing once the goal is reached or when disabled', () {
      expect(
        hydrationNudge(now: at(20), settings: s, drankMl: 2500, goalMl: 2500),
        isNull,
      );
      expect(
        hydrationNudge(
          now: at(20),
          settings: s.copyWith(hydrationEnabled: false),
          drankMl: 0,
          goalMl: 2500,
        ),
        isNull,
      );
      expect(
        hydrationNudge(now: at(20), settings: s, drankMl: 0, goalMl: 0),
        isNull,
      );
    });
  });

  group('workoutNudge', () {
    test('only on an undone training day in the late afternoon', () {
      expect(
        workoutNudge(
          now: at(17),
          settings: s,
          isTrainingDay: true,
          done: false,
        ),
        isNotNull,
      );
      expect(
        workoutNudge(
          now: at(10),
          settings: s,
          isTrainingDay: true,
          done: false,
        ),
        isNull,
      );
      expect(
        workoutNudge(now: at(17), settings: s, isTrainingDay: true, done: true),
        isNull,
      );
      expect(
        workoutNudge(
          now: at(17),
          settings: s,
          isTrainingDay: false,
          done: false,
        ),
        isNull,
      );
    });
  });

  group('ReminderSettings', () {
    test('survives a JSON round trip', () {
      final back = ReminderSettings.fromJson(
        const ReminderSettings(
          startHour: 6,
          endHour: 20,
          workoutEnabled: false,
        ).toJson(),
      );
      expect(back.startHour, 6);
      expect(back.endHour, 20);
      expect(back.workoutEnabled, isFalse);
    });

    test('keeps the window valid', () {
      final w = const ReminderSettings().copyWith(startHour: 23, endHour: 3);
      expect(w.endHour, greaterThan(w.startHour));
      expect(ReminderSettings.fromJson({}).startHour, 8);
    });
  });

  group('ReminderController snooze', () {
    test('a dismissed water reminder stays hidden for an hour', () {
      final c = ReminderController(_NoStore());
      ReminderNudge? now(DateTime t) => c.current(
        now: t,
        drankMl: 0,
        goalMl: 2500,
        isTrainingDay: false,
        workoutDone: false,
      );
      expect(now(at(15)), isNotNull);
      c.dismiss(ReminderKind.hydration, now: at(15));
      expect(now(at(15, 30)), isNull);
      expect(now(at(16, 1)), isNotNull);
    });
  });
}

class _NoStore implements ReminderLocalStore {
  @override
  dynamic noSuchMethod(Invocation i) => null;
}
