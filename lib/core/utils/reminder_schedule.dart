import '../l10n/app_locale.dart';
import 'reminders.dart';

/// One system notification the phone should deliver on a repeating schedule.
///
/// [firstAt] is the first delivery in the phone's local wall-clock time. After
/// that the OS repeats it: every day at the same time ([weekly] false) or
/// every week on the same weekday ([weekly] true).
class PlannedNotification {
  final int id;
  final ReminderKind kind;
  final DateTime firstAt;
  final bool weekly;
  final String title;
  final String body;

  const PlannedNotification({
    required this.id,
    required this.kind,
    required this.firstAt,
    required this.weekly,
    required this.title,
    required this.body,
  });

  /// Two plans with the same signature need no rescheduling.
  String get signature =>
      '$id|${firstAt.millisecondsSinceEpoch}|$weekly|$title|$body';
}

/// Notification ids: hydration 1000 + n, workout 2000 + weekday (1..7).
const hydrationIdBase = 1000;
const workoutIdBase = 2000;

/// How often the hydration reminder repeats inside the drinking window.
const hydrationEveryHours = 2;

/// Time of day (hour) of the workout reminder on training days.
const workoutReminderHour = 17;

/// Builds everything that should be scheduled right now. Pure function: no
/// clock, no plugin, no UI, so it can be unit tested.
///
///  * Hydration: a daily reminder every [hydrationEveryHours] hours from the
///    start of the window up to (not including) its end.
///  * Workout: a weekly reminder at [workoutReminderHour] on each training day
///    ([trainingDays] use Dart weekdays, 1 = Monday ... 7 = Sunday). If today's
///    workout is already done (or the time has passed) the first one is next
///    week, so finished workouts are not nagged about.
///
/// A system notification cannot look at live data (how much water was drunk),
/// so these are fixed reminders. The smarter "you are behind" card still shows
/// on Home while the app is open.
List<PlannedNotification> planNotifications({
  required DateTime now,
  required ReminderSettings settings,
  required Iterable<int> trainingDays,
  required Set<int> completedDays,
}) {
  final out = <PlannedNotification>[];

  if (settings.hydrationEnabled) {
    var n = 0;
    for (
      var h = settings.startHour;
      h < settings.endHour && h < 24;
      h += hydrationEveryHours
    ) {
      var at = DateTime(now.year, now.month, now.day, h);
      if (!at.isAfter(now)) at = DateTime(now.year, now.month, now.day + 1, h);
      out.add(
        PlannedNotification(
          id: hydrationIdBase + n++,
          kind: ReminderKind.hydration,
          firstAt: at,
          weekly: false,
          title: 'Time for some water'.tr,
          body: 'Have a glass of water and log it in Forma.'.tr,
        ),
      );
    }
  }

  if (settings.workoutEnabled) {
    final days = trainingDays.where((d) => d >= 1 && d <= 7).toSet().toList()
      ..sort();
    for (final w in days) {
      final ahead = (w - now.weekday) % 7; // 0 = today
      var at = DateTime(
        now.year,
        now.month,
        now.day + ahead,
        workoutReminderHour,
      );
      final todayDone = ahead == 0 && completedDays.contains(w);
      if (ahead == 0 && (todayDone || !at.isAfter(now))) {
        at = DateTime(now.year, now.month, now.day + 7, workoutReminderHour);
      }
      out.add(
        PlannedNotification(
          id: workoutIdBase + w,
          kind: ReminderKind.workout,
          firstAt: at,
          weekly: true,
          title: 'Workout time'.tr,
          body: 'Your workout is planned for today. There is still time to fit it in.'.tr,
        ),
      );
    }
  }

  return out;
}
