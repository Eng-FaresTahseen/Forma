import '../core/sync/sync_engine.dart';
import '../models/workout_models.dart';
import 'workout_local_store.dart';
import 'workout_repository.dart';

/// Outbox operation kinds for the workout feature, and how each one is sent.
///
/// Payloads refer to exercises by the id the app knew when the change was
/// made (a `local...` id until the server created it); [WorkoutLocalStore]
/// translates it to the server id when the operation is finally sent.
abstract final class WorkoutOps {
  static const add = 'workout.plan.add'; // {id, exerciseName, day, sets}
  static const sets = 'workout.plan.sets'; // {id, sets}
  static const move = 'workout.plan.move'; // {id, day}
  static const remove = 'workout.plan.remove'; // {id}
  static const reorder = 'workout.plan.reorder'; // {day, ids}
  static const log = 'workout.log'; // WorkoutSessionLog.toJson()

  static void register(
    SyncEngine sync,
    WorkoutRepository repo,
    WorkoutLocalStore store,
  ) {
    // Resolves an id; null means "the exercise never reached the server".
    Future<String?> server(String id) async {
      final mapped = await store.serverId(id);
      if (mapped != null) return mapped;
      return isLocalId(id) ? null : id;
    }

    List<PlannedSet> setsOf(Object? raw) => [
      for (final s in (raw as List? ?? const []))
        PlannedSet.fromJson(Map<String, dynamic>.from(s as Map)),
    ];

    sync.register(add, (op) async {
      final p = op.payload;
      final saved = await repo.addExercise(
        p['exerciseName'] as String,
        p['day'] as int,
        setsOf(p['sets']),
        key: op.opKey,
      );
      // A server answer without an id cannot be mapped; the next refresh
      // brings the real ids, so skip instead of storing an empty one.
      if (saved.id.isNotEmpty) await store.mapId(p['id'] as String, saved.id);
    });

    sync.register(sets, (op) async {
      final id = await server(op.payload['id'] as String);
      if (id == null) return;
      await repo.updateExercise(
        id,
        sets: setsOf(op.payload['sets']),
        key: op.opKey,
      );
    });

    sync.register(move, (op) async {
      final id = await server(op.payload['id'] as String);
      if (id == null) return;
      await repo.updateExercise(
        id,
        day: op.payload['day'] as int,
        key: op.opKey,
      );
    });

    sync.register(remove, (op) async {
      final id = await server(op.payload['id'] as String);
      if (id == null) return;
      await repo.removeExercise(id, key: op.opKey);
    });

    sync.register(reorder, (op) async {
      final ids = <String>[];
      for (final raw in (op.payload['ids'] as List)) {
        final id = await server(raw as String);
        if (id != null) ids.add(id);
      }
      if (ids.isEmpty) return;
      await repo.reorderDay(op.payload['day'] as int, ids, key: op.opKey);
    });

    sync.register(log, (op) async {
      await repo.saveLog(op.payload, key: op.opKey);
    });
  }
}

/// Ids made on the phone before the server knew the exercise.
bool isLocalId(String id) => id.startsWith('local');
