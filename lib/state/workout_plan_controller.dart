import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/l10n/app_locale.dart';
import '../core/network/api_exception.dart';
import '../core/storage/outbox.dart';
import '../core/sync/drain_watcher.dart';
import '../core/sync/sync_engine.dart';
import '../core/utils/json_utils.dart';
import '../core/utils/local_workout_stats.dart';
import '../data/workout_local_store.dart';
import '../data/workout_repository.dart';
import '../data/workout_sync.dart';
import '../models/workout_models.dart';
import 'load_status.dart';

/// Holds the user's plan, their stats and every change to them.
///
/// Offline-first rules:
///  * The screen always shows the LOCAL copy (loaded from the phone first).
///  * Every edit changes the local copy at once, is saved on the phone and
///    put in the [SyncEngine] queue; nothing here waits for the network.
///  * The server copy is only applied when no change is waiting to be sent,
///    otherwise it would erase the user's unsent edits.
class WorkoutPlanController extends ChangeNotifier {
  WorkoutPlanController(this._repo, this._store, this._sync) {
    _drain = DrainWatcher(_sync, () => unawaited(refreshFromServer()));
    _sync.onDropped(_onDropped);
  }

  final WorkoutRepository _repo;
  final WorkoutLocalStore _store;
  final SyncEngine _sync;

  WorkoutPlan _plan = WorkoutPlan.empty();
  WorkoutStats _stats = const WorkoutStats();
  LoadStatus _status = LoadStatus.idle;
  String? _error;
  String? _syncError;
  late final DrainWatcher _drain;
  bool _disposed = false;

  int _uid = 0;
  final _debounce = <String, Timer>{};
  final Set<Future<void>> _pendingSetWrites = {};
  int _localMutationRevision = 0;
  int? _preparedRemoteActionRevision;

  WorkoutPlan get plan => _plan;
  WorkoutStats get stats => statsForToday(_stats, DateTime.now());
  LoadStatus get status => _status;
  String? get error => _error;
  Set<int> get completedDays => stats.completedDaysThisWeek;

