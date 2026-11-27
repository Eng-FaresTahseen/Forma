import '../core/storage/kv_store.dart';
import '../core/utils/json_utils.dart';
import '../models/nutrition_models.dart';

/// The phone's copy of nutrition days (one entry per calendar day) and the
/// latest goal (so a brand-new day can start offline with the right targets).
class NutritionLocalStore {
  NutritionLocalStore(this._kv);
  final KvStore _kv;

  static const _goalKey = 'nutrition.goal';
  static String _dayKey(DateTime d) => 'nutrition.day.${dateKey(d)}';

  Future<NutritionDay?> loadDay(DateTime day) async {
    final j = await _kv.getObject(_dayKey(day));
    return j == null ? null : NutritionDay.fromJson(j, day);
  }

  Future<NutritionGoal?> loadGoal() async {
    final j = await _kv.getObject(_goalKey);
    return j == null ? null : NutritionGoal.fromJson(j);
  }

  Future<void> saveDay(NutritionDay d) async {
    await _kv.put(_dayKey(d.date), d.toSummaryJson());
    await _kv.put(_goalKey, d.goal.toJson());
  }
}
