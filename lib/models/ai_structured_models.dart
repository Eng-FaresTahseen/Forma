import 'nutrition_models.dart';
import 'workout_models.dart';

/// What the AI Coach can answer with besides plain text. Each kind has its own
/// widget in `core/widgets/ai_cards.dart`.
///
/// The server's structured-answer DTO is NOT specified yet, so these classes
/// have no `fromJson` on purpose (nothing may be guessed). Today they are built
/// from data the app already gets from documented endpoints:
///   * [AiWorkoutPlanReply.fromPlan]      <- GET /api/workout/plan
///   * [AiNutritionPlanReply.fromGoal]    <- GET /api/nutrition/summary (goal)
///   * [AiFoodAnalysisReply.fromEstimate] <- POST /api/nutrition/estimate
/// When the backend publishes the structured DTO, add ONE mapper in
/// `CoachRepository` that returns these classes; no widget changes.
sealed class AiStructuredReply {
  const AiStructuredReply();
}

// ── Workout plan ──────────────────────────────────────────────────────────

class AiWorkoutExercise {
  final String name;

  /// "4 x 8" (already formatted).
  final String setsLabel;

  /// "60 kg", "Bodyweight"...
  final String weightLabel;
  final String note;
  const AiWorkoutExercise({
    required this.name,
    required this.setsLabel,
    this.weightLabel = '',
    this.note = '',
  });
}

class AiWorkoutDay {
  /// "Monday"
  final String label;

  /// "Chest and Triceps" (may be empty)
  final String focus;
  final List<AiWorkoutExercise> exercises;
  const AiWorkoutDay({
    required this.label,
    this.focus = '',
    required this.exercises,
  });
}

class AiWorkoutPlanReply extends AiStructuredReply {
  final String title;
  final List<AiWorkoutDay> days;
  const AiWorkoutPlanReply({required this.title, required this.days});

  bool get isEmpty => days.every((d) => d.exercises.isEmpty);
  int get exerciseCount => days.fold(0, (n, d) => n + d.exercises.length);

  /// Days run Monday (1) .. Sunday (7), the numbering the whole app uses.
  factory AiWorkoutPlanReply.fromPlan(WorkoutPlan plan) {
    final days = <AiWorkoutDay>[];
    for (var d = 1; d <= 7; d++) {
      final items = plan.exercisesOn(d);
      if (items.isEmpty) continue;
      days.add(AiWorkoutDay(
        label: weekdayName(d),
        focus: plan.topMuscles(d, n: 2).map((m) => m.label).join(' and '),
        exercises: [
          for (final e in items)
            AiWorkoutExercise(
              name: e.exercise.name,
              setsLabel: e.setsLabel,
              weightLabel: e.weightLabel,
            ),
        ],
      ));
    }
    return AiWorkoutPlanReply(title: plan.name, days: days);
  }
}

// ── Nutrition plan ────────────────────────────────────────────────────────

class AiMealSuggestion {
  final String name;
  final String detail;
  final int? kcal;
  const AiMealSuggestion({required this.name, this.detail = '', this.kcal});
}

class AiNutritionPlanReply extends AiStructuredReply {
  final String title;
  final double proteinG, carbsG, fatG;
  final double waterMl;
  final List<AiMealSuggestion> meals;
  final String note;
  const AiNutritionPlanReply({
    required this.title,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.waterMl = 0,
    this.meals = const [],
    this.note = '',
  });

  /// Calories are always derived from the grams (4 / 4 / 9), like everywhere.
  int get calories => kcalFromMacros(proteinG, carbsG, fatG);
  bool get isEmpty => proteinG <= 0 && carbsG <= 0 && fatG <= 0;

  factory AiNutritionPlanReply.fromGoal(NutritionGoal g,
          {String title = 'Your daily targets'}) =>
      AiNutritionPlanReply(
        title: title,
        proteinG: g.proteinG,
        carbsG: g.carbsG,
        fatG: g.fatG,
        waterMl: g.waterMl,
      );
}

// ── Food analysis ─────────────────────────────────────────────────────────

class AiFoodAnalysisReply extends AiStructuredReply {
  final String name;
  final double proteinG, carbsG, fatG;

  /// 'high' | 'medium' | 'low'
  final String confidence;
  final String note;
  const AiFoodAnalysisReply({
    required this.name,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.confidence = 'medium',
    this.note = '',
  });

  int get kcal => kcalFromMacros(proteinG, carbsG, fatG);
  bool get isLowConfidence => confidence == 'low';

  factory AiFoodAnalysisReply.fromEstimate(MealEstimate e) =>
      AiFoodAnalysisReply(
        name: e.name,
        proteinG: e.proteinG,
        carbsG: e.carbsG,
        fatG: e.fatG,
        confidence: e.confidence,
        note: e.note,
      );

  /// The grams as a food to add to today's log.
  NewFood toFood() => NewFood(proteinG: proteinG, carbsG: carbsG, fatG: fatG);
}

/// "Monday" for the app's weekday numbers (1 = Monday ... 7 = Sunday).
String weekdayName(int weekday) {
  const names = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];
  return names[(weekday - 1).clamp(0, 6).toInt()];
}
