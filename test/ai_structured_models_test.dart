import 'package:flutter_test/flutter_test.dart';
import 'package:forma/models/ai_structured_models.dart';
import 'package:forma/models/coach_models.dart';
import 'package:forma/models/nutrition_models.dart';
import 'package:forma/models/workout_models.dart';

void main() {
  group('AiFoodAnalysisReply', () {
    test(
      'is built from the real estimate answer and recomputes kcal 4/4/9',
      () {
        final e = MealEstimate.fromJson({
          'name': 'Chicken and rice',
          'proteinG': 40,
          'carbsG': 60,
          'fatG': 10,
          'confidence': 'low',
          'note': 'Portion is a guess.',
        });
        final r = AiFoodAnalysisReply.fromEstimate(e);
        expect(r.name, 'Chicken and rice');
        expect(r.kcal, 40 * 4 + 60 * 4 + 10 * 9);
        expect(r.isLowConfidence, true);
        expect(r.toFood().carbsG, 60);
      },
    );
  });

  group('AiNutritionPlanReply', () {
    test('is built from the goal; calories come from the grams', () {
      const g = NutritionGoal(
        proteinG: 170,
        carbsG: 260,
        fatG: 72,
        waterMl: 2500,
      );
      final r = AiNutritionPlanReply.fromGoal(g);
      expect(r.calories, 170 * 4 + 260 * 4 + 72 * 9);
      expect(r.waterMl, 2500);
      expect(r.isEmpty, false);
    });
    test(
      'an empty goal is reported empty (the coach says there is no plan yet)',
      () {
        expect(
          AiNutritionPlanReply.fromGoal(NutritionGoal.empty).isEmpty,
          true,
        );
      },
    );
  });

  group('AiWorkoutPlanReply', () {
    const bench = ExerciseDef(
      'bench',
      'Barbell Bench Press',
      MuscleGroup.chest,
      Equipment.barbell,
      compound: true,
    );
    const squat = ExerciseDef(
      'squat',
      'Barbell Squat',
      MuscleGroup.quads,
      Equipment.barbell,
      compound: true,
    );
    final plan = WorkoutPlan(
      name: 'Push / Legs',
      exercises: [
        PlannedExercise(
          id: 'b',
          exercise: bench,
          day: 3,
          sets: const [PlannedSet(8, 60), PlannedSet(8, 60)],
        ),
        PlannedExercise(
          id: 's',
          exercise: squat,
          day: 1,
          sets: const [PlannedSet(5, 100)],
        ),
      ],
    );

    test('groups exercises by weekday, Monday first, skipping rest days', () {
      final r = AiWorkoutPlanReply.fromPlan(plan);
      expect(r.title, 'Push / Legs');
      expect(r.days.map((d) => d.label).toList(), ['Monday', 'Wednesday']);
      expect(r.days.first.exercises.first.name, 'Barbell Squat');
      expect(r.days.last.exercises.first.setsLabel, '2 x 8');
      expect(r.days.last.exercises.first.weightLabel, '60 kg');
      expect(r.exerciseCount, 2);
      expect(r.isEmpty, false);
    });
    test('an empty plan is reported empty', () {
      expect(AiWorkoutPlanReply.fromPlan(WorkoutPlan.empty()).isEmpty, true);
    });
  });

  group('Shafeq workout actions', () {
    test('pending action metadata survives the local chat cache', () {
      final action = AiWorkoutAction.fromJson({
        'id': '3e3f64de-7709-4a32-81e3-41d6837cb7e4',
        'type': 'ADD_WORKOUT_TO_EXISTING_PLAN',
        'status': 'PENDING',
        'createdAt': '2026-12-18T12:00:00Z',
        'expiresAt': '2026-12-19T12:00:00Z',
        'payload': {'title': 'Push Day', 'days': []},
      });
      final reply = AiWorkoutPlanReply(
        title: 'Push Day',
        days: const [],
        action: action,
      );

      final restored = AiStructuredReply.fromStorageJson(
        reply.toStorageJson(),
      ) as AiWorkoutPlanReply;

      expect(restored.action?.id, action.id);
      expect(restored.action?.type, 'ADD_WORKOUT_TO_EXISTING_PLAN');
      expect(restored.action?.status, 'PENDING');
      expect(restored.action?.expiresAt, action.expiresAt);
      expect(
        restored
            .copyWith(action: action.copyWith(status: 'APPLIED'))
            .action
            ?.isApplied,
        true,
      );
    });

    test('explicit WORKOUT_PLAN contract reads the nested backend action', () {
      final plan = AiWorkoutPlanReply.fromJson({
        'title': 'Push Day',
        'goal': 'Strength',
        'days': [
          {
            'name': 'Monday - Push',
            'dayNumber': 2,
            'focus': 'Chest',
            'exercises': [
              {
                'name': 'Barbell Bench Press',
                'sets': 3,
                'reps': '8-12',
                'targetReps': 8,
              },
            ],
          },
        ],
        'notes': [],
        'action': {
          'id': '3e3f64de-7709-4a32-81e3-41d6837cb7e4',
          'type': 'ADD_WORKOUT_TO_EXISTING_PLAN',
          'status': 'PENDING',
          'createdAt': '2026-12-18T12:00:00Z',
          'expiresAt': '2026-12-19T12:00:00Z',
          'payload': {'title': 'Push Day'},
        },
      });

      expect(plan.title, 'Push Day');
      expect(plan.action?.id, '3e3f64de-7709-4a32-81e3-41d6837cb7e4');
      expect(plan.action?.isPending, isTrue);
    });

    test('unknown lifecycle states and malformed IDs are rejected', () {
      final base = {
        'id': '3e3f64de-7709-4a32-81e3-41d6837cb7e4',
        'type': 'ADD_WORKOUT_TO_EXISTING_PLAN',
        'status': 'PENDING',
      };

      expect(AiWorkoutAction.tryParse({...base, 'status': 'RUNNING'}), isNull);
      expect(AiWorkoutAction.tryParse({...base, 'id': 'not-a-uuid'}), isNull);
      expect(AiWorkoutAction.tryParse(base)?.isPending, isTrue);
      for (final status in ['APPLIED', 'REJECTED', 'EXPIRED']) {
        expect(
          AiWorkoutAction.tryParse({...base, 'status': status})?.status,
          status,
        );
      }
    });

    test('backend PlanDto day numbers map to the app weekday convention', () {
      final plan = WorkoutPlan.fromJson({
        'name': 'Existing plan',
        'days': [
          {
            'dayNumber': 0,
            'name': 'Saturday',
            'exercises': [
              {
                'id': 'sat-1',
                'exerciseName': 'Bench Press',
                'exerciseOrder': 1,
                'sets': [
                  {'setNumber': 1, 'reps': 8, 'weightKg': 0.0},
                ],
              },
            ],
          },
          {
            'dayNumber': 2,
            'name': 'Monday',
            'exercises': [
              {
                'id': 'mon-1',
                'exerciseName': 'Incline Press',
                'exerciseOrder': 1,
                'sets': [
                  {'setNumber': 1, 'reps': 10, 'weightKg': 0.0},
                ],
              },
            ],
          },
        ],
      });

      expect(plan.exercises.map((e) => e.day).toList(), [1, 6]);
      expect(plan.exercises.first.exercise.name, 'Incline Press');
      expect(plan.exercises.last.exercise.name, 'Bench Press');
    });
  });

  group('weekdayName', () {
    test('uses the app numbering, 1 = Monday ... 7 = Sunday', () {
      expect(weekdayName(1), 'Monday');
      expect(weekdayName(7), 'Sunday');
      expect(weekdayName(99), 'Sunday');
    });
  });

  group('ChatMessage / AiUsage additions', () {
    test('a card is saved with the chat and restored', () {
      const m = ChatMessage(
        'Here is your plan',
        isUser: false,
        structured: AiNutritionPlanReply(
          title: 't',
          proteinG: 1,
          carbsG: 1,
          fatG: 1,
        ),
      );
      final back = ChatMessage.fromJson(m.toJson());
      expect(back.text, 'Here is your plan');
      expect(back.structured, isA<AiNutritionPlanReply>());
      expect((back.structured! as AiNutritionPlanReply).proteinG, 1);
    });
    test('usage counters are read from GET /api/coach/usage', () {
      final u = AiUsage.fromJson({
        'plan': 'free',
        'tokensUsed': 15000,
        'tokensLimit': 60000,
        'requestsUsed': 6,
        'requestsLimit': 30,
        'percentLeft': 75,
      });
      expect(u.hasCounters, true);
      expect(u.tokensLimit, 60000);
      expect(u.requestsUsed, 6);
      expect(u.percentLeft, 75);
    });
    test('an old-style answer without counters still works', () {
      final u = AiUsage.fromJson({'plan': 'free', 'percentLeft': 40});
      expect(u.hasCounters, false);
      expect(u.low, false);
      expect(u.exhausted, false);
    });
  });
}
