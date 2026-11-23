import '../core/utils/json_utils.dart';

/// Data the Progress screen analyses. Plain Dart so it can be filled from the
/// backend later (WorkoutLog, NutritionLog, Profile...) without touching UI.
enum GoalType { buildMuscle, loseFat, getStronger, stayActive }

extension GoalTypeLabel on GoalType {
  String get label => switch (this) {
        GoalType.buildMuscle => 'Build muscle',
        GoalType.loseFat => 'Lose fat',
        GoalType.getStronger => 'Get stronger',
        GoalType.stayActive => 'Stay active',
      };
}

class WeightEntry {
  final DateTime date;
  final double kg;
  const WeightEntry(this.date, this.kg);
  factory WeightEntry.fromJson(Map<String, dynamic> j) =>
      WeightEntry(asDate(j['date']), asDouble(j['kg']));
}

class LiftSession {
  final DateTime date;
  final double kg;
  final int reps;
  const LiftSession(this.date, this.kg, this.reps);
  factory LiftSession.fromJson(Map<String, dynamic> j) =>
      LiftSession(asDate(j['date']), asDouble(j['kg']), asInt(j['reps']));

  /// Estimated one-rep max (Epley formula).
  double get e1rm => reps <= 1 ? kg : kg * (1 + reps / 30);
}

class LiftHistory {
  final String name;
  final List<LiftSession> sessions; // oldest -> newest
  const LiftHistory(this.name, this.sessions);
  factory LiftHistory.fromJson(Map<String, dynamic> j) => LiftHistory(
      asString(j['name']),
      [for (final s in asObjects(j['sessions'])) LiftSession.fromJson(s)]
        ..sort((a, b) => a.date.compareTo(b.date)));
}

class ProgressData {
  final GoalType goal;
  final double? targetWeightKg;
  final List<WeightEntry> weights; // oldest -> newest

  /// Training volume (kg lifted) per day, Mon..Sun.
  final List<double> volumeThisWeek;
  final List<double> volumePrevWeek;
  final int plannedSessions;
  final int completedSessions;
  final List<LiftHistory> lifts;

  /// Last 7 days.
  final double caloriesTarget;
  final List<double> caloriesLast7;
  final double proteinTarget;
  final List<double> proteinLast7;
  final double waterGoalL;
  final List<double> waterLast7;

  const ProgressData({
    required this.goal,
    this.targetWeightKg,
    required this.weights,
    required this.volumeThisWeek,
    required this.volumePrevWeek,
    required this.plannedSessions,
    required this.completedSessions,
    required this.lifts,
    required this.caloriesTarget,
    required this.caloriesLast7,
    required this.proteinTarget,
    required this.proteinLast7,
    required this.waterGoalL,
    required this.waterLast7,
  });

  factory ProgressData.fromJson(Map<String, dynamic> j) {
    List<double> seven(Object? v) {
      final l = asDoubles(v);
      return [for (var i = 0; i < 7; i++) i < l.length ? l[i] : 0.0];
    }

    return ProgressData(
      goal: parseEnum(GoalType.values, j['goal'], GoalType.buildMuscle),
      targetWeightKg:
          j['targetWeightKg'] == null ? null : asDouble(j['targetWeightKg']),
      weights: [for (final w in asObjects(j['weights'])) WeightEntry.fromJson(w)]
        ..sort((a, b) => a.date.compareTo(b.date)),
      volumeThisWeek: seven(j['volumeThisWeek']),
      volumePrevWeek: seven(j['volumePrevWeek']),
      plannedSessions: asInt(j['plannedSessions']),
      completedSessions: asInt(j['completedSessions']),
      lifts: [for (final l in asObjects(j['lifts'])) LiftHistory.fromJson(l)],
      caloriesTarget: asDouble(j['caloriesTarget']),
      caloriesLast7: seven(j['caloriesLast7']),
      proteinTarget: asDouble(j['proteinTarget']),
      proteinLast7: seven(j['proteinLast7']),
      waterGoalL: asDouble(j['waterGoalL']),
      waterLast7: seven(j['waterLast7']),
    );
  }

  /// Empty state for a brand-new account.
  factory ProgressData.empty() => ProgressData(
        goal: GoalType.buildMuscle,
        weights: const [],
        volumeThisWeek: List.filled(7, 0),
        volumePrevWeek: List.filled(7, 0),
        plannedSessions: 0,
        completedSessions: 0,
        lifts: const [],
        caloriesTarget: 0,
        caloriesLast7: List.filled(7, 0),
        proteinTarget: 0,
        proteinLast7: List.filled(7, 0),
        waterGoalL: 0,
        waterLast7: List.filled(7, 0),
      );
}
