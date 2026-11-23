import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/utils/json_utils.dart';
import '../models/progress_models.dart';

/// /api/progress/*
///   GET  overview?days=90   -> ProgressData
///   POST weight {date,kg}   -> WeightEntry
class ProgressRepository {
  ProgressRepository(this._api);
  final ApiClient _api;

  Future<ProgressData> overview({int days = 90}) async => ProgressData.fromJson(
      asObject(await _api.get(ApiConfig.url('progress', 'overview'),
          query: {'days': days})));

  Future<void> logWeight(DateTime day, double kg) => _api.post(
      ApiConfig.url('progress', 'weight'),
      body: {'date': dateKey(day), 'kg': kg});
}
