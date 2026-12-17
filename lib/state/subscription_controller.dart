import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../core/storage/kv_store.dart';
import '../data/subscription_repository.dart';
import '../models/subscription_models.dart';

/// The user's plan (Free, Pro or Max). Screens read [info] / [isPremium] and
/// call [subscribe] or [cancel]. The last answer is kept on the phone, so the
/// plan shows at once and offline; the SERVER is what really enforces it
/// (a photo sent by a Free user is refused with 402).
class SubscriptionController extends ChangeNotifier {
  SubscriptionController(this._repo, this._kv);

  final SubscriptionRepository _repo;
  final KvStore _kv;

  static const _key = 'subscription';

  SubscriptionInfo _info = const SubscriptionInfo();
  bool _busy = false;
  bool _disposed = false;

  SubscriptionInfo get info => _info;
  bool get isPremium => _info.isPaid; // legacy alias, includes Max
  bool get isPro => _info.isPro;
  bool get isMax => _info.isMax;

  /// True while subscribe / cancel is running.
  bool get busy => _busy;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Cached plan first (instant), then the server's answer.
  Future<void> load() async {
    final cached = await _kv.getObject(_key);
    if (cached != null && !_busy) {
      _info = SubscriptionInfo.fromJson(cached);
      notifyListeners();
    }
    await refresh();
  }

  /// Asks the server. Offline or failing: keep what we have.
  Future<void> refresh() async {
    try {
      _set(await _repo.get());
    } on ApiException {
      // keep the cached plan
    }
  }

  /// Legacy subscribe action for paid-plan access. Throws [ApiException] so the popup can show why.
  Future<void> subscribe() => _change(_repo.subscribe);

  /// Back to the Free plan. Throws [ApiException].
  Future<void> cancel() => _change(_repo.cancel);

  Future<void> _change(Future<SubscriptionInfo> Function() action) async {
    if (_busy) return;
    _busy = true;
    notifyListeners();
    try {
      _set(await action());
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void _set(SubscriptionInfo i) {
    _info = i;
    unawaited(_kv.put(_key, i.toJson()));
    notifyListeners();
  }
}
