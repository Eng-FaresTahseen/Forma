import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/utils/json_utils.dart';

/// /api/progress/*
///   GET  overview?days=90&offsetMinutes=120   -> ProgressData
///   POST weight {date,kg}   -> WeightEntry
class ProgressRepository {
  ProgressRepository(this._api);
  final ApiClient _api;

  /// The raw server JSON: the phone keeps exactly this as its offline copy.
  Future<Map<String, dynamic>> overviewJson({int days = 90}) async => asObject(
    await _api.get(
      ApiConfig.url('progress', 'overview'),
      query: {'days': days, 'offsetMinutes': utcOffsetMinutes()},
    ),
  );

  Future<void> logWeight(DateTime day, double kg, {String? key}) => _api.post(
    ApiConfig.url('progress', 'weight'),
    body: {'date': dateKey(day), 'kg': kg},
    idempotencyKey: key,
  );
}
