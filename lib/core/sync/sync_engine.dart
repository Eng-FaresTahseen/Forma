import '../l10n/app_locale.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../network/api_exception.dart';
import '../storage/outbox.dart';

/// Sends one queued change to the server. Throw [ApiException] on failure.
typedef OpHandler = Future<void> Function(OutboxOp op);

/// Tells a feature that one of its changes was refused for good by the
/// server (for example validation), so it can reload the truth.
typedef DroppedListener = void Function(OutboxOp op, ApiException error);

/// Offline-first write path ("outbox" pattern):
///
///   user action -> change local copy + [enqueue] -> screens update instantly
///   [flush]     -> sends ops oldest first when the network works
///
/// Rules for each op result:
///   success                                  remove it, continue
///   no network / 5xx / 429 / 401 / bug       keep it, stop, retry later
///   403 EMAIL_NOT_VERIFIED                   keep it, stop, retry later
///   4xx the server will never accept         drop it, tell the feature
///
/// One engine exists per signed-in user (the shell creates and disposes it).
class SyncEngine extends ChangeNotifier {
  SyncEngine(this._outbox);

  final Outbox _outbox;
  final _handlers = <String, OpHandler>{};
  final _droppedListeners = <DroppedListener>[];

  Timer? _timer;
  bool _flushing = false;
  bool _disposed = false;
  int _pending = 0;
  DateTime? _lastSyncAt;
  String? _lastError;

  static const _maxUnknownAttempts = 5;
  static const _retryEvery = Duration(seconds: 20);

  /// Changes not yet confirmed by the server.
  int get pending => _pending;
  bool get isSyncing => _flushing;
  DateTime? get lastSyncAt => _lastSyncAt;

  /// Message of the last failed attempt (null after a success).
  String? get lastError => _lastError;

  void register(String kind, OpHandler handler) => _handlers[kind] = handler;

  void onDropped(DroppedListener listener) => _droppedListeners.add(listener);

  /// Reads the queue size and starts the periodic retry. Call once.
  Future<void> start() async {
    _pending = await _outbox.count();
    _notify();
    _timer ??= Timer.periodic(_retryEvery, (_) {
      if (_pending > 0) flush();
    });
    if (_pending > 0) unawaited(flush());
  }

  /// Saves a change durably, then tries to send it right away.
  Future<void> enqueue(String kind, Map<String, dynamic> payload) async {
    await _outbox.enqueue(kind, payload);
    _pending++;
    _notify();
    unawaited(flush());
  }

  /// Sends everything it can. Safe to call often: only one run at a time.
  Future<void> flush() async {
    if (_flushing || _disposed) return;
    _flushing = true;
    _notify();
    try {
      while (!_disposed) {
        final op = await _outbox.oldest();
        if (op == null) {
          _pending = 0;
          _lastError = null;
          _lastSyncAt = DateTime.now();
          break;
        }
        if (!await _send(op)) break;
      }
    } finally {
      _flushing = false;
      _notify();
    }
  }

  /// Returns true when the loop may continue with the next op.
  Future<bool> _send(OutboxOp op) async {
    final handler = _handlers[op.kind];
    if (handler == null) {
      // Written by a newer app version: keep it, never lose user data.
      _lastError = 'Unknown change type "${op.kind}"';
      return false;
    }
    try {
      await handler(op);
      await _outbox.remove(op.id);
      _pending = (_pending - 1).clamp(0, 1 << 30).toInt();
      _notify();
      return true;
    } on ApiException catch (e) {
      final code = e.statusCode ?? 0;
      final retryLater =
          e.isNetwork ||
          code >= 500 ||
          code == 429 ||
          code == 401 ||
          // Accepted once the email is verified: never drop user data.
          e.code == ApiException.emailNotVerified;
      if (retryLater) {
        _lastError = e.message;
        await _outbox.recordFailure(op.id, e.message);
        return false;
      }
      // The server will never accept this change: drop it and move on.
      await _outbox.remove(op.id);
      _pending = (_pending - 1).clamp(0, 1 << 30).toInt();
      _lastError = e.message;
      for (final l in _droppedListeners) {
        l(op, e);
      }
      return true;
    } on Object catch (e) {
      // A bug in a handler. Retry a few times, then drop so the queue cannot
      // stay blocked forever.
      _lastError = 'Unexpected error while syncing'.tr;
      await _outbox.recordFailure(op.id, '$e');
      if (op.attempts + 1 >= _maxUnknownAttempts) {
        await _outbox.remove(op.id);
        _pending = (_pending - 1).clamp(0, 1 << 30).toInt();
        return true;
      }
      return false;
    }
  }

  /// Current queue size straight from the database.
  Future<int> pendingCount() => _outbox.count();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
