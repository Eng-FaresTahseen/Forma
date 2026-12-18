import '../core/l10n/app_locale.dart';
import '../core/utils/json_utils.dart';
import 'nutrition_models.dart';
import 'workout_models.dart';

/// What the AI Coach can answer with besides plain text. Each kind has its own
/// widget in `core/widgets/ai_cards.dart`.
///
/// Built from the server's structured answers (`data` of the coach reply) with
/// the `fromJson` factories below:
///   * [AiWorkoutPlanReply.fromJson]    <- type WORKOUT_PLAN  (WorkoutPlanData)
///   * [AiNutritionPlanReply.fromJson]  <- type NUTRITION_PLAN (NutritionPlanData)
///   * [AiFoodAnalysisReply.fromJson]   <- POST /api/coach/food-analysis
/// and, for the on-phone shortcuts, from data the app already has:
///   * [AiWorkoutPlanReply.fromPlan]    <- GET /api/workout/plan
///   * [AiNutritionPlanReply.fromGoal]  <- GET /api/nutrition/summary (goal)
sealed class AiStructuredReply {
  const AiStructuredReply();

  /// Compact, version-tolerant representation used by the local chat cache.
  /// This is deliberately separate from the server's API DTO shape.
  Map<String, dynamic> toStorageJson() {
    final value = this;
    if (value is AiWorkoutPlanReply) {
      return {
        'type': 'WORKOUT_PLAN',
        'title': value.title,
        if (value.action != null) 'action': value.action!.toJson(),
        'days': [
          for (final day in value.days)
            {
              'label': day.label,
              'focus': day.focus,
              'exercises': [
                for (final exercise in day.exercises)
                  {
                    'name': exercise.name,
                    'setsLabel': exercise.setsLabel,
                    'weightLabel': exercise.weightLabel,
                    'note': exercise.note,
                  },
              ],
            },
        ],
      };
    }
    if (value is AiNutritionPlanReply) {
      return {
        'type': 'NUTRITION_PLAN',
        'title': value.title,
        'proteinG': value.proteinG,
        'carbsG': value.carbsG,
        'fatG': value.fatG,
        'waterMl': value.waterMl,
        'note': value.note,
        'meals': [
          for (final meal in value.meals)
            {'name': meal.name, 'detail': meal.detail, 'kcal': meal.kcal},
        ],
      };
    }
    if (value is AiFoodAnalysisReply) {
      return {
        'type': 'FOOD_ANALYSIS',
        'name': value.name,
        'proteinG': value.proteinG,
        'carbsG': value.carbsG,
        'fatG': value.fatG,
        'confidence': value.confidence,
        'note': value.note,
        'hasFood': value.hasFood,
      };
    }
    throw UnsupportedError(
      'Unsupported structured chat reply: ${value.runtimeType}',
    );
  }

  static AiStructuredReply? fromStorageJson(Map<String, dynamic> json) {
    switch (asString(json['type']).toUpperCase()) {
      case 'WORKOUT_PLAN':
        return AiWorkoutPlanReply(
          title: asString(json['title'], 'Workout plan'),
          action: json['action'] is Map
              ? AiWorkoutAction.tryParse(asObject(json['action']))
              : null,
          days: [
            for (final day in asObjects(json['days']))
              AiWorkoutDay(
                label: asString(day['label']),
                focus: asString(day['focus']),
                exercises: [
                  for (final exercise in asObjects(day['exercises']))
                    AiWorkoutExercise(
                      name: asString(exercise['name']),
                      setsLabel: asString(exercise['setsLabel']),
                      weightLabel: asString(exercise['weightLabel']),
                      note: asString(exercise['note']),
                    ),
                ],
              ),
          ],
        );
      case 'NUTRITION_PLAN':
        return AiNutritionPlanReply(
          title: asString(json['title'], 'Nutrition plan'),
          proteinG: asDouble(json['proteinG']),
          carbsG: asDouble(json['carbsG']),
          fatG: asDouble(json['fatG']),
          waterMl: asDouble(json['waterMl']),
          note: asString(json['note']),
          meals: [
            for (final meal in asObjects(json['meals']))
              AiMealSuggestion(
                name: asString(meal['name']),
                detail: asString(meal['detail']),
                kcal: meal['kcal'] is num ? asInt(meal['kcal']) : null,
              ),
          ],
        );
      case 'FOOD_ANALYSIS':
        return AiFoodAnalysisReply(
          name: asString(json['name'], 'Meal'),
          proteinG: asDouble(json['proteinG']),
          carbsG: asDouble(json['carbsG']),
          fatG: asDouble(json['fatG']),
          confidence: asString(json['confidence'], 'medium'),
          note: asString(json['note']),
          hasFood: asBool(json['hasFood'], true),
        );
      default:
        return null;
    }
  }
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

class AiWorkoutAction {
  final String id;
  final String type;
  final String status;
  final DateTime? createdAt;
  final DateTime? expiresAt;

