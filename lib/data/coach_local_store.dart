import '../core/storage/kv_store.dart';
import '../models/coach_models.dart';

/// The coach chat lives on the phone (the server keeps no history).
/// Stored per user, so a logout removes it with the rest of the user's data.
class CoachLocalStore {
  CoachLocalStore(this._kv);
  final KvStore _kv;

  static const _key = 'coach.chat';
  static const _maxMessages = 60;

  Future<List<ChatMessage>> load() async {
    final v = await _kv.get(_key);
    if (v is! List) return const [];
    return [
      for (final e in v)
        if (e is Map) ChatMessage.fromJson(Map<String, dynamic>.from(e)),
    ];
  }

  Future<void> save(List<ChatMessage> messages) async {
    final keep = [
      for (final m in messages)
        if (!m.isError) m,
    ];
    final tail = keep.length > _maxMessages
        ? keep.sublist(keep.length - _maxMessages)
        : keep;
    await _kv.put(_key, [for (final m in tail) m.toJson()]);
  }

  Future<void> clear() => _kv.remove(_key);
}
