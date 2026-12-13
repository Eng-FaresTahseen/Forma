import '../core/sync/sync_engine.dart';
import '../models/nutrition_models.dart';
import 'nutrition_repository.dart';
import 'progress_repository.dart';

/// Outbox operations for nutrition and weight logging. Each payload carries
/// its own date (the day the user logged it), never "today at sending time".
abstract final class NutritionOps {
  static const food = 'nutrition.food'; // {date, proteinG, carbsG, fatG}
  static const water = 'nutrition.water'; // {date, ml}
  static const reset = 'nutrition.reset'; // {date}
  static const weight = 'progress.weight'; // {date, kg}

  static void register(
    SyncEngine sync,
    NutritionRepository nutrition,
    ProgressRepository progress,
  ) {
    DateTime day(Map<String, dynamic> p) => DateTime.parse(p['date'] as String);
    double num0(Object? v) => (v as num?)?.toDouble() ?? 0;

    sync.register(food, (op) async {
      final p = op.payload;
      await nutrition.addFood(
        NewFood(
          proteinG: num0(p['proteinG']),
          carbsG: num0(p['carbsG']),
          fatG: num0(p['fatG']),
        ),
        day(p),
        key: op.opKey,
      );
    });
    sync.register(water, (op) async {
      await nutrition.addWater(
        day(op.payload),
        (op.payload['ml'] as num).toInt(),
        key: op.opKey,
      );
    });
    sync.register(reset, (op) async {
      await nutrition.resetFood(day(op.payload), key: op.opKey);
    });
    sync.register(weight, (op) async {
      await progress.logWeight(
        day(op.payload),
        num0(op.payload['kg']),
        key: op.opKey,
      );
    });
  }
}