  const AiWorkoutAction({
    required this.id,
    required this.type,
    required this.status,
    this.createdAt,
    this.expiresAt,
  });

  factory AiWorkoutAction.fromJson(Map<String, dynamic> json) {
    final id = asString(json['id']).trim();
    final type = asString(json['type']).trim().toUpperCase();
    final status = asString(json['status']).trim().toUpperCase();
    const allowedStatuses = {'PENDING', 'APPLIED', 'REJECTED', 'EXPIRED'};
    final validUuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89aAbB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
    ).hasMatch(id);
    if (!validUuid ||
        type != 'ADD_WORKOUT_TO_EXISTING_PLAN' ||
        !allowedStatuses.contains(status)) {
      throw const FormatException('Invalid Shafeq workout action.');
    }
    return AiWorkoutAction(
      id: id,
      type: type,
      status: status,
      createdAt: DateTime.tryParse(asString(json['createdAt'])),
      expiresAt: DateTime.tryParse(asString(json['expiresAt'])),
    );
  }

  static AiWorkoutAction? tryParse(Map<String, dynamic> json) {
    try {
      return AiWorkoutAction.fromJson(json);
    } on FormatException {
      return null;
    }
  }

  bool get isPending => status == 'PENDING';
  bool get isApplied => status == 'APPLIED';
  bool get isRejected => status == 'REJECTED';
  bool get isExpired => status == 'EXPIRED';

  AiWorkoutAction copyWith({String? status}) => AiWorkoutAction(
    id: id,
    type: type,
    status: status ?? this.status,
    createdAt: createdAt,
    expiresAt: expiresAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'status': status,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
  };
}

class AiWorkoutPlanReply extends AiStructuredReply {
  final String title;
  final List<AiWorkoutDay> days;

  /// Present only when the backend has persisted an executable proposal.
  final AiWorkoutAction? action;
  const AiWorkoutPlanReply({
    required this.title,
    required this.days,
    this.action,
  });

  AiWorkoutPlanReply copyWith({AiWorkoutAction? action}) => AiWorkoutPlanReply(
    title: title,
    days: days,
    action: action ?? this.action,
  );

  factory AiWorkoutPlanReply.fromJson(Map<String, dynamic> j) {
    final days = <AiWorkoutDay>[];
    for (final d in asObjects(j['days'])) {
      final exercises = <AiWorkoutExercise>[];
      for (final e in asObjects(d['exercises'])) {
        final sets = asInt(e['sets']);
        final reps = asString(e['reps']).trim();
        exercises.add(
          AiWorkoutExercise(
            name: asString(e['name']),
            setsLabel: sets > 0 && reps.isNotEmpty
                ? '$sets x $reps'
                : (reps.isNotEmpty
                      ? reps
                      : (sets > 0 ? l10n('$sets sets', '$sets مجموعات') : '')),
            note: asString(e['notes']),
          ),
        );
      }
      days.add(
        AiWorkoutDay(
          label: asString(d['name']),
          focus: asString(d['focus']),
          exercises: exercises,
        ),
      );
    }
    return AiWorkoutPlanReply(
      title: asString(j['title'], 'Workout plan'.tr),
      days: days,
      // Explicit WORKOUT_PLAN responses include action metadata inside `data`.
      // AUTO responses attach the envelope-level action in CoachRepository.
      action: AiWorkoutAction.tryParse(asObject(j['action'])),
    );
  }

  bool get isEmpty => days.every((d) => d.exercises.isEmpty);
  int get exerciseCount => days.fold(0, (n, d) => n + d.exercises.length);

