import '../core/l10n/app_locale.dart';

/// Onboarding answers (typed, validated by the About-you screen).
enum Gender { male, female }

enum ExperienceLevel {
  beginner('Beginner'),
  intermediate('Intermediate'),
  advanced('Advanced');

  final String _label;
  const ExperienceLevel(this._label);

  String get label => _label.tr;
}

enum EquipmentAccess {
  fullGym('Full gym'),
  dumbbells('Dumbbells'),
  bodyWeight('Bodyweight'); // API: BODY_WEIGHT

  final String _label;
  const EquipmentAccess(this._label);

  String get label => _label.tr;
}

/// Values are typed (not strings) so they can go straight into the profile
/// request later, and are validated before [AboutYouScreen.onBuildPlan] fires.
class AboutYouData {
  final Gender gender;
  final DateTime birthDate;
  final double heightCm;
  final double weightKg;
  final int daysPerWeek;
  final ExperienceLevel experience;
  final EquipmentAccess equipment;
  const AboutYouData({
    required this.gender,
    required this.birthDate,
    required this.heightCm,
    required this.weightKg,
    required this.daysPerWeek,
    required this.experience,
    required this.equipment,
  });

  int get age => ageOn(birthDate);
}

/// Whole years between [birth] and today.
int ageOn(DateTime birth, [DateTime? today]) {
  final t = today ?? DateTime.now();
  var a = t.year - birth.year;
  if (t.month < birth.month || (t.month == birth.month && t.day < birth.day)) {
    a--;
  }
  return a;
}
