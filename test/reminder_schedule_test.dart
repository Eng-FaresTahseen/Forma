import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/utils/reminder_schedule.dart';
import 'package:forma/core/utils/reminders.dart';

void main() {
  // Monday 30 Nov 2026 (DateTime.weekday == 1).
  DateTime at(int h, [int m = 0]) => DateTime(2026, 11, 30, h, m);
  const s = ReminderSettings(); // 08:00 - 22:00

  List<PlannedNotification> water(List<PlannedNotification> l) =>
      l.where((n) => n.kind == ReminderKind.hydration).toList();
  List<PlannedNotification> workout(List<PlannedNotification> l) =>
      l.where((n) => n.kind == ReminderKind.workout).toList();

  group('hydration', () {
    test('one daily reminder every 2 hours inside the window', () {
      final l = water(
        planNotifications(
          now: at(7),
          settings: s,
          trainingDays: [],
          completedDays: {},
        ),
      );
      expect(l.map((n) => n.firstAt.hour), [8, 10, 12, 14, 16, 18, 20]);
      expect(l.every((n) => !n.weekly), isTrue);
      expect(l.every((n) => n.firstAt.day == 30), isTrue); // all still today
    });

    test('hours already passed start tomorrow', () {
      final l = water(
        planNotifications(
          now: at(13),
          settings: s,
          trainingDays: [],
          completedDays: {},
        ),
      );
      final byHour = {for (final n in l) n.firstAt.hour: n.firstAt.day};
      expect(byHour[8], 1); // 1 Dec
      expect(byHour[12], 1);
      expect(byHour[14], 30); // today
      expect(byHour[20], 30);
    });

    test('rolls over the end of the month', () {
      final l = water(
        planNotifications(
          now: at(23),
          settings: s,
          trainingDays: [],
          completedDays: {},
        ),
      );
      expect(
        l.every((n) => n.firstAt.month == 12 && n.firstAt.day == 1),
        isTrue,
      );
    });

    test('disabled, or an empty window, gives nothing', () {
      expect(
        planNotifications(
          now: at(7),
          settings: s.copyWith(hydrationEnabled: false),
          trainingDays: [],
          completedDays: {},
        ),
        isEmpty,
      );
    });

    test('ids are unique', () {
      final l = planNotifications(
        now: at(7),
        settings: s,
        trainingDays: [1, 3, 5],
        completedDays: {},
      );
      expect(l.map((n) => n.id).toSet().length, l.length);
    });
  });

  group('workout', () {
    test('weekly on each training day at 17:00, on the right weekday', () {
      final l = workout(
        planNotifications(
          now: at(9),
          settings: s,
          trainingDays: [1, 3, 5], // Mon, Wed, Fri
          completedDays: {},
        ),
      );
      expect(l.length, 3);
      expect(l.every((n) => n.weekly && n.firstAt.hour == 17), isTrue);
      expect(l.map((n) => n.firstAt.weekday).toList()..sort(), [1, 3, 5]);
      // Today (Monday) is still ahead at 17:00 and not done.
      expect(l.firstWhere((n) => n.firstAt.weekday == 1).firstAt.day, 30);
      // Wednesday is 2 December.
      expect(l.firstWhere((n) => n.firstAt.weekday == 3).firstAt.day, 2);
    });

    test('today is skipped when the workout is already done', () {
      final l = workout(
        planNotifications(
          now: at(9),
          settings: s,
          trainingDays: [1, 3],
          completedDays: {1},
        ),
      );
      final mon = l.firstWhere((n) => n.firstAt.weekday == 1);
      expect(mon.firstAt, DateTime(2026, 12, 7, 17)); // next Monday
    });

    test('today is skipped when 17:00 has passed', () {
      final l = workout(
        planNotifications(
          now: at(18),
          settings: s,
          trainingDays: [1],
          completedDays: {},
        ),
      );
      expect(l.single.firstAt, DateTime(2026, 12, 7, 17));
    });

    test('disabled gives nothing', () {
      expect(
        workout(
          planNotifications(
            now: at(9),
            settings: s.copyWith(workoutEnabled: false),
            trainingDays: [1, 3],
            completedDays: {},
          ),
        ),
        isEmpty,
      );
    });

    test('ignores invalid weekdays', () {
      expect(
        workout(
          planNotifications(
            now: at(9),
            settings: s,
            trainingDays: [0, 8, -1],
            completedDays: {},
          ),
        ),
        isEmpty,
      );
    });
  });

  test('signature changes when anything changes', () {
    final a = planNotifications(
      now: at(7),
      settings: s,
      trainingDays: [1],
      completedDays: {},
    );
    final b = planNotifications(
      now: at(7),
      settings: s,
      trainingDays: [1],
      completedDays: {},
    );
    final c = planNotifications(
      now: at(7),
      settings: s,
      trainingDays: [1],
      completedDays: {1},
    );
    String sig(List<PlannedNotification> l) =>
        (l.map((n) => n.signature).toList()..sort()).join(';');
    expect(sig(a), sig(b));
    expect(sig(a), isNot(sig(c)));
  });
}
