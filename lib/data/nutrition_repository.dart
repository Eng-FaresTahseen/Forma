import '../core/l10n/app_locale.dart';
import 'dart:convert';

import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../models/nutrition_models.dart';
import 'coach_repository.dart';

/// /api/nutrition/*   (table nutrition_logs: one row per user per day)
///   GET    summary?date=YYYY-MM-DD  -> {goal, intake, burnedKcal}
///   POST   logs   {date,proteinG,carbsG,fatG}  -> day totals (macros ADDED)
///   DELETE logs?date=YYYY-MM-DD     -> day totals (macros reset to 0)
///   POST   water  {date,amountMl}   -> day totals
///   POST   estimate {description} -> {name, proteinG, carbsG, fatG, kcal, confidence, note}
///                  (text estimate; NOT listed in the current API document)
///   photo estimates use POST /api/coach/food-analysis (Premium, 403 for Free)
/// "day totals" = {proteinG, carbsG, fatG, waterMl}
class NutritionRepository {
  NutritionRepository(this._api);
  final ApiClient _api;

  Future<NutritionDay> summary(DateTime day) async => NutritionDay.fromJson(
    asObject(
      await _api.get(
        ApiConfig.url('nutrition', 'summary'),
        query: {'date': dateKey(day)},
      ),
    ),
    day,
  );

  /// `key` = outbox operation key (idempotent retries after offline use).
  Future<Map<String, dynamic>> addFood(
    NewFood f,
    DateTime day, {
    String? key,
  }) async => asObject(
    await _api.post(
      ApiConfig.url('nutrition', 'logs'),
      body: f.toJson(day),
      idempotencyKey: key,
    ),
  );

  Future<Map<String, dynamic>> resetFood(DateTime day, {String? key}) async =>
      asObject(
        await _api.deleteWithQuery(
          ApiConfig.url('nutrition', 'logs'),
          query: {'date': dateKey(day)},
          idempotencyKey: key,
        ),
      );

  Future<Map<String, dynamic>> addWater(
    DateTime day,
    int ml, {
    String? key,
  }) async => asObject(
    await _api.post(
      ApiConfig.url('nutrition', 'water'),
      body: {'date': dateKey(day), 'amountMl': ml},
      idempotencyKey: key,
    ),
  );

  /// Asks the AI to estimate a meal described in words. Needs internet.
  Future<MealEstimate> estimate(String description) async =>
      MealEstimate.fromJson(
        asObject(
          await _api
              .post(
                ApiConfig.url('nutrition', 'estimate'),
                body: {'description': description},
              )
              .onlineOnly('Meal estimates'.tr),
        ),
      );

  /// Premium: estimates a meal from a photo ([imageBase64], JPEG/PNG/WebP)
  /// with POST /api/coach/food-analysis (multipart). [description] is optional
  /// extra detail ("with 2 tbsp of oil"), sent as the `note`.
  /// A Free user gets an [ApiException] with statusCode 403.
  Future<MealEstimate> estimatePhoto(
    String imageBase64, [
    String description = '',
  ]) async {
    final r = await analyzeFoodPhoto(
      _api,
      base64Decode(imageBase64),
      note: description,
    );
    return MealEstimate(
      name: r.analysis.name,
      proteinG: r.analysis.proteinG,
      carbsG: r.analysis.carbsG,
      fatG: r.analysis.fatG,
      confidence: r.analysis.confidence,
      note: r.analysis.note,
    );
  }
}
