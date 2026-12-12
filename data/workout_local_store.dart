import '../core/storage/kv_store.dart';
import '../core/utils/local_workout_stats.dart';
import '../models/workout_models.dart';

/// The phone's copy of everything workout related. Read first by the UI
/// (so it works offline), refreshed from the server when possible.
class WorkoutLocalStore {
  WorkoutLocalStore(this._kv);
  final KvStore _kv;

  static const _planKey = 'workout.plan';
  static const _statsKey = 'workout.stats';
  static const _idsKey = 'workout.ids';
  static const _bestsKey = 'workout.bests';

  // ── plan ────────────────────────────────────────────────────────────
  Future<WorkoutPlan?> loadPlan() async {
    final j = await _kv.getObject(_planKey);
    if (j == null) return null;
    return WorkoutPlan(
      name: j['name'] as String? ?? 'My plan',
      exercises: [
        for (final e in (j['exercises'] as List? ?? const []))
          PlannedExercise.fromJson(Map<String, dynamic>.from(e as Map))
      ],
    );
  }

  Future<void> savePlan(WorkoutPlan plan) => _kv.put(_planKey, {
        'name': plan.name,
        'exercises': [
          for (final e in plan.exercises)
            {
              'id': e.id,
              'exerciseName': e.exercise.name,
              'day': e.day, // app numbering 1..7
              'sets': [for (final s in e.sets) s.toJson()],
            }
        ],
      });

  // ── stats ───────────────────────────────────────────────────────────
  Future<WorkoutStats?> loadStats() async {
    final j = await _kv.getObject(_statsKey);
    return j == null ? null : WorkoutStats.fromCacheJson(j);
  }

  Future<void> saveStats(WorkoutStats s) => _kv.put(_statsKey, s.toCacheJson());

  // ── local id -> server id (survives restarts) ───────────────────────
  Future<Map<String, String>> _ids() async {
    final j = await _kv.getObject(_idsKey) ?? {};
    return {for (final e in j.entries) e.key: '${e.value}'};
  }

  Future<String?> serverId(String id) async => (await _ids())[id];

  Future<void> mapId(String localId, String serverId) async {
    final ids = await _ids();
    ids[localId] = serverId;
    await _kv.put(_idsKey, ids);
  }

  Future<void> clearIds() => _kv.remove(_idsKey);

  // ── personal bests (for local PR detection) ─────────────────────────
  Future<PersonalBests> loadBests() async {
    final j = await _kv.getObject(_bestsKey) ?? {};
    return {for (final e in j.entries) e.key: (e.value as num).toDouble()};
  }

  Future<void> saveBests(PersonalBests b) => _kv.put(_bestsKey, b);
}
