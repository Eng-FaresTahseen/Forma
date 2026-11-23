import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/utils/json_utils.dart';
import '../models/workout_models.dart';

/// /api/workout/*
///   GET    plan                                   -> WorkoutPlan
///   POST   plan/exercises   {exerciseCode,day,sets[]} -> PlannedExercise
///   PUT    plan/exercises/{id} {day?,sets?}       -> PlannedExercise
///   DELETE plan/exercises/{id}                    -> 204
///   PUT    plan/days/{day}/order {entryIds[]}     -> 204
///   GET    exercises/{code}/alternatives?reason=  -> [Alternative]
///   POST   logs             WorkoutSessionLog     -> WorkoutLogResult
///   GET    stats                                  -> WorkoutStats
class WorkoutRepository {
  WorkoutRepository(this._api);
  final ApiClient _api;

  Future<WorkoutPlan> plan() async => WorkoutPlan.fromJson(
      asObject(await _api.get(ApiConfig.url('workout', 'plan'))));

  Future<PlannedExercise> addExercise(
          String code, int day, List<PlannedSet> sets) async =>
      PlannedExercise.fromJson(asObject(await _api.post(
          ApiConfig.url('workout', 'plan/exercises'),
          body: {
            'exerciseCode': code,
            'day': day,
            'sets': [for (final s in sets) s.toJson()],
          })));

  Future<void> updateExercise(String id, {int? day, List<PlannedSet>? sets}) =>
      _api.put(ApiConfig.url('workout', 'plan/exercises/$id'), body: {
        'day': ?day,
        if (sets != null) 'sets': [for (final s in sets) s.toJson()],
      });

  Future<void> removeExercise(String id) =>
      _api.delete(ApiConfig.url('workout', 'plan/exercises/$id'));

  Future<void> reorderDay(int day, List<String> entryIds) => _api.put(
      ApiConfig.url('workout', 'plan/days/$day/order'),
      body: {'entryIds': entryIds});

  Future<List<ExerciseAlternative>> alternatives(String code,
      {String? reason}) async {
    final r = await _api.get(
        ApiConfig.url('workout', 'exercises/$code/alternatives'),
        query: {'reason': ?reason});
    return [for (final j in asObjects(r)) ExerciseAlternative.fromJson(j)];
  }

  Future<WorkoutLogResult> saveLog(WorkoutSessionLog log) async =>
      WorkoutLogResult.fromJson(asObject(
          await _api.post(ApiConfig.url('workout', 'logs'), body: log.toJson())));

  Future<WorkoutStats> stats() async => WorkoutStats.fromJson(
      asObject(await _api.get(ApiConfig.url('workout', 'stats'))));
}