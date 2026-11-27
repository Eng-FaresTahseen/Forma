import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/network/api_exception.dart';
import '../core/sync/drain_watcher.dart';
import '../core/sync/sync_engine.dart';
import '../core/utils/json_utils.dart';
import '../data/nutrition_sync.dart';
import '../data/progress_local_store.dart';
import '../data/progress_repository.dart';
import '../models/progress_models.dart';
import 'load_status.dart';

/// The Progress tab. Shows the phone's last copy instantly (also offline) and
/// refreshes it from the server when nothing is waiting to be sent.
class ProgressController extends ChangeNotifier {
  ProgressController(this._repo, this._store, this._sync) {
    _drain = DrainWatcher(_sync, () => unawaited(refreshFromServer()));
  }

  final ProgressRepository _repo;
  final ProgressLocalStore _store;
  final SyncEngine _sync;
  late final DrainWatcher _drain;

  ProgressData _data = ProgressData.empty();
  LoadStatus _status = LoadStatus.idle;
  String? _error;
  bool _disposed = false;

  ProgressData get data => _data;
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

  Future<void> load() async {
    if (_status != LoadStatus.ready) {
      _status = LoadStatus.loading;
      notifyListeners();
      final cached = await _store.loadJson();
      if (cached != null) {
        _data = ProgressData.fromJson(cached);
        _status = LoadStatus.ready;
        notifyListeners();
      }
    }
    await refreshFromServer();
  }

  Future<void> refreshFromServer() async {
    _error = null;
    await _sync.flush();
    if (await _sync.pendingCount() > 0) return; // keep the local copy
    try {
      final json = await _repo.overviewJson();
      if (await _sync.pendingCount() > 0) return;
      _data = ProgressData.fromJson(json);
      _status = LoadStatus.ready;
      await _store.saveJson(json);
    } on ApiException catch (e) {
      _error = e.message;
      if (_status != LoadStatus.ready) _status = LoadStatus.error;
    }
    notifyListeners();
  }

  /// Logs today's weight (works offline).
  Future<void> logWeight(double kg) async {
    final now = DateTime.now();
    final json = await _store.addWeight(now, kg);
    if (json != null) {
      _data = ProgressData.fromJson(json);
      notifyListeners();
    }
    await _sync.enqueue(NutritionOps.weight, {'date': dateKey(now), 'kg': kg});
  }
}
