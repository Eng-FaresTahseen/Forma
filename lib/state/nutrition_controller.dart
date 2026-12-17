import '../core/l10n/app_locale.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../core/sync/drain_watcher.dart';
import '../core/sync/sync_engine.dart';
import '../core/utils/json_utils.dart';
import '../data/nutrition_local_store.dart';
import '../data/nutrition_repository.dart';
import '../data/nutrition_sync.dart';
import '../models/nutrition_models.dart';
import 'load_status.dart';

/// Today's nutrition. Offline-first like the workout plan: every change is
/// applied to the phone's copy and queued; the server's numbers are only
/// taken when nothing is waiting to be sent.
class NutritionController extends ChangeNotifier {
  NutritionController(this._repo, this._store, this._sync)
    : _day = NutritionDay.empty(_today()) {
    _drain = DrainWatcher(_sync, () => unawaited(refreshFromServer()));
  }

  final NutritionRepository _repo;
  final NutritionLocalStore _store;
  final SyncEngine _sync;
  late final DrainWatcher _drain;

  NutritionDay _day;
  LoadStatus _status = LoadStatus.idle;
  String? _error;
  bool _disposed = false;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  NutritionDay get day => _day;
  LoadStatus get status => _status;
  String? get error => _error;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _drain.dispose();
    super.dispose();
  }

  /// Shows today from the phone at once, then refreshes from the server.
  /// Also used when the app returns to the foreground, so a new calendar day
  /// starts fresh.
  Future<void> load() async {
    final today = _today();
    if (_status != LoadStatus.ready || _day.date != today) {
      try {
        final cached = await _store.loadDay(today);
        if (cached != null) {
          _day = cached;
          _status = LoadStatus.ready;
        } else {
          // New day, never seen: start empty with the last known targets.
          final goal = await _store.loadGoal();
          _day = NutritionDay.empty(today).copyWith(goal: goal ?? _day.goal);
          _status = goal != null ? LoadStatus.ready : LoadStatus.loading;
        }
      } on Object catch (e, st) {
        // A damaged local copy must not stop us from asking the server.
        debugPrint('[nutrition] could not read the local copy: $e\n$st');
        if (_day.date != today) {
          _day = NutritionDay.empty(today).copyWith(goal: _day.goal);
        }
        if (_status != LoadStatus.ready) _status = LoadStatus.loading;
      }
      notifyListeners();
    }
    await refreshFromServer();
  }

  Future<void> refreshFromServer() async {
    _error = null;
    try {
      await _sync.flush();
      if (await _sync.pendingCount() > 0) {
        // Offline: keep the local copy (or, with none, show an error + Retry
        // instead of "Loading" forever).
        _failIfNotReady(_waitingMessage);
        notifyListeners();
        return;
      }
      final requested = _day.date;
      final fresh = await _repo.summary(requested);
      // Ignore the answer if a change was made while we were waiting.
      if (await _sync.pendingCount() > 0) {
        _failIfNotReady(_waitingMessage);
        notifyListeners();
        return;
      }
      if (requested != _day.date) return;
      _day = fresh;
      _status = LoadStatus.ready;
      await _store.saveDay(fresh);
    } on ApiException catch (e) {
      _error = e.message;
      if (_status != LoadStatus.ready) _status = LoadStatus.error;
    } on Object catch (e, st) {
      debugPrint('[nutrition] refresh failed: $e\n$st');
      _error = 'Something went wrong while loading your day. Please try again.'.tr;
      if (_status != LoadStatus.ready) _status = LoadStatus.error;
    }
    notifyListeners();
  }

  static String get _waitingMessage =>
      'Your changes are waiting to be sent. '
      'Connect to the internet and try again.'.tr;

  void _failIfNotReady(String message) {
    if (_status != LoadStatus.ready) {
      _error = message;
      _status = LoadStatus.error;
    }
  }

  void _changed(NutritionDay d) {
    _day = d;
    unawaited(_store.saveDay(d));
    notifyListeners();
  }

  /// Adds macros to today's totals (works offline).
  Future<void> addFood(NewFood food) async {
    final d = _day;
    _changed(
      d.copyWith(
        protein: d.protein + food.proteinG,
        carbs: d.carbs + food.carbsG,
        fat: d.fat + food.fatG,
      ),
    );
    await _sync.enqueue(NutritionOps.food, food.toJson(d.date));
  }

  /// Sets today's macros back to zero (water is kept). Items cannot be
  /// deleted one by one because the database stores only the day's totals.
  Future<void> resetFood() async {
    final d = _day;
    _changed(d.copyWith(protein: 0, carbs: 0, fat: 0));
    await _sync.enqueue(NutritionOps.reset, {'date': dateKey(d.date)});
  }

  Future<void> addWater(int ml) async {
    final d = _day;
    _changed(d.copyWith(waterMl: d.waterMl + ml));
    await _sync.enqueue(NutritionOps.water, {
      'date': dateKey(d.date),
      'ml': ml,
    });
  }

  /// Rough estimate shown until the server recalculates (MET 5.5).
  void addBurnedEstimate(int kcal) {
    if (kcal <= 0) return;
    _changed(_day.copyWith(burnedKcal: _day.burnedKcal + kcal));
  }

  /// AI estimate of a meal described in words (nothing is saved or queued).
  Future<MealEstimate> estimateMeal(String description) =>
      _repo.estimate(description);

  /// Premium: AI estimate of a meal from a photo (base64). Saves nothing.
  Future<MealEstimate> estimateMealPhoto(
    String imageBase64, [
    String description = '',
  ]) => _repo.estimatePhoto(imageBase64, description);
}
