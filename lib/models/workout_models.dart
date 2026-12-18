import '../core/l10n/app_locale.dart';
import '../core/utils/text_direction_utils.dart';
import 'dart:math' as math;

import '../core/utils/day_codec.dart';
import '../core/utils/json_utils.dart';

/// Mirrors the backend shape:
///   WorkoutPlan -> exercises -> sets -> (reps, weight)
///
/// Each plan exercise also carries a `day` (1 = Mon ... 7 = Sun) so the app
/// can show a weekly schedule. If the backend stores the schedule somewhere
/// else, only [PlannedExercise.day] needs to be mapped.
const kDayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const kDayFull = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String formatKg(double v) {
  final s = v.toStringAsFixed(1);
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

enum MovementPattern { push, pull, legs, core }

enum MuscleGroup {
  chest('Chest'),
  back('Back'),
  shoulders('Shoulders'),
  biceps('Biceps'),
  triceps('Triceps'),
  quads('Quads'),
  hamstrings('Hamstrings'),
  glutes('Glutes'),
  calves('Calves'),
  core('Core');

  final String _label;
  const MuscleGroup(this._label);

  String get label => _label.tr;

  MovementPattern get pattern => switch (this) {
    MuscleGroup.chest ||
    MuscleGroup.shoulders ||
    MuscleGroup.triceps => MovementPattern.push,
    MuscleGroup.back || MuscleGroup.biceps => MovementPattern.pull,
    MuscleGroup.quads ||
    MuscleGroup.hamstrings ||
    MuscleGroup.glutes ||
    MuscleGroup.calves => MovementPattern.legs,
    MuscleGroup.core => MovementPattern.core,
  };
}

enum Equipment {
  barbell('Barbell'),
  dumbbell('Dumbbells'),
  machine('Machine'),
  cable('Cable'),
  bodyweight('Bodyweight');

  final String _label;
  const Equipment(this._label);

  String get label => _label.tr;
}

/// An exercise from the library (what the backend calls an Exercise).
class ExerciseDef {
  final String id;
  final String name;
  final MuscleGroup primary;
  final Equipment equipment;
  final bool compound;
  const ExerciseDef(
    this.id,
    this.name,
    this.primary,
    this.equipment, {
    this.compound = false,
  });

  /// The database stores only the exercise NAME (table workout_exercises,
  /// column exercise_name). Known names use the built-in definition (muscle,
  /// equipment); an unknown name still works, it just has no muscle info.
  factory ExerciseDef.fromJson(Map<String, dynamic> j) {
    final name = asString(j['exerciseName'] ?? j['name']).trim();
    final known = ExerciseLibrary.maybeByName(name);
    if (known != null) return known;
    return ExerciseDef(
      name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
      name.isEmpty ? 'Exercise' : name,
      parseEnum(MuscleGroup.values, j['muscle'], MuscleGroup.core),
      parseEnum(Equipment.values, j['equipment'], Equipment.bodyweight),
      compound: asBool(j['compound']),
    );
  }

  /// Sensible starting sets for a newly added exercise.
  List<PlannedSet> get defaultSets {
    final reps = compound
        ? (equipment == Equipment.barbell ? 8 : 10)
        : (primary == MuscleGroup.calves || primary == MuscleGroup.core
              ? 15
              : 12);
    final count = compound ? 4 : 3;
    return List.generate(count, (_) => PlannedSet(reps, 0));
  }
}

class PlannedSet {
  final int reps;
  final double weightKg;
  const PlannedSet(this.reps, this.weightKg);

  PlannedSet copyWith({int? reps, double? weightKg}) =>
      PlannedSet(reps ?? this.reps, weightKg ?? this.weightKg);

  factory PlannedSet.fromJson(Map<String, dynamic> j) =>
      PlannedSet(asInt(j['reps']), asDouble(j['weightKg']));

  Map<String, dynamic> toJson() => {'reps': reps, 'weightKg': weightKg};
}

class PlannedExercise {
  final String id; // local id until the backend assigns one
  final ExerciseDef exercise;
  final List<PlannedSet> sets;
  final int day; // 1..7

  const PlannedExercise({
    required this.id,
    required this.exercise,
    required this.sets,
    required this.day,
  });

  PlannedExercise copyWith({String? id, List<PlannedSet>? sets, int? day}) =>
      PlannedExercise(
        id: id ?? this.id,
        exercise: exercise,
        sets: sets ?? this.sets,
        day: day ?? this.day,
      );

  factory PlannedExercise.fromJson(Map<String, dynamic> j) => PlannedExercise(
    id: asString(j['id']),
    exercise: ExerciseDef.fromJson(j),
    day: asInt(j['day'], 1).clamp(1, 7).toInt(),
    sets: [for (final s in asObjects(j['sets'])) PlannedSet.fromJson(s)],
  );

  /// "4 x 8" when every set has the same reps, otherwise "4 sets".
  String get setsLabel {
    if (sets.isEmpty) return 'No sets'.tr;
    final r = sets.first.reps;
    return sets.every((s) => s.reps == r)
        ? (AppLocale.isArabic
            ? ltrIsolate('${sets.length} × $r')
            : '${sets.length} x $r')
        : l10n('${sets.length} sets', '${sets.length} مجموعات');
  }

  double get topWeight =>
      sets.fold<double>(0, (m, s) => math.max(m, s.weightKg));

  String get weightLabel {
    if (topWeight > 0) return l10n('${formatKg(topWeight)} kg', '${formatKg(topWeight)} كجم');
    return exercise.equipment == Equipment.bodyweight
        ? 'Bodyweight'.tr
        : 'Add weight'.tr;
  }
}

class WorkoutPlan {
  final String name;
  final List<PlannedExercise> exercises;
  const WorkoutPlan({required this.name, required this.exercises});

  /// Order inside each day is the order of the list (server `position`).
  /// Server shape (tables workout_plans > workout_days > workout_exercises >
  /// workout_sets): {name, days:[{dayNumber, exercises:[{id, exerciseName,
  /// sets:[{reps, weightKg}]}]}]}. dayNumber: 0 = Saturday ... 6 = Friday (converted here to
  /// the app's 1 = Monday ... 7 = Sunday).
  /// The app keeps a flat list where each exercise knows its day.
  factory WorkoutPlan.fromJson(Map<String, dynamic> j) {
    final days = asObjects(j['days']);
    int wd(Map<String, dynamic> d) => weekdayFromServer(asInt(d['dayNumber']));
    days.sort((a, b) => wd(a).compareTo(wd(b)));
    return WorkoutPlan(
      name: asString(j['name'], 'My plan'),
      exercises: [
        for (final d in days)
          for (final e in asObjects(d['exercises']))
            PlannedExercise.fromJson({...e, 'day': wd(d)}),
      ],
    );
  }

  factory WorkoutPlan.empty() =>
      const WorkoutPlan(name: 'My plan', exercises: []);

  WorkoutPlan copyWith({String? name, List<PlannedExercise>? exercises}) =>
      WorkoutPlan(
        name: name ?? this.name,
        exercises: exercises ?? this.exercises,
      );

  List<PlannedExercise> exercisesOn(int day) =>
      exercises.where((e) => e.day == day).toList();

  int setsOn(int day) => exercisesOn(day).fold(0, (n, e) => n + e.sets.length);

  int get totalSets => exercises.fold(0, (n, e) => n + e.sets.length);

  /// Rough session length: ~2.5 min per set plus a short warm-up.
  int minutesOn(int day) {
    final s = setsOn(day);
    if (s == 0) return 0;
    return (((s * 2.5) + 5) / 5).round() * 5;
  }

  /// Days (1..7) that have at least one exercise, in week order.
  List<int> get trainingDays => [
    for (var d = 1; d <= 7; d++)
      if (exercisesOn(d).isNotEmpty) d,
  ];

  bool isTrainingDay(int day) => exercisesOn(day).isNotEmpty;

  /// Next training day after [from], wrapping around the week.
  int? nextTrainingDay(int from) {
    for (var i = 1; i <= 7; i++) {
      final d = ((from - 1 + i) % 7) + 1;
      if (d != from && isTrainingDay(d)) return d;
    }
    return null;
  }

  /// Sets per week for each muscle (primary muscle only).
  Map<MuscleGroup, int> get setsPerMuscle {
    final m = <MuscleGroup, int>{};
    for (final e in exercises) {
      m[e.exercise.primary] = (m[e.exercise.primary] ?? 0) + e.sets.length;
    }
    return m;
  }

  Map<MovementPattern, int> patternSetsOn(int day) {
    final m = <MovementPattern, int>{};
    for (final e in exercisesOn(day)) {
      final p = e.exercise.primary.pattern;
      m[p] = (m[p] ?? 0) + e.sets.length;
    }
    return m;
  }

  Map<MovementPattern, int> get patternSets {
    final m = <MovementPattern, int>{};
    for (final e in exercises) {
      final p = e.exercise.primary.pattern;
      m[p] = (m[p] ?? 0) + e.sets.length;
    }
    return m;
  }

  /// Auto-name for a day, from what is in it: "Push Day", "Leg Day"...
  String dayTitle(int day) {
    final p = patternSetsOn(day);
    final total = p.values.fold(0, (a, b) => a + b);
    if (total == 0) return 'Rest day'.tr;
    double share(MovementPattern k) => (p[k] ?? 0) / total;
    if (share(MovementPattern.legs) >= 0.6) return 'Leg Day'.tr;
    if (share(MovementPattern.push) >= 0.6) return 'Push Day'.tr;
    if (share(MovementPattern.pull) >= 0.6) return 'Pull Day'.tr;
    final legs = p[MovementPattern.legs] ?? 0;
    final upper =
        (p[MovementPattern.push] ?? 0) + (p[MovementPattern.pull] ?? 0);
    if (legs == 0 && upper > 0) return 'Upper Body'.tr;
    if (legs > 0 && upper > 0) return 'Full Body'.tr;
    return 'Workout'.tr;
  }

  /// Muscles trained that day, most sets first.
  List<MuscleGroup> topMuscles(int day, {int n = 3}) {
    final m = <MuscleGroup, int>{};
    for (final e in exercisesOn(day)) {
      m[e.exercise.primary] = (m[e.exercise.primary] ?? 0) + e.sets.length;
    }
    final keys = m.keys.toList()..sort((a, b) => m[b]!.compareTo(m[a]!));
    return keys.take(n).toList();
  }

  String daySubtitle(int day) => topMuscles(day).map((m) => m.label).join(', ');
}

/// Built-in exercise library (the backend's Exercise table, for now).
class ExerciseLibrary {
  ExerciseLibrary._();

  static const all = <ExerciseDef>[
    // Chest
    ExerciseDef(
      'bench_press',
      'Barbell Bench Press',
      MuscleGroup.chest,
      Equipment.barbell,
      compound: true,
    ),
    ExerciseDef(
      'incline_db_press',
      'Incline Dumbbell Press',
      MuscleGroup.chest,
      Equipment.dumbbell,
      compound: true,
    ),
    ExerciseDef(
      'db_bench',
      'Dumbbell Bench Press',
      MuscleGroup.chest,
      Equipment.dumbbell,
      compound: true,
    ),
    ExerciseDef(
      'machine_chest_press',
      'Machine Chest Press',
      MuscleGroup.chest,
      Equipment.machine,
    ),
    ExerciseDef('cable_fly', 'Cable Fly', MuscleGroup.chest, Equipment.cable),
    ExerciseDef(
      'push_up',
      'Push-ups',
      MuscleGroup.chest,
      Equipment.bodyweight,
      compound: true,
    ),
    // Back
    ExerciseDef(
      'pull_up',
      'Pull-ups',
      MuscleGroup.back,
      Equipment.bodyweight,
      compound: true,
    ),
    ExerciseDef(
      'barbell_row',
      'Barbell Row',
      MuscleGroup.back,
      Equipment.barbell,
      compound: true,
    ),
    ExerciseDef(
      'lat_pulldown',
      'Lat Pulldown',
      MuscleGroup.back,
      Equipment.cable,
      compound: true,
    ),
    ExerciseDef(
      'seated_row',
      'Seated Cable Row',
      MuscleGroup.back,
      Equipment.cable,
    ),
    ExerciseDef(
      'db_row',
      'One-arm Dumbbell Row',
      MuscleGroup.back,
      Equipment.dumbbell,
      compound: true,
    ),
    // Shoulders
    ExerciseDef(
      'ohp',
      'Overhead Press',
      MuscleGroup.shoulders,
      Equipment.barbell,
      compound: true,
    ),
    ExerciseDef(
      'db_shoulder_press',
      'Dumbbell Shoulder Press',
      MuscleGroup.shoulders,
      Equipment.dumbbell,
      compound: true,
    ),
    ExerciseDef(
      'lateral_raise',
      'Lateral Raise',
      MuscleGroup.shoulders,
      Equipment.dumbbell,
    ),
    ExerciseDef(
      'face_pull',
      'Face Pull',
      MuscleGroup.shoulders,
      Equipment.cable,
    ),
    // Arms
    ExerciseDef(
      'barbell_curl',
      'Barbell Curl',
      MuscleGroup.biceps,
      Equipment.barbell,
    ),
    ExerciseDef(
      'hammer_curl',
      'Hammer Curl',
      MuscleGroup.biceps,
      Equipment.dumbbell,
    ),
    ExerciseDef(
      'triceps_pushdown',
      'Triceps Pushdown',
      MuscleGroup.triceps,
      Equipment.cable,
    ),
    ExerciseDef(
      'skull_crusher',
      'Skull Crusher',
      MuscleGroup.triceps,
      Equipment.barbell,
    ),
    ExerciseDef(
      'dips',
      'Dips',
      MuscleGroup.triceps,
      Equipment.bodyweight,
      compound: true,
    ),
    // Legs
    ExerciseDef(
      'squat',
      'Barbell Squat',
      MuscleGroup.quads,
      Equipment.barbell,
      compound: true,
    ),
    ExerciseDef(
      'leg_press',
      'Leg Press',
      MuscleGroup.quads,
      Equipment.machine,
      compound: true,
    ),
    ExerciseDef(
      'goblet_squat',
      'Goblet Squat',
      MuscleGroup.quads,
      Equipment.dumbbell,
      compound: true,
    ),
    ExerciseDef(
      'lunge',
      'Walking Lunge',
      MuscleGroup.quads,
      Equipment.dumbbell,
      compound: true,
    ),
    ExerciseDef(
      'leg_extension',
      'Leg Extension',
      MuscleGroup.quads,
      Equipment.machine,
    ),
    ExerciseDef(
      'rdl',
      'Romanian Deadlift',
      MuscleGroup.hamstrings,
      Equipment.barbell,
      compound: true,
    ),
    ExerciseDef(
      'leg_curl',
      'Leg Curl',
      MuscleGroup.hamstrings,
      Equipment.machine,
    ),
    ExerciseDef(
      'hip_thrust',
      'Hip Thrust',
      MuscleGroup.glutes,
      Equipment.barbell,
      compound: true,
    ),
    ExerciseDef(
      'glute_bridge',
      'Glute Bridge',
      MuscleGroup.glutes,
      Equipment.bodyweight,
    ),
    ExerciseDef(
      'calf_raise',
      'Standing Calf Raise',
      MuscleGroup.calves,
      Equipment.machine,
    ),
    // Core
    ExerciseDef('plank', 'Plank', MuscleGroup.core, Equipment.bodyweight),
    ExerciseDef(
      'cable_crunch',
      'Cable Crunch',
      MuscleGroup.core,
      Equipment.cable,
    ),
    ExerciseDef(
      'hanging_leg_raise',
      'Hanging Leg Raise',
      MuscleGroup.core,
      Equipment.bodyweight,
    ),
  ];

  static ExerciseDef byId(String id) => all.firstWhere((e) => e.id == id);

  static ExerciseDef? maybeByName(String name) {
    final n = name.trim().toLowerCase();
    for (final e in all) {
      if (e.name.toLowerCase() == n) return e;
    }
    return null;
  }

  static ExerciseDef? maybeById(String id) {
    for (final e in all) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Best exercise for [muscle] that is not already in [taken] and passes
  /// [available]. Compound lifts come first in the list, so they win.
  static ExerciseDef? suggestFor(
    MuscleGroup muscle, {
    Set<String> taken = const {},
    bool Function(ExerciseDef)? available,
  }) {
    for (final e in all) {
      if (e.primary != muscle || taken.contains(e.id)) continue;
      if (available != null && !available(e)) continue;
      return e;
    }
    return null;
  }
}

/// A replacement the server suggests for an exercise (swap screen).
class ExerciseAlternative {
  final ExerciseDef exercise;
  final String note; // "Closest movement. Try 3 x 10."
  final String match; // "94% match"
  const ExerciseAlternative(this.exercise, this.note, this.match);

  String get name => exercise.name;
  String get equipment => exercise.equipment.label;

  factory ExerciseAlternative.fromJson(Map<String, dynamic> j) {
    final pct = j['matchPercent'];
    return ExerciseAlternative(
      ExerciseDef.fromJson(j),
      asString(j['note']),
      pct == null ? '' : l10n('${asInt(pct)}% match', '${asInt(pct)}% تطابق'),
    );
  }
}

/// What the user actually did in one exercise during a session.
class LoggedExercise {
  final ExerciseDef exercise;
  final List<PlannedSet> sets; // only the sets that were completed
  const LoggedExercise(this.exercise, this.sets);

  Map<String, dynamic> toJson() => {
    'exerciseName': exercise.name,
    'sets': [for (final s in sets) s.toJson()],
  };
}

/// Body of POST /api/workout/logs.
class WorkoutSessionLog {
  final String? title;
  final DateTime date; // the moment the workout ended (local time)
  final int durationSeconds;
  final List<LoggedExercise> exercises;
  const WorkoutSessionLog({
    this.title,
    required this.date,
    required this.durationSeconds,
    required this.exercises,
  });

  double get volumeKg => exercises.fold(
    0.0,
    (t, e) => t + e.sets.fold(0.0, (a, s) => a + s.reps * s.weightKg),
  );
  int get setCount => exercises.fold(0, (t, e) => t + e.sets.length);

  /// The server writes one workout_logs row per set (exercise name, order,
  /// set number, reps, weight). Only the day name and the time are needed
  /// besides the sets. [durationSeconds] is not stored, it is echoed back.
  Map<String, dynamic> toJson() => {
    'workoutDayName': title ?? 'Workout',
    // Fixed when the workout ends, NOT when it is sent, so a session
    // saved offline keeps its real time.
    'performedAt': date.toUtc().toIso8601String(),
    'date': dateKey(date),
    'durationSeconds': durationSeconds,
    'exercises': [for (final e in exercises) e.toJson()],
  };
}

/// Server answer to a saved session. Totals are computed by the server so
/// they match what Progress shows later.
class WorkoutLogResult {
  final double volumeKg;
  final int sets;
  final int durationSeconds;
  final List<String> newPrs; // exercise names that set a record
  final int streakDays;
  const WorkoutLogResult({
    required this.volumeKg,
    required this.sets,
    required this.durationSeconds,
    required this.newPrs,
    required this.streakDays,
  });

  factory WorkoutLogResult.fromJson(Map<String, dynamic> j) => WorkoutLogResult(
    volumeKg: asDouble(j['volumeKg']),
    sets: asInt(j['sets']),
    durationSeconds: asInt(j['durationSeconds']),
    newPrs: [
      for (final p in (j['newPrs'] is List ? j['newPrs'] as List : const []))
        '$p',
    ],
    streakDays: asInt(j['streakDays']),
  );
}

/// GET /api/workout/stats
///
/// Streak rule (shared by server and app): sessions count towards the
/// streak while the gap between two sessions is at most 2 calendar days
/// (one rest day is allowed). The streak is 0 when the last session is
/// older than that.
class WorkoutStats {
  final int streakDays;
  final int totalWorkouts;

  /// Weekdays (1 = Mon) already trained this week (week = Monday..Sunday).
  final Set<int> completedDaysThisWeek;

  /// `yyyy-MM-dd` (user's calendar) of the latest session, if any.
  final String? lastWorkoutDate;

  /// Day these numbers were computed on; lets the app notice that a stored
  /// "this week" belongs to a past week.
  final String? asOf;

  const WorkoutStats({
    this.streakDays = 0,
    this.totalWorkouts = 0,
    this.completedDaysThisWeek = const {},
    this.lastWorkoutDate,
    this.asOf,
  });

  factory WorkoutStats.fromJson(Map<String, dynamic> j) => WorkoutStats(
    streakDays: asInt(j['streakDays']),
    totalWorkouts: asInt(j['totalWorkouts']),
    completedDaysThisWeek: {
      for (final d
          in (j['completedDaysThisWeek'] is List
              ? j['completedDaysThisWeek'] as List
              : const []))
        weekdayFromServer(asInt(d)),
    },
    lastWorkoutDate: j['lastWorkoutDate'] is String
        ? j['lastWorkoutDate'] as String
        : null,
  );

  /// Local copy format (weekdays stay in the app's 1..7 numbering).
  factory WorkoutStats.fromCacheJson(Map<String, dynamic> j) => WorkoutStats(
    streakDays: asInt(j['streakDays']),
    totalWorkouts: asInt(j['totalWorkouts']),
    completedDaysThisWeek: {
      for (final d
          in (j['completedDays'] is List
              ? j['completedDays'] as List
              : const []))
        asInt(d),
    },
    lastWorkoutDate: j['lastWorkoutDate'] as String?,
    asOf: j['asOf'] as String?,
  );

  Map<String, dynamic> toCacheJson() => {
    'streakDays': streakDays,
    'totalWorkouts': totalWorkouts,
    'completedDays': completedDaysThisWeek.toList(),
    'lastWorkoutDate': lastWorkoutDate,
    'asOf': asOf,
  };

  WorkoutStats copyWith({String? asOf}) => WorkoutStats(
    streakDays: streakDays,
    totalWorkouts: totalWorkouts,
    completedDaysThisWeek: completedDaysThisWeek,
    lastWorkoutDate: lastWorkoutDate,
    asOf: asOf ?? this.asOf,
  );
}
