import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/network/api_exception.dart';
import '../data/workout_repository.dart';
import '../models/workout_models.dart';
import 'load_status.dart';

/// Holds the user's plan and every edit to it.
///
/// Edits are OPTIMISTIC: the UI changes instantly, then the change is sent
/// to the server through ONE sequential queue (so "add" always finishes
/// before "edit" or "delete" of the same item). Set edits are debounced so
/// tapping + / - quickly sends one request. If any request fails the plan is
/// reloaded from the server, so the screen never stays wrong.
class WorkoutPlanController extends ChangeNotifier {
  WorkoutPlanController(this._repo);
  final WorkoutRepository _repo;

  WorkoutPlan _plan = WorkoutPlan.empty();
  WorkoutStats _stats = const WorkoutStats();
  LoadStatus _status = LoadStatus.idle;
  String? _error;
  String? _syncError;

  int _uid = 0;
  final _idMap = <String, String>{}; // local id -> server id
  final _debounce = <String, Timer>{};
  Future<void> _queue = Future.value();
  bool _disposed = false;

  WorkoutPlan get plan => _plan;
  WorkoutStats get stats => _stats;
  LoadStatus get status => _status;
  String? get error => _error;

  /// Last background-sync problem (shown once as a message, then cleared).
  String? takeSyncError() {
    final e = _syncError;
    _syncError = null;
    return e;
  }

  Set<int> get completedDays => _stats.completedDaysThisWeek;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final t in _debounce.values) {
      t.cancel();
    }
    super.dispose();
  }

  Future<void> load() async {
    _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([_repo.plan(), _repo.stats()]);
      _plan = results[0] as WorkoutPlan;
      _stats = results[1] as WorkoutStats;
      _idMap.clear();
      _status = LoadStatus.ready;
    } on ApiException catch (e) {
      _error = e.message;
      _status = LoadStatus.error;
    }
    notifyListeners();
  }

  /// Refresh only the stats (after finishing a workout).
  Future<void> reloadStats() async {
    try {
      _stats = await _repo.stats();
      notifyListeners();
    } on ApiException {
      // keep the old numbers
    }
  }

  PlannedExercise? find(String id) {
    for (final e in _plan.exercises) {
      if (e.id == id) return e;
    }
    return null;
  }

  String _newId() => 'local${_uid++}';
  String _server(String id) => _idMap[id] ?? id;

  void _set(WorkoutPlan p) {
    _plan = p;
    notifyListeners();
  }

  void _enqueue(Future<void> Function() job) {
    _queue = _queue.then((_) async {
      if (_disposed) return;
      try {
        await job();
      } on ApiException catch (e) {
        _syncError = e.message;
        await load(); // resync with the truth
      } catch (_) {
        // Never let one unexpected error kill the queue for good.
        _syncError = 'Something went wrong.';
        await load();
      }
    });
  }

  // ── edits ───────────────────────────────────────────────────────────
  void addExercises(List<ExerciseDef> defs, int day) {
    if (defs.isEmpty) return;
    final added = [
      for (final d in defs)
        PlannedExercise(id: _newId(), exercise: d, sets: d.defaultSets, day: day)
    ];
    _set(_plan.copyWith(exercises: [..._plan.exercises, ...added]));

    for (final a in added) {
      _enqueue(() async {
        final current = find(a.id);
        if (current == null) return; // removed before it was sent
        final saved = await _repo.addExercise(
            current.exercise.id, current.day, current.sets);
        _idMap[a.id] = saved.id;
      });
    }
  }

  void remove(String id) {
    _debounce.remove(id)?.cancel();
    _set(_plan.copyWith(
        exercises: _plan.exercises.where((e) => e.id != id).toList()));
    _enqueue(() async {
      final sid = _idMap[id];
      if (sid == null && id.startsWith('local')) return; // never reached server
      await _repo.removeExercise(sid ?? id);
      _idMap.remove(id);
    });
  }

  void updateSets(String id, List<PlannedSet> sets) {
    _set(_plan.copyWith(exercises: [
      for (final e in _plan.exercises) e.id == id ? e.copyWith(sets: sets) : e
    ]));
    _debounce[id]?.cancel();
    _debounce[id] = Timer(const Duration(milliseconds: 600), () {
      _debounce.remove(id);
      _enqueue(() async {
        final e = find(id);
        if (e == null) return;
        await _repo.updateExercise(_server(id), sets: e.sets);
      });
    });
  }

  void moveToDay(String id, int day) {
    _set(_plan.copyWith(exercises: [
      for (final e in _plan.exercises) e.id == id ? e.copyWith(day: day) : e
    ]));
    _enqueue(() async {
      if (find(id) == null) return;
      await _repo.updateExercise(_server(id), day: day);
    });
  }

  /// Reorders inside one day. [newIndex] is the index after removal.
  void reorder(int day, int oldIndex, int newIndex) {
    final dayItems = _plan.exercisesOn(day);
    if (oldIndex < 0 ||
        oldIndex >= dayItems.length ||
        newIndex < 0 ||
        newIndex >= dayItems.length) {
      return;
    }
    final moved = dayItems.removeAt(oldIndex);
    dayItems.insert(newIndex, moved);

    final all = [..._plan.exercises];
    var k = 0;
    for (var i = 0; i < all.length; i++) {
      if (all[i].day == day) all[i] = dayItems[k++];
    }
    _set(_plan.copyWith(exercises: all));

    final order = [for (final e in dayItems) e.id];
    _enqueue(() async {
      await _repo.reorderDay(day, [for (final id in order) _server(id)]);
    });
  }
}
