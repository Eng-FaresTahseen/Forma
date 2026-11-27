import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/utils/json_utils.dart';
import '../models/nutrition_models.dart';

/// /api/nutrition/*   (table nutrition_logs: one row per user per day)
///   GET    summary?date=YYYY-MM-DD  -> {goal, intake, burnedKcal}
///   POST   logs   {date,proteinG,carbsG,fatG}  -> day totals (macros ADDED)
///   DELETE logs?date=YYYY-MM-DD     -> day totals (macros reset to 0)
///   POST   water  {date,amountMl}   -> day totals
/// "day totals" = {proteinG, carbsG, fatG, waterMl}
class NutritionRepository {
  NutritionRepository(this._api);
  final ApiClient _api;

  Future<NutritionDay> summary(DateTime day) async => NutritionDay.fromJson(
      asObject(await _api.get(ApiConfig.url('nutrition', 'summary'),
          query: {'date': dateKey(day)})),
      day);

  /// `key` = outbox operation key (idempotent retries after offline use).
  Future<Map<String, dynamic>> addFood(NewFood f, DateTime day,
          {String? key}) async =>
      asObject(await _api.post(ApiConfig.url('nutrition', 'logs'),
          body: f.toJson(day), idempotencyKey: key));

  Future<Map<String, dynamic>> resetFood(DateTime day, {String? key}) async =>
      asObject(await _api.deleteWithQuery(ApiConfig.url('nutrition', 'logs'),
          query: {'date': dateKey(day)}, idempotencyKey: key));

  Future<Map<String, dynamic>> addWater(DateTime day, int ml,
          {String? key}) async =>
      asObject(await _api.post(ApiConfig.url('nutrition', 'water'),
          body: {'date': dateKey(day), 'amountMl': ml}, idempotencyKey: key));
}
