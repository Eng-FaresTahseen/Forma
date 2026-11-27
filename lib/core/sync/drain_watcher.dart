import 'sync_engine.dart';

/// Calls [onDrained] each time the engine finishes sending its whole queue.
/// Controllers use it to pick up what the server computed from their changes
/// (totals, streaks, charts) once everything is confirmed.
class DrainWatcher {
  DrainWatcher(this._sync, this._onDrained) {
    _sync.addListener(_check);
  }

  final SyncEngine _sync;
  final void Function() _onDrained;
  bool _hadPending = false;

  void _check() {
    if (_sync.pending > 0) {
      _hadPending = true;
    } else if (_hadPending && !_sync.isSyncing) {
      _hadPending = false;
      _onDrained();
    }
  }

  void dispose() => _sync.removeListener(_check);
}