  /// Last "server refused a change" message (shown once, then cleared).
  String? takeSyncError() {
    final e = _syncError;
    _syncError = null;
    return e;
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_flushPendingEditsAndWait());
    _disposed = true;
    _drain.dispose();
    super.dispose();
  }

  // ── loading ─────────────────────────────────────────────────────────
  /// Shows the phone's copy immediately, then refreshes from the server.
  Future<void> load() async {
    if (_status == LoadStatus.idle || _status == LoadStatus.error) {
      _status = LoadStatus.loading;
      _error = null;
      notifyListeners();
      try {
        final cachedPlan = await _store.loadPlan();
        final cachedStats = await _store.loadStats();
        if (cachedPlan != null) {
          _plan = cachedPlan;
          _stats = cachedStats ?? _stats;
          _status = LoadStatus.ready;
          notifyListeners();
        }
      } on Object catch (e, st) {
        // A damaged local copy must not stop us from asking the server.
        debugPrint('[plan] could not read the local copy: $e\n$st');
      }
    }
    await refreshFromServer(showError: _status != LoadStatus.ready);
  }

  /// Replaces the local copy with the server's, but only when nothing is
  /// waiting to be sent (see class comment).
  Future<void> refreshFromServer({bool showError = false}) async {
    try {
      await _sync.flush();
      if (await _sync.pendingCount() > 0) {
        // Still offline: keep the local copy. With no copy to show yet, say so
        // instead of leaving "Loading your plan" on screen forever.
        _failIfNotReady(_waitingMessage);
        notifyListeners();
        return;
      }
      final plan = await _repo.plan();
      final stats = (await _repo.stats()).copyWith(asOf: _today());
      // An edit may have been made while we were waiting for the answer.
      if (await _sync.pendingCount() > 0 || _debounce.isNotEmpty) {
        _failIfNotReady(_waitingMessage);
        notifyListeners();
        return;
      }
      _plan = plan;
      _stats = stats;
      _status = LoadStatus.ready;
      await _store.clearIds(); // every id is a server id now
      await _store.savePlan(plan);
      await _store.saveStats(stats);
    } on ApiException catch (e) {
      if (showError || _status != LoadStatus.ready) {
        _error = e.message;
        _status = LoadStatus.error;
      }
    } on Object catch (e, st) {
      debugPrint('[plan] refresh failed: $e\n$st');
      _failIfNotReady(
        'Something went wrong while loading your plan. '
        'Please try again.'.tr,
      );
    }
    notifyListeners();
  }

  static String get _waitingMessage =>
      'Your changes are waiting to be sent. '
      'Connect to the internet and try again.'.tr;

  /// Nothing to show yet: turn "loading" into an error with a Retry button.
  void _failIfNotReady(String message) {
    if (_status != LoadStatus.ready) {
      _error = message;
      _status = LoadStatus.error;
    }
  }

  /// Refreshes only the stats (after a workout), unless changes are queued.
  Future<void> reloadStats() async {
    if (await _sync.pendingCount() > 0) return;
    try {
      _stats = (await _repo.stats()).copyWith(asOf: _today());
      await _store.saveStats(_stats);
      notifyListeners();
    } on ApiException {
      // offline: keep the local numbers
    }
  }

  String _today() => dateKey(DateTime.now());

  /// The server refused one of our changes for good: show the truth again.
  void _onDropped(OutboxOp op, ApiException e) {
    if (!op.kind.startsWith('workout.')) return;
    _syncError = e.message;
    unawaited(refreshFromServer());
  }

  PlannedExercise? find(String id) {
    for (final e in _plan.exercises) {
      if (e.id == id) return e;
    }
    return null;
  }

  // ── helpers ─────────────────────────────────────────────────────────
  String _newId() => 'local${DateTime.now().microsecondsSinceEpoch}_${_uid++}';

  /// Local change: update the screen and save the plan on the phone.
  void _apply(WorkoutPlan p) {
    _localMutationRevision++;
    _plan = p;
    unawaited(_store.savePlan(p));
    notifyListeners();
  }

  /// Sends any set edits still waiting for their 600 ms pause, right now.
  /// Called when the app goes to the background and on dispose.
  void flushPendingEdits() {
    unawaited(_flushPendingEditsAndWait());
  }

  /// Flushes debounced edits and the durable outbox before a backend-side
  /// workout mutation. A remote agent action must never overtake local edits.
  Future<bool> prepareForRemoteWorkoutAction() async {
    await _flushPendingEditsAndWait();
    await _sync.flush();
    if (await _sync.pendingCount() > 0 || _debounce.isNotEmpty) return false;

    // Refresh the authoritative plan after the queue drains. This also makes
    // sure a permanent sync rejection did not leave us displaying stale data.
    await refreshFromServer(showError: true);
    final ready = await _sync.pendingCount() == 0 &&
        _debounce.isEmpty &&
        _status == LoadStatus.ready;
    if (ready) _preparedRemoteActionRevision = _localMutationRevision;
    return ready;
  }

  /// Accepts the canonical PlanDto returned by a successful Shafeq action.
  /// If a new local edit appeared during the request, flush it and fetch the
  /// server plan instead of overwriting that pending local state.
  Future<void> acceptServerWorkoutPlan(Map<String, dynamic> json) async {
    final preparedRevision = _preparedRemoteActionRevision;
    _preparedRemoteActionRevision = null;
    await _flushPendingEditsAndWait();
    await _sync.flush();
    if (await _sync.pendingCount() > 0 ||
        _debounce.isNotEmpty ||
        (preparedRevision != null &&
            preparedRevision != _localMutationRevision)) {
      // A local edit may have been made while the confirmation request was in
      // flight. Flush it, then fetch the latest server plan rather than applying
      // the potentially stale PlanDto returned by the earlier confirmation.
      await refreshFromServer(showError: true);
      return;
    }

    final plan = WorkoutPlan.fromJson(json);
    _plan = plan;
    _status = LoadStatus.ready;
    _error = null;
    await _store.clearIds();
    await _store.savePlan(plan);
    notifyListeners();
  }

  Future<void> _flushPendingEditsAndWait() async {
    final ids = _debounce.keys.toList();
    for (final id in ids) {
      _debounce.remove(id)?.cancel();
      await _queueSets(id);
    }
    // A debounce timer may already have fired and started its asynchronous
    // durable enqueue just before this flush began. Wait for those writes too.
    if (_pendingSetWrites.isNotEmpty) {
      await Future.wait(_pendingSetWrites.toList());
    }
  }

  Future<void> _queueSets(String id) async {
    final exercise = find(id);
    if (exercise == null) return;
    await _sync.enqueue(WorkoutOps.sets, {
      'id': id,
      'sets': [for (final set in exercise.sets) set.toJson()],
    });
  }

  void _enqueueSets(String id) {
    final write = _queueSets(id);
    _pendingSetWrites.add(write);
    unawaited(
      write.then(
        (_) {
          _pendingSetWrites.remove(write);
        },
        onError: (Object error, StackTrace stackTrace) {
          _pendingSetWrites.remove(write);
        },
      ),
    );
  }

  // ── edits ───────────────────────────────────────────────────────────
  void addExercises(List<ExerciseDef> defs, int day) {
    if (defs.isEmpty) return;
    final added = [
      for (final d in defs)
        PlannedExercise(
          id: _newId(),
          exercise: d,
          sets: d.defaultSets,
          day: day,
        ),
    ];
    _apply(_plan.copyWith(exercises: [..._plan.exercises, ...added]));
    for (final a in added) {
      unawaited(
        _sync.enqueue(WorkoutOps.add, {
          'id': a.id,
          'exerciseName': a.exercise.name,
          'day': a.day,
          'sets': [for (final s in a.sets) s.toJson()],
        }),
      );
    }
  }

  void remove(String id) {
    _debounce.remove(id)?.cancel();
    _apply(
      _plan.copyWith(
        exercises: _plan.exercises.where((e) => e.id != id).toList(),
      ),
    );
    unawaited(_sync.enqueue(WorkoutOps.remove, {'id': id}));
  }

  void updateSets(String id, List<PlannedSet> sets) {
    _apply(
      _plan.copyWith(
        exercises: [
          for (final e in _plan.exercises)
            e.id == id ? e.copyWith(sets: sets) : e,
        ],
      ),
    );
    _debounce[id]?.cancel();
    _debounce[id] = Timer(const Duration(milliseconds: 600), () {
      _debounce.remove(id);
      _enqueueSets(id);
    });
  }

  void moveToDay(String id, int day) {
    _apply(
      _plan.copyWith(
        exercises: [
          for (final e in _plan.exercises)
            e.id == id ? e.copyWith(day: day) : e,
        ],
      ),
    );
    unawaited(_sync.enqueue(WorkoutOps.move, {'id': id, 'day': day}));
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
    _apply(_plan.copyWith(exercises: all));
    unawaited(
      _sync.enqueue(WorkoutOps.reorder, {
        'day': day,
        'ids': [for (final e in dayItems) e.id],
      }),
    );
  }

  // ── finished workouts ───────────────────────────────────────────────
  /// Saves a finished session: it is stored in the queue (so it is never
  /// lost) and the result screen is computed on the phone, instantly and
  /// without internet. Totals may differ slightly from the server's once it
  /// recalculates; the next refresh replaces them.
  Future<WorkoutLogResult> completeWorkout(WorkoutSessionLog log) async {
    await _flushPendingEditsAndWait();
    final bests = await _store.loadBests();
    final prs = recordPersonalBests(bests, log.exercises);
    await _store.saveBests(bests);

    _stats = statsAfterSession(stats, log.date);
    await _store.saveStats(_stats);
    notifyListeners();

    await _sync.enqueue(WorkoutOps.log, log.toJson());
    return WorkoutLogResult(
      volumeKg: log.volumeKg,
      sets: log.setCount,
      durationSeconds: log.durationSeconds,
      newPrs: prs,
      streakDays: _stats.streakDays,
    );
  }
}
