import 'package:flutter/foundation.dart';

import '../storage/app_database.dart';
import '../storage/kv_store.dart';

/// The "Background animation" switch (More > Settings). One value for the
/// whole app and the whole device: on = the flowing ribbons on every page, off
/// = the quiet static backdrop the app had before.
///
/// Saved in the local database under the app-level owner, so it also applies
/// on the login and welcome screens and survives restarts.
class BackgroundMotion {
  BackgroundMotion._();

  static const _key = 'ui.background_animation';

  /// Widgets listen to this. Defaults to on until the saved value is read.
  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  static KvStore? _store;

  /// Call once at start-up. Never throws: a storage problem keeps the default.
  static Future<void> init(AppDatabase database) async {
    try {
      _store = KvStore(database, AppDatabase.globalOwner);
      final saved = await _store!.getObject(_key);
      if (saved != null && saved['on'] is bool) {
        enabled.value = saved['on'] as bool;
      }
    } catch (_) {
      // keep the default
    }
  }

  static Future<void> set(bool on) async {
    enabled.value = on;
    try {
      await _store?.put(_key, {'on': on});
    } catch (_) {
      // the switch still works for this session
    }
  }
}
