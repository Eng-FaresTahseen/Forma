import '../core/utils/json_utils.dart';
import 'about_you_data.dart';
import 'nutrition_models.dart';
import 'progress_models.dart';
import 'workout_models.dart';

/// Body of POST /api/profile/onboarding.
///
/// One request for the three onboarding steps so the server can create the
/// profile, nutrition goal and workout plan atomically (all or nothing).
class OnboardingRequest {
  final GoalType goal;
  final AboutYouData about;
  const OnboardingRequest(this.goal, this.about);

  Map<String, dynamic> toJson() => {
        'goal': apiName(goal),
        'gender': apiName(about.gender),
        'age': about.age,
        'heightCm': about.heightCm,
        'weightKg': about.weightKg,
        'daysPerWeek': about.daysPerWeek,
        'experience': apiName(about.experience),
        'equipment': apiName(about.equipment),
      };
}

class UserProfile {
  final GoalType goal;
  final Gender gender;
  final int age;
  final double heightCm, weightKg;
  final int daysPerWeek;
  final ExperienceLevel experience;
  final EquipmentAccess equipment;
  final double? targetWeightKg;
  const UserProfile({
    required this.goal,
    required this.gender,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.daysPerWeek,
    required this.experience,
    required this.equipment,
    this.targetWeightKg,
  });

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        goal: parseEnum(GoalType.values, j['goal'], GoalType.buildMuscle),
        gender: parseEnum(Gender.values, j['gender'], Gender.male),
        age: asInt(j['age']),
        heightCm: asDouble(j['heightCm']),
        weightKg: asDouble(j['weightKg']),
        daysPerWeek: asInt(j['daysPerWeek'], 3),
        experience: parseEnum(
            ExperienceLevel.values, j['experience'], ExperienceLevel.beginner),
        equipment: parseEnum(
            EquipmentAccess.values, j['equipment'], EquipmentAccess.fullGym),
        targetWeightKg:
            j['targetWeightKg'] == null ? null : asDouble(j['targetWeightKg']),
      );

  /// "Intermediate · Build muscle"
  String get levelAndGoal => '${experience.label} · ${goal.label}';

  bool equipmentAvailable(ExerciseDef e) => switch (equipment) {
        EquipmentAccess.fullGym => true,
        EquipmentAccess.dumbbells =>
          e.equipment == Equipment.dumbbell ||
              e.equipment == Equipment.bodyweight,
        EquipmentAccess.bodyweight => e.equipment == Equipment.bodyweight,
      };
}

/// What onboarding returns: everything the app needs to show "Plan ready".
class OnboardingResult {
  final UserProfile profile;
  final NutritionGoal nutritionGoal;
  final WorkoutPlan plan;
  const OnboardingResult(this.profile, this.nutritionGoal, this.plan);

  factory OnboardingResult.fromJson(Map<String, dynamic> j) => OnboardingResult(
        UserProfile.fromJson(asObject(j['profile'])),
        NutritionGoal.fromJson(asObject(j['nutritionGoal'])),
        WorkoutPlan.fromJson(asObject(j['workoutPlan'])),
      );
}
