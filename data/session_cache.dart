import '../core/storage/app_database.dart';
import '../core/storage/kv_store.dart';
import '../models/user_model.dart';

/// Remembers the signed-in user on the phone, so the app can open offline
/// without asking the server who the user is.
class SessionCache {
  SessionCache(AppDatabase db) : _kv = KvStore(db, AppDatabase.globalOwner);

  final KvStore _kv;
  static const _key = 'session.user';

  Future<UserModel?> load() async {
    final j = await _kv.getObject(_key);
    if (j == null || (j['id'] as String?)?.isEmpty != false) return null;
    return UserModel.fromJson(j);
  }

  Future<void> save(UserModel user) => _kv.put(_key, user.toJson());

  Future<void> clear() => _kv.remove(_key);
}
