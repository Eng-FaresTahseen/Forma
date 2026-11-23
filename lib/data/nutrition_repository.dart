import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/utils/json_utils.dart';
import '../models/nutrition_models.dart';

/// /api/nutrition/*
///   GET    summary?date=YYYY-MM-DD   -> {goal, foods[], waterL, burnedKcal}
///   POST   logs   {date,name,meal,kcal,proteinG,carbsG,fatG} -> FoodLog
///   DELETE logs/{id}                 -> 204
///   POST   water  {date,amountL}     -> {waterL}   (waterL = new day total)
class NutritionRepository {
  NutritionRepository(this._api);
  final ApiClient _api;

  Future<NutritionDay> summary(DateTime day) async => NutritionDay.fromJson(
      asObject(await _api.get(ApiConfig.url('nutrition', 'summary'),
          query: {'date': dateKey(day)})),
      day);

  Future<FoodLog> addFood(NewFood f, DateTime day) async => FoodLog.fromJson(
      asObject(await _api.post(ApiConfig.url('nutrition', 'logs'),
          body: f.toJson(day))));

  Future<void> removeFood(String id) =>
      _api.delete(ApiConfig.url('nutrition', 'logs/$id'));

  Future<double> addWater(DateTime day, double liters) async {
    final j = asObject(await _api.post(ApiConfig.url('nutrition', 'water'),
        body: {'date': dateKey(day), 'amountL': liters}));
    return asDouble(j['waterL']);
  }
}
