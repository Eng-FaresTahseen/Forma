import '../../models/workout_models.dart';
import 'json_utils.dart';

/// On-device versions of what the server computes after a workout, so the
/// "Workout complete" screen, streak and weekly dots work offline.
/// Pure functions (no I/O): easy to test.

DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

int _daysBetween(DateTime a, DateTime b) =>
    _dayOnly(b).difference(_dayOnly(a)).inDays;

DateTime _mondayOf(DateTime d) =>
    _dayOnly(d).subtract(Duration(days: d.weekday - 1));

/// Stored stats viewed "today": an old week's dots and a broken streak are
/// reset, everything else is kept.
WorkoutStats statsForToday(WorkoutStats s, DateTime now) {
  var days = s.completedDaysThisWeek;
  final asOf = s.asOf == null ? null : DateTime.tryParse(s.asOf!);
  if (asOf != null && _mondayOf(asOf) != _mondayOf(now)) days = const {};

  var streak = s.streakDays;
  final last = s.lastWorkoutDate == null
      ? null
      : DateTime.tryParse(s.lastWorkoutDate!);
  if (last != null && _daysBetween(last, now) > 2) streak = 0;

  return WorkoutStats(
    streakDays: streak,
    totalWorkouts: s.totalWorkouts,
    completedDaysThisWeek: days,
    lastWorkoutDate: s.lastWorkoutDate,
    asOf: dateKey(now),
  );
}

/// Stats after the user finished a session at [when].
WorkoutStats statsAfterSession(WorkoutStats before, DateTime when) {
  final s = statsForToday(before, when);
  final last = s.lastWorkoutDate == null
      ? null
      : DateTime.tryParse(s.lastWorkoutDate!);
  final gap = last == null ? null : _daysBetween(last, when);

  final int streak;
  if (gap == null || gap > 2) {
    streak = 1;
  } else if (gap == 0) {
    streak = s.streakDays < 1 ? 1 : s.streakDays;
  } else {
    streak = s.streakDays + 1;
  }

  return WorkoutStats(
    streakDays: streak,
    totalWorkouts: s.totalWorkouts + 1,
    completedDaysThisWeek: {...s.completedDaysThisWeek, when.weekday},
    lastWorkoutDate: dateKey(when),
    asOf: dateKey(when),
  );
}

/// Heaviest weight lifted so far per exercise name.
typedef PersonalBests = Map<String, double>;

/// Returns the exercises that beat their previous best and records the new
/// bests in [bests]. A first-ever lift is not called a record (nothing to
/// beat), bodyweight work (0 kg) never is.
List<String> recordPersonalBests(
  PersonalBests bests,
  List<LoggedExercise> done,
) {
  final prs = <String>[];
  for (final e in done) {
    var top = 0.0;
    for (final s in e.sets) {
      if (s.weightKg > top) top = s.weightKg;
    }
    if (top <= 0) continue;
    final previous = bests[e.exercise.name];
    if (previous != null && top > previous) prs.add(e.exercise.name);
    if (previous == null || top > previous) bests[e.exercise.name] = top;
  }
  return prs;
}
