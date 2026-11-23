/// Onboarding answers (typed, validated by the About-you screen).
enum Gender { male, female }

enum ExperienceLevel {
  beginner('Beginner'),
  intermediate('Intermediate'),
  advanced('Advanced');

  final String label;
  const ExperienceLevel(this.label);
}

enum EquipmentAccess {
  fullGym('Full gym'),
  dumbbells('Dumbbells'),
  bodyweight('Bodyweight');

  final String label;
  const EquipmentAccess(this.label);
}

/// Values are typed (not strings) so they can go straight into the profile
/// request later, and are validated before [AboutYouScreen.onBuildPlan] fires.
class AboutYouData {
  final Gender gender;
  final int age;
  final double heightCm;
  final double weightKg;
  final int daysPerWeek;
  final ExperienceLevel experience;
  final EquipmentAccess equipment;
  const AboutYouData({
    required this.gender,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.daysPerWeek,
    required this.experience,
    required this.equipment,
  });
}
