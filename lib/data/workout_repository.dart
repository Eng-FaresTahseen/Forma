import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/utils/day_codec.dart';
import '../core/utils/json_utils.dart';
import '../models/workout_models.dart';

/// /api/workout/*
///   GET    plan                                   -> WorkoutPlan
///   POST   plan/exercises   {exerciseName,day,sets[]} -> PlannedExercise
///   PUT    plan/exercises/{id} {day?,sets?}       -> PlannedExercise
///   DELETE plan/exercises/{id}                    -> 204
///   PUT    plan/days/{dayNumber}/order {entryIds[]} -> 204
///   (day numbers on the wire: 0 = Saturday ... 6 = Friday)
///   GET    alternatives?exerciseName=&reason=      -> [Alternative]
///   POST   logs             WorkoutSessionLog     -> WorkoutLogResult
///   GET    stats?offsetMinutes=120                -> WorkoutStats
class WorkoutRepository {
  WorkoutRepository(this._api);
  final ApiClient _api;

  Future<WorkoutPlan> plan() async => WorkoutPlan.fromJson(
    asObject(await _api.get(ApiConfig.url('workout', 'plan'))),
  );

  /// The `key` arguments are the outbox operation key: the server treats a
  /// repeated key as the same request (safe retries after a lost answer).
  Future<PlannedExercise> addExercise(
    String exerciseName,
    int day,
    List<PlannedSet> sets, {
    String? key,
  }) async => PlannedExercise.fromJson(
    asObject(
      await _api.post(
        ApiConfig.url('workout', 'plan/exercises'),
        idempotencyKey: key,
        body: {
          'exerciseName': exerciseName,
          'day': serverDay(day),
          'sets': [for (final s in sets) s.toJson()],
        },
      ),
    ),
  );

  Future<void> updateExercise(
    String id, {
    int? day,
    List<PlannedSet>? sets,
    String? key,
  }) => _api.put(
    ApiConfig.url('workout', 'plan/exercises/$id'),
    idempotencyKey: key,
    body: {
      if (day != null) 'day': serverDay(day),
      if (sets != null) 'sets': [for (final s in sets) s.toJson()],
    },
  );

  Future<void> removeExercise(String id, {String? key}) => _api.delete(
    ApiConfig.url('workout', 'plan/exercises/$id'),
    idempotencyKey: key,
  );

  Future<void> reorderDay(int day, List<String> entryIds, {String? key}) =>
      _api.put(
        ApiConfig.url('workout', 'plan/days/${serverDay(day)}/order'),
        idempotencyKey: key,
        body: {'entryIds': entryIds},
      );

  Future<List<ExerciseAlternative>> alternatives(
    String exerciseName, {
    String? reason,
  }) async {
    final r = await _api.get(
      ApiConfig.url('workout', 'alternatives'),
      query: {'exerciseName': exerciseName, 'reason': ?reason},
    );
    return [for (final j in asObjects(r)) ExerciseAlternative.fromJson(j)];
  }

  /// Sends a finished session (the JSON built by [WorkoutSessionLog.toJson]).
  Future<WorkoutLogResult> saveLog(
    Map<String, dynamic> body, {
    String? key,
  }) async => WorkoutLogResult.fromJson(
    asObject(
      await _api.post(
        ApiConfig.url('workout', 'logs'),
        body: body,
        idempotencyKey: key,
      ),
    ),
  );

  /// [offsetMinutes] = the phone's UTC offset, so "this week" and the streak
  /// use the user's calendar days (workout_logs only keep an instant).
  Future<WorkoutStats> stats() async => WorkoutStats.fromJson(
    asObject(
      await _api.get(
        ApiConfig.url('workout', 'stats'),
        query: {'offsetMinutes': utcOffsetMinutes()},
      ),
    ),
  );
}
