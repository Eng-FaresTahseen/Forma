import '../core/utils/json_utils.dart';

/// Calories are NOT stored in the database. Both the goal and the daily log
/// keep only grams of protein / carbs / fat (and water in ml), so calories
/// are always derived with the standard factors: 4 / 4 / 9 kcal per gram.
int kcalFromMacros(double proteinG, double carbsG, double fatG) =>
    (proteinG * 4 + carbsG * 4 + fatG * 9).round();

/// Table nutrition_goals (one row per user).
class NutritionGoal {
  final double proteinG, carbsG, fatG;
  final double waterMl;
  const NutritionGoal({
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.waterMl,
  });

  factory NutritionGoal.fromJson(Map<String, dynamic> j) => NutritionGoal(
        proteinG: asDouble(j['proteinG']),
        carbsG: asDouble(j['carbsG']),
        fatG: asDouble(j['fatG']),
        waterMl: asDouble(j['waterMl'], 2500),
      );

  Map<String, dynamic> toJson() => {
        'proteinG': proteinG,
        'carbsG': carbsG,
        'fatG': fatG,
        'waterMl': waterMl,
      };

  int get calories => kcalFromMacros(proteinG, carbsG, fatG);
  double get waterL => waterMl / 1000;

  static const empty =
      NutritionGoal(proteinG: 0, carbsG: 0, fatG: 0, waterMl: 2500);
}

/// Body of POST /api/nutrition/logs: macros to ADD to today's totals.
class NewFood {
  final double proteinG, carbsG, fatG;
  const NewFood({this.proteinG = 0, this.carbsG = 0, this.fatG = 0});

  int get kcal => kcalFromMacros(proteinG, carbsG, fatG);

  Map<String, dynamic> toJson(DateTime day) => {
        'date': dateKey(day),
        'proteinG': proteinG,
        'carbsG': carbsG,
        'fatG': fatG,
      };
}

/// GET /api/nutrition/summary?date=YYYY-MM-DD
/// = the goal + that day's nutrition_logs row (or zeros if there is none).
class NutritionDay {
  final DateTime date;
  final NutritionGoal goal;
  final double protein, carbs, fat; // eaten today, grams
  final double waterMl;

  /// Calories burned by training that day. Not stored: the server estimates
  /// it from that day's workout_logs.
  final int burnedKcal;

  const NutritionDay({
    required this.date,
    required this.goal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.waterMl,
    required this.burnedKcal,
  });

  factory NutritionDay.fromJson(Map<String, dynamic> j, DateTime date) {
    final log = asObject(j['intake']);
    return NutritionDay(
      date: date,
      goal: NutritionGoal.fromJson(asObject(j['goal'])),
      protein: asDouble(log['proteinG']),
      carbs: asDouble(log['carbsG']),
      fat: asDouble(log['fatG']),
      waterMl: asDouble(log['waterMl']),
      burnedKcal: asInt(j['burnedKcal']),
    );
  }

  factory NutritionDay.empty(DateTime date) => NutritionDay(
      date: date,
      goal: NutritionGoal.empty,
      protein: 0,
      carbs: 0,
      fat: 0,
      waterMl: 0,
      burnedKcal: 0);

  /// Same shape as GET /summary, used for the copy kept on the phone.
  Map<String, dynamic> toSummaryJson() => {
        'goal': goal.toJson(),
        'intake': {
          'proteinG': protein,
          'carbsG': carbs,
          'fatG': fat,
          'waterMl': waterMl,
        },
        'burnedKcal': burnedKcal,
      };

  int get eatenKcal => kcalFromMacros(protein, carbs, fat);
  double get waterL => waterMl / 1000;
  bool get hasFood => protein + carbs + fat > 0;

  /// Calories still available today (never shown negative).
  int get remainingKcal => (goal.calories - eatenKcal).clamp(0, 1 << 30).toInt();

  /// eaten - burned, can be negative.
  int get netKcal => eatenKcal - burnedKcal;

  NutritionDay copyWith(
          {double? protein,
          double? carbs,
          double? fat,
          double? waterMl,
          int? burnedKcal,
          NutritionGoal? goal}) =>
      NutritionDay(
          date: date,
          goal: goal ?? this.goal,
          protein: protein ?? this.protein,
          carbs: carbs ?? this.carbs,
          fat: fat ?? this.fat,
          waterMl: waterMl ?? this.waterMl,
          burnedKcal: burnedKcal ?? this.burnedKcal);

  /// Totals returned by the server after a change:
  /// {proteinG, carbsG, fatG, waterMl}
  NutritionDay withTotals(Map<String, dynamic> j) => copyWith(
        protein: asDouble(j['proteinG'], protein),
        carbs: asDouble(j['carbsG'], carbs),
        fat: asDouble(j['fatG'], fat),
        waterMl: asDouble(j['waterMl'], waterMl),
      );
}

/// POST /api/nutrition/estimate: an AI estimate of ONE meal described in words.
/// Calories are always derived from the grams (4 / 4 / 9), like everywhere else.
/// Nothing is saved: the user checks the grams and adds them like any food.
class MealEstimate {
  final String name;
  final double proteinG, carbsG, fatG;

  /// 'high', 'medium' or 'low' (anything else is read as 'medium').
  final String confidence;
  final String note;
  const MealEstimate({
    required this.name,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.confidence = 'medium',
    this.note = '',
  });

  factory MealEstimate.fromJson(Map<String, dynamic> j) {
    final c = asString(j['confidence'], 'medium').toLowerCase();
    return MealEstimate(
      name: asString(j['name'], 'Meal'),
      proteinG: asDouble(j['proteinG']),
      carbsG: asDouble(j['carbsG']),
      fatG: asDouble(j['fatG']),
      confidence: (c == 'high' || c == 'low') ? c : 'medium',
      note: asString(j['note']),
    );
  }

  int get kcal => kcalFromMacros(proteinG, carbsG, fatG);
  bool get isLowConfidence => confidence == 'low';

  NewFood toFood() =>
      NewFood(proteinG: proteinG, carbsG: carbsG, fatG: fatG);
}
