import '../core/utils/json_utils.dart';

enum MealType {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner'),
  snack('Snack');

  final String label;
  const MealType(this.label);

  static MealType fromLabel(String s) => MealType.values.firstWhere(
      (m) => m.label.toLowerCase() == s.toLowerCase(),
      orElse: () => MealType.snack);
}

/// Daily targets the server calculated from the profile (or the user edited).
class NutritionGoal {
  final int calories;
  final double proteinG, carbsG, fatG;
  final double waterL;
  const NutritionGoal({
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.waterL,
  });

  factory NutritionGoal.fromJson(Map<String, dynamic> j) => NutritionGoal(
        calories: asInt(j['calories']),
        proteinG: asDouble(j['proteinG']),
        carbsG: asDouble(j['carbsG']),
        fatG: asDouble(j['fatG']),
        waterL: asDouble(j['waterL'], 2.5),
      );

  static const empty =
      NutritionGoal(calories: 0, proteinG: 0, carbsG: 0, fatG: 0, waterL: 2.5);
}

/// One logged food (a row of the server's NutritionLog).
class FoodLog {
  final String id;
  final String name;
  final MealType meal;
  final int kcal;
  final double proteinG, carbsG, fatG;
  final DateTime loggedAt;
  const FoodLog({
    required this.id,
    required this.name,
    required this.meal,
    required this.kcal,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
    required this.loggedAt,
  });

  factory FoodLog.fromJson(Map<String, dynamic> j) => FoodLog(
        id: asString(j['id']),
        name: asString(j['name']),
        meal: parseEnum(MealType.values, j['meal'], MealType.snack),
        kcal: asInt(j['kcal']),
        proteinG: asDouble(j['proteinG']),
        carbsG: asDouble(j['carbsG']),
        fatG: asDouble(j['fatG']),
        loggedAt: asDate(j['loggedAt']),
      );
}

/// Body of POST /api/nutrition/logs.
class NewFood {
  final String name;
  final MealType meal;
  final int kcal;
  final double proteinG, carbsG, fatG;
  const NewFood({
    required this.name,
    required this.meal,
    required this.kcal,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
  });

  Map<String, dynamic> toJson(DateTime day) => {
        'date': dateKey(day),
        'name': name,
        'meal': apiName(meal),
        'kcal': kcal,
        'proteinG': proteinG,
        'carbsG': carbsG,
        'fatG': fatG,
      };
}

/// GET /api/nutrition/summary?date=YYYY-MM-DD
class NutritionDay {
  final DateTime date;
  final NutritionGoal goal;
  final List<FoodLog> foods;
  final double waterL;

  /// Calories burned by training that day (server: from workout logs).
  final int burnedKcal;

  const NutritionDay({
    required this.date,
    required this.goal,
    required this.foods,
    required this.waterL,
    required this.burnedKcal,
  });

  factory NutritionDay.fromJson(Map<String, dynamic> j, DateTime date) =>
      NutritionDay(
        date: date,
        goal: NutritionGoal.fromJson(asObject(j['goal'])),
        foods: [for (final f in asObjects(j['foods'])) FoodLog.fromJson(f)],
        waterL: asDouble(j['waterL']),
        burnedKcal: asInt(j['burnedKcal']),
      );

  factory NutritionDay.empty(DateTime date) => NutritionDay(
      date: date,
      goal: NutritionGoal.empty,
      foods: const [],
      waterL: 0,
      burnedKcal: 0);

  // Totals are always derived from the logs so they can never disagree.
  int get eatenKcal => foods.fold(0, (a, f) => a + f.kcal);
  double get protein => foods.fold(0.0, (a, f) => a + f.proteinG);
  double get carbs => foods.fold(0.0, (a, f) => a + f.carbsG);
  double get fat => foods.fold(0.0, (a, f) => a + f.fatG);

  /// Calories still available today (never shown negative).
  int get remainingKcal => (goal.calories - eatenKcal).clamp(0, 1 << 30).toInt();

  /// eaten - burned, can be negative.
  int get netKcal => eatenKcal - burnedKcal;

  NutritionDay copyWith({List<FoodLog>? foods, double? waterL}) => NutritionDay(
      date: date,
      goal: goal,
      foods: foods ?? this.foods,
      waterL: waterL ?? this.waterL,
      burnedKcal: burnedKcal);
}