  /// Days run Monday (1) .. Sunday (7), the numbering the whole app uses.
  factory AiWorkoutPlanReply.fromPlan(WorkoutPlan plan) {
    final days = <AiWorkoutDay>[];
    for (var d = 1; d <= 7; d++) {
      final items = plan.exercisesOn(d);
      if (items.isEmpty) continue;
      days.add(
        AiWorkoutDay(
          label: weekdayName(d),
          focus: plan
              .topMuscles(d, n: 2)
              .map((m) => m.label)
              .join(l10n(' and ', ' و')),
          exercises: [
            for (final e in items)
              AiWorkoutExercise(
                name: e.exercise.name,
                setsLabel: e.setsLabel,
                weightLabel: e.weightLabel,
              ),
          ],
        ),
      );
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

  factory AiNutritionPlanReply.fromJson(Map<String, dynamic> j) {
    final meals = <AiMealSuggestion>[];
    for (final m in asObjects(j['meals'])) {
      final items = [
        for (final i in asObjects(m['items']))
          [
            asString(i['food']),
            if (asDouble(i['quantity']) > 0)
              '${_trim(asDouble(i['quantity']))} ${asString(i['unit'])}'.trim(),
          ].where((s) => s.isNotEmpty).join(' '),
      ].where((s) => s.isNotEmpty).join(', ');
      final note = asString(m['notes']).trim();
      final kcal = asInt(m['caloriesKcal']);
      meals.add(
        AiMealSuggestion(
          name: asString(m['name']),
          detail: [items, note].where((s) => s.isNotEmpty).join('. '),
          kcal: kcal > 0 ? kcal : null,
        ),
      );
    }
    return AiNutritionPlanReply(
      title: asString(j['title'], 'Nutrition plan'.tr),
      proteinG: asDouble(j['proteinGrams']),
      carbsG: asDouble(j['carbsGrams']),
      fatG: asDouble(j['fatGrams']),
      meals: meals,
      note: _strings(j['notes']).join(' '),
    );
  }

  /// Calories are always derived from the grams (4 / 4 / 9), like everywhere.
  int get calories => kcalFromMacros(proteinG, carbsG, fatG);
  bool get isEmpty => proteinG <= 0 && carbsG <= 0 && fatG <= 0;

  factory AiNutritionPlanReply.fromGoal(
    NutritionGoal g, {
    String title = 'Your daily targets',
  }) => AiNutritionPlanReply(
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

  /// False only when the server explicitly returned an empty items array.
  final bool hasFood;
  const AiFoodAnalysisReply({
    required this.name,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.confidence = 'medium',
    this.note = '',
    this.hasFood = true,
  });

  int get kcal => kcalFromMacros(proteinG, carbsG, fatG);
  bool get isLowConfidence => confidence == 'low';

  /// `FoodAnalysisData`: {summary, totals, assumptions, uncertainties,
  /// confidence: HIGH | MEDIUM | LOW, ...}.
  factory AiFoodAnalysisReply.fromJson(Map<String, dynamic> j) {
    final totals = asObject(j['totals']);
    final rawItems = j['items'];
    // The current backend always sends items. Only an explicit [] means no food
    // was detected; a missing field remains backward-compatible with older APIs.
    final hasFood = rawItems is List ? rawItems.isNotEmpty : true;
    final c = asString(j['confidence'], 'medium').toLowerCase();
    return AiFoodAnalysisReply(
      name: hasFood ? asString(j['summary'], 'Meal'.tr) : 'No food detected'.tr,
      proteinG: asDouble(totals['proteinG']),
      carbsG: asDouble(totals['carbsG']),
      fatG: asDouble(totals['fatG']),
      confidence: (c == 'high' || c == 'low') ? c : 'medium',
      note: [
        ..._strings(j['assumptions']),
        ..._strings(j['uncertainties']),
      ].join(' '),
      hasFood: hasFood,
    );
  }

  factory AiFoodAnalysisReply.fromEstimate(MealEstimate e) =>
      AiFoodAnalysisReply(
        name: e.name,
        proteinG: e.proteinG,
        carbsG: e.carbsG,
        fatG: e.fatG,
        confidence: e.confidence,
        note: e.note,
        hasFood: e.hasFood,
      );

  /// The grams as a food to add to today's log.
  NewFood toFood() => NewFood(proteinG: proteinG, carbsG: carbsG, fatG: fatG);
}

List<String> _strings(Object? v) => v is List
    ? [
        for (final e in v)
          if (e is String && e.trim().isNotEmpty) e.trim(),
      ]
    : const [];

String _trim(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// "Monday" for the app's weekday numbers (1 = Monday ... 7 = Sunday).
String weekdayName(int weekday) {
  const names = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return names[(weekday - 1).clamp(0, 6).toInt()];
}
