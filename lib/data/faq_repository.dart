import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/utils/json_utils.dart';
import '../models/faq_data.dart';

/// GET /api/faq?page&size -> PageOf<{id, question, answer, category,
/// displayOrder}> (active entries, already in display order). Plain text.
class FaqRepository {
  FaqRepository(this._api);
  final ApiClient _api;

  /// Throws an `ApiException` when the server cannot be reached; the screen
  /// then keeps the FAQ that ships with the app.
  Future<List<FaqItem>> load() async {
    final out = <FaqItem>[];
    for (var page = 0; page < 5; page++) {
      final j = asObject(
        await _api.get(
          ApiConfig.url('faq'),
          query: {'page': page, 'size': 100},
        ),
      );
      for (final e in asObjects(j['items'])) {
        final q = asString(e['question']).trim();
        final a = asString(e['answer']).trim();
        if (q.isEmpty || a.isEmpty) continue;
        out.add(FaqItem(_label(asString(e['category'])), q, a));
      }
      if (page + 1 >= asInt(j['totalPages'], 1)) break;
    }
    return out;
  }

  static String _label(String raw) => switch (raw.toUpperCase()) {
    'GENERAL' => 'General',
    'ACCOUNT' => 'Account',
    'SUBSCRIPTION' => 'Plans',
    'WORKOUT' => 'Workouts',
    'NUTRITION' => 'Meals',
    'AI_COACH' => 'AI Coach',
    'PRIVACY' => 'Privacy',
    _ => 'Other',
  };
}
