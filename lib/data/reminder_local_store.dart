import '../core/storage/kv_store.dart';
import '../core/utils/reminders.dart';

/// Reminder preferences, stored per user on the phone.
class ReminderLocalStore {
  ReminderLocalStore(this._kv);
  final KvStore _kv;

  static const _key = 'settings.reminders';

  Future<ReminderSettings> load() async {
    final j = await _kv.getObject(_key);
    return j == null ? const ReminderSettings() : ReminderSettings.fromJson(j);
  }

  Future<void> save(ReminderSettings s) => _kv.put(_key, s.toJson());
}
