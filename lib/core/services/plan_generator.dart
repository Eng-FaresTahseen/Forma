import 'dart:math' as math;

// ───────────────────────── Inputs (from the onboarding screens) ─────────────────────────
enum Goal { buildMuscle, loseFat, getStronger, stayActive }

enum Sex { male, female }

enum Experience { beginner, intermediate, advanced }

/// Order matters: bodyweight < dumbbells < fullGym.
/// A user with a higher level can do everything the lower levels can.
enum Equipment { bodyweight, dumbbells, fullGym }

class UserProfile {
  final Goal goal;
  final Sex sex;
  final int age;
  final double heightCm;
  final double weightKg;
  final int daysPerWeek;
  final Experience experience;
  final Equipment equipment;

  const UserProfile({
    required this.goal,
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.daysPerWeek,
    required this.experience,
    required this.equipment,
  });
}

// ───────────────────────── Outputs (what "Your plan is ready" shows) ─────────────────────────
class NutritionTarget {
  final int calories;
  final int proteinG;
  final int carbsG;
  final int fatG;
  const NutritionTarget(this.calories, this.proteinG, this.carbsG, this.fatG);
}

class PlannedExercise {
  final String name;
  final String muscle;
  final int sets;
  final int reps;
  const PlannedExercise(this.name, this.muscle, this.sets, this.reps);
}

class PlanDay {
  final String name; // e.g. "Push Day"
  final String focus; // e.g. "Chest, shoulders, triceps"
  final List<PlannedExercise> exercises;
  const PlanDay(this.name, this.focus, this.exercises);

  int get totalSets => exercises.fold(0, (sum, e) => sum + e.sets);
}

/// A same-muscle replacement exercise (used by the Swap screen).
class AltExercise {
  final String name;
  final String muscle;
  final Equipment tier;
  const AltExercise(this.name, this.muscle, this.tier);
}

class GeneratedPlan {
  final NutritionTarget nutrition;
  final List<PlanDay> days;
  final int minutesPerSession;
  const GeneratedPlan(this.nutrition, this.days, this.minutesPerSession);
}

// ───────────────────────── Exercise catalog (move to a JSON asset later) ─────────────────────────
// Order inside each muscle = preference order (best compound first).
class _Ex {
  final String name;
  final String muscle;
  final Equipment tier; // lowest equipment level needed
  const _Ex(this.name, this.muscle, this.tier);
}

const _catalog = <_Ex>[
  _Ex('Barbell Bench Press', 'chest', Equipment.fullGym),
  _Ex('Incline Dumbbell Press', 'chest', Equipment.dumbbells),
  _Ex('Cable Fly', 'chest', Equipment.fullGym),
  _Ex('Dumbbell Press', 'chest', Equipment.dumbbells),
  _Ex('Push-ups', 'chest', Equipment.bodyweight),
  _Ex('Overhead Press', 'shoulders', Equipment.fullGym),
  _Ex('Lateral Raise', 'shoulders', Equipment.dumbbells),
  _Ex('Dumbbell Shoulder Press', 'shoulders', Equipment.dumbbells),
  _Ex('Pike Push-ups', 'shoulders', Equipment.bodyweight),
  _Ex('Triceps Pushdown', 'triceps', Equipment.fullGym),
  _Ex('Overhead Triceps Extension', 'triceps', Equipment.dumbbells),
  _Ex('Bench Dips', 'triceps', Equipment.bodyweight),
  _Ex('Barbell Row', 'back', Equipment.fullGym),
  _Ex('Lat Pulldown', 'back', Equipment.fullGym),
  _Ex('One-Arm Dumbbell Row', 'back', Equipment.dumbbells),
  _Ex('Inverted Row', 'back', Equipment.bodyweight),
  _Ex('Barbell Curl', 'biceps', Equipment.fullGym),
  _Ex('Dumbbell Curl', 'biceps', Equipment.dumbbells),
  _Ex('Chin-ups', 'biceps', Equipment.bodyweight),
  _Ex('Back Squat', 'quads', Equipment.fullGym),
  _Ex('Leg Press', 'quads', Equipment.fullGym),
  _Ex('Goblet Squat', 'quads', Equipment.dumbbells),
  _Ex('Bodyweight Squat', 'quads', Equipment.bodyweight),
  _Ex('Romanian Deadlift', 'hamstrings', Equipment.fullGym),
  _Ex('Dumbbell Romanian Deadlift', 'hamstrings', Equipment.dumbbells),
  _Ex('Single-Leg Hip Hinge', 'hamstrings', Equipment.bodyweight),
  _Ex('Hip Thrust', 'glutes', Equipment.fullGym),
  _Ex('Dumbbell Hip Thrust', 'glutes', Equipment.dumbbells),
  _Ex('Glute Bridge', 'glutes', Equipment.bodyweight),
  _Ex('Cable Crunch', 'core', Equipment.fullGym),
  _Ex('Plank', 'core', Equipment.bodyweight),
  _Ex('Dead Bug', 'core', Equipment.bodyweight),
];

