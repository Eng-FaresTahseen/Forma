import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the JWT pair in the platform keystore (Android Keystore / iOS
/// Keychain), never in SharedPreferences or logs.
///
/// access token  : short lived (1 hour), sent on every request
/// refresh token : long lived (90 days), only ever sent to /auth/refresh
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      // Default options: on Android the values are encrypted with a key kept
      // in the Android Keystore (no extra option needed in any version).
      : _s = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _s;
  static const _kAccess = 'forma.access_token';
  static const _kRefresh = 'forma.refresh_token';

  String? _access;
  String? _refresh;
  bool _loaded = false;

  Future<void> _load() async {
    if (_loaded) return;
    try {
      _access = await _s.read(key: _kAccess);
      _refresh = await _s.read(key: _kRefresh);
    } catch (e) {
      // The keystore could not be read (data restored from a backup, a changed
      // lock screen, an upgraded plugin...). Treat it as "not signed in": the
      // user logs in again instead of waiting on the splash screen forever.
      debugPrint('[tokens] secure storage unreadable, signing out: $e');
      _access = null;
      _refresh = null;
      try {
        await _s.deleteAll();
      } catch (_) {}
    }
    _loaded = true;
  }

  Future<String?> get access async {
    await _load();
    return _access;
  }

  Future<String?> get refresh async {
    await _load();
    return _refresh;
  }

  Future<bool> get hasSession async => (await refresh) != null;

  Future<void> save({required String access, required String refresh}) async {
    _access = access;
    _refresh = refresh;
    _loaded = true;
    await _s.write(key: _kAccess, value: access);
    await _s.write(key: _kRefresh, value: refresh);
  }

  Future<void> clear() async {
    _access = null;
    _refresh = null;
    _loaded = true;
    try {
      await _s.delete(key: _kAccess);
      await _s.delete(key: _kRefresh);
    } catch (e) {
      debugPrint('[tokens] could not erase the stored tokens: $e');
    }
  }
}
