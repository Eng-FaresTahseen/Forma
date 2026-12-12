import '../core/storage/kv_store.dart';
import '../core/utils/json_utils.dart';

/// The phone's copy of the Progress overview, kept in the server's JSON
/// shape, plus the one change that can be made offline: logging a weight.
class ProgressLocalStore {
  ProgressLocalStore(this._kv);
  final KvStore _kv;

  static const _key = 'progress.overview';

  Future<Map<String, dynamic>?> loadJson() => _kv.getObject(_key);

  Future<void> saveJson(Map<String, dynamic> json) => _kv.put(_key, json);

  /// Adds (or replaces, for the same day) a weight in the stored overview
  /// and returns the updated JSON. Returns null when nothing is stored yet.
  Future<Map<String, dynamic>?> addWeight(DateTime day, double kg) async {
    final json = await loadJson();
    if (json == null) return null;
    final key = dateKey(day);
    final weights = [
      for (final w in asObjects(json['weights']))
        if (dateKey(asDate(w['date'])) != key) w,
      {'date': key, 'kg': kg},
    ];
    json['weights'] = weights;
    await saveJson(json);
    return json;
  }
}