// ───────────────────────── Day templates ─────────────────────────
class _Slot {
  final String muscle;
  final int count;
  final int offset; // skip the first N candidates (used to vary Full Body B)
  const _Slot(this.muscle, this.count, [this.offset = 0]);
}

class _DayTemplate {
  final String name;
  final String focus;
  final List<_Slot> slots;
  const _DayTemplate(this.name, this.focus, this.slots);
}

const _push = _DayTemplate('Push Day', 'Chest, shoulders, triceps', [
  _Slot('chest', 3),
  _Slot('shoulders', 1),
  _Slot('triceps', 1),
  _Slot('shoulders', 1, 1),
]);
const _pull = _DayTemplate('Pull Day', 'Back and biceps', [
  _Slot('back', 4),
  _Slot('biceps', 2),
]);
const _legs = _DayTemplate('Leg Day', 'Quads, hamstrings, glutes', [
  _Slot('quads', 2),
  _Slot('hamstrings', 2),
  _Slot('glutes', 1),
  _Slot('core', 1),
]);
const _upper = _DayTemplate('Upper Body', 'Chest, back, arms', [
  _Slot('chest', 2),
  _Slot('back', 2),
  _Slot('biceps', 1),
  _Slot('triceps', 1),
]);
const _lower = _DayTemplate('Lower Body', 'Quads, hamstrings, glutes', [
  _Slot('quads', 2),
  _Slot('hamstrings', 1),
  _Slot('glutes', 2),
  _Slot('core', 1),
]);
const _fullA = _DayTemplate('Full Body A', 'Whole body', [
  _Slot('chest', 1),
  _Slot('back', 1),
  _Slot('quads', 1),
  _Slot('shoulders', 1),
  _Slot('hamstrings', 1),
  _Slot('core', 1),
]);
const _fullB = _DayTemplate('Full Body B', 'Whole body', [
  _Slot('chest', 1, 1),
  _Slot('back', 1, 1),
  _Slot('quads', 1, 1),
  _Slot('glutes', 1),
  _Slot('triceps', 1),
  _Slot('core', 1, 1),
]);

// ───────────────────────── The calculator ─────────────────────────
class PlanGenerator {
  PlanGenerator._();

  static GeneratedPlan generate(UserProfile p) {
    final nutrition = calculateNutrition(p);
    final days = buildTraining(p);
    final avgSets =
        days.fold(0, (sum, d) => sum + d.totalSets) / days.length;
    final minutes = ((avgSets * 2.5 + 10) / 5).round() * 5;
    return GeneratedPlan(nutrition, days, minutes);
  }

  /// Exercises for the same muscle that the user can do with their equipment.
  static List<AltExercise> alternatives(String exerciseName, Equipment equipment,
      {int max = 3}) {
    final current = _catalog.where((e) => e.name == exerciseName).toList();
    if (current.isEmpty) return const [];
    final muscle = current.first.muscle;
    return [
      for (final e in _catalog)
        if (e.muscle == muscle &&
            e.name != exerciseName &&
            e.tier.index <= equipment.index)
          AltExercise(e.name, e.muscle, e.tier),
    ].take(max).toList();
  }

  /// Step 1: calories and macros.
  static NutritionTarget calculateNutrition(UserProfile p) {
    // Mifflin-St Jeor: resting energy use.
    final bmr = 10 * p.weightKg +
        6.25 * p.heightCm -
        5 * p.age +
        (p.sex == Sex.male ? 5 : -161);

    // Training days -> activity factor.
    final factor =
        p.daysPerWeek <= 3 ? 1.375 : (p.daysPerWeek == 4 ? 1.45 : 1.55);

    // Goal -> surplus / deficit.
    final mult = switch (p.goal) {
      Goal.buildMuscle => 1.10,
      Goal.loseFat => 0.82,
      Goal.getStronger => 1.03,
      Goal.stayActive => 1.00,
    };

    final floor = p.sex == Sex.male ? 1500 : 1200; // safety minimum
    final kcal = math.max(floor, (bmr * factor * mult / 10).round() * 10);

    final proteinPerKg = switch (p.goal) {
      Goal.buildMuscle => 2.0,
      Goal.loseFat => 2.2,
      Goal.getStronger => 2.0,
      Goal.stayActive => 1.6,
    };
    final protein = (p.weightKg * proteinPerKg).round();
    final fat = (p.weightKg * 0.9).round();
    final carbs = math.max(0, ((kcal - protein * 4 - fat * 9) / 4).round());

    return NutritionTarget(kcal, protein, carbs, fat);
  }

  /// Step 2: weekly split + exercises filtered by equipment.
  static List<PlanDay> buildTraining(UserProfile p) {
    final templates = _split(math.min(6, math.max(2, p.daysPerWeek)));
    return [for (final t in templates) _buildDay(t, p)];
  }

  static List<_DayTemplate> _split(int days) {
    switch (days) {
      case 2:
        return [_fullA, _fullB];
      case 3:
        return [_fullA, _fullB, _fullA];
      case 4:
        return [_push, _pull, _legs, _upper];
      case 5:
        return [_push, _pull, _legs, _upper, _lower];
      default:
        return [_push, _pull, _legs, _push, _pull, _legs];
    }
  }

  static PlanDay _buildDay(_DayTemplate t, UserProfile p) {
    final used = <String>{};
    final list = <PlannedExercise>[];

    for (final slot in t.slots) {
      final candidates = _catalog
          .where((e) => e.muscle == slot.muscle && e.tier.index <= p.equipment.index)
          .toList();
      final ordered = [
        ...candidates.skip(slot.offset),
        ...candidates.take(slot.offset),
      ];
      var added = 0;
      for (final e in ordered) {
        if (added == slot.count) break;
        if (used.contains(e.name)) continue;
        used.add(e.name);
        final isMain = list.isEmpty; // first exercise of the day = main lift
        final s = _scheme(p.goal, p.experience, isMain);
        list.add(PlannedExercise(e.name, e.muscle, s.$1, s.$2));
        added++;
      }
    }
    return PlanDay(t.name, t.focus, list);
  }

  /// Sets and reps by goal. Returns (sets, reps).
  static (int, int) _scheme(Goal goal, Experience exp, bool isMain) {
    var (sets, reps) = switch (goal) {
      Goal.buildMuscle => (isMain ? 4 : 3, isMain ? 8 : 10),
      Goal.getStronger => (isMain ? 5 : 3, isMain ? 5 : 8),
      Goal.loseFat => (3, 12),
      Goal.stayActive => (3, 10),
    };
    if (isMain && exp == Experience.beginner) sets = math.max(3, sets - 1);
    return (sets, reps);
  }
}
