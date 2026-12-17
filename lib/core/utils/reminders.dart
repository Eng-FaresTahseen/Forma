import '../l10n/app_locale.dart';
import 'json_utils.dart';

/// Reminder preferences, kept on the phone (Notifications screen).
///
/// Reminders appear on the Home screen while the app is open. They are NOT
/// system push notifications (see APP_SETUP.md for how to add those).
class ReminderSettings {
  final bool hydrationEnabled;

  /// Hydration window [startHour, endHour): 0..23 and 1..24.
  final int startHour;
  final int endHour;
  final bool workoutEnabled;

  const ReminderSettings({
    this.hydrationEnabled = true,
    this.startHour = 8,
    this.endHour = 22,
    this.workoutEnabled = true,
  });

  ReminderSettings copyWith({
    bool? hydrationEnabled,
    int? startHour,
    int? endHour,
    bool? workoutEnabled,
  }) {
    final s = (startHour ?? this.startHour).clamp(0, 22).toInt();
    final e = (endHour ?? this.endHour).clamp(s + 1, 24).toInt();
    return ReminderSettings(
      hydrationEnabled: hydrationEnabled ?? this.hydrationEnabled,
      startHour: s,
      endHour: e,
      workoutEnabled: workoutEnabled ?? this.workoutEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'hydrationEnabled': hydrationEnabled,
    'startHour': startHour,
    'endHour': endHour,
    'workoutEnabled': workoutEnabled,
  };

  /// Forgiving: a missing or damaged value falls back to the default.
  factory ReminderSettings.fromJson(Map<String, dynamic> j) =>
      const ReminderSettings().copyWith(
        hydrationEnabled: asBool(j['hydrationEnabled'], true),
        startHour: asInt(j['startHour'], 8),
        endHour: asInt(j['endHour'], 22),
        workoutEnabled: asBool(j['workoutEnabled'], true),
      );
}

enum ReminderKind { hydration, workout }

/// One reminder card for the Home screen.
class ReminderNudge {
  final ReminderKind kind;
  final String message;
  final String actionLabel;

  /// Hydration only: how much water the action button adds.
  final int addMl;
  const ReminderNudge({
    required this.kind,
    required this.message,
    required this.actionLabel,
    this.addMl = 0,
  });
}

/// Compares what the user drank with how far the day's drinking window has
/// gone. Water is expected to be spread evenly from [startHour] to [endHour];
/// when the user is behind by more than ~10 % of the goal (at least 250 ml)
/// a nudge is returned. Pure function: no clock, no UI.
ReminderNudge? hydrationNudge({
  required DateTime now,
  required ReminderSettings settings,
  required double drankMl,
  required double goalMl,
}) {
  if (!settings.hydrationEnabled || goalMl <= 0 || drankMl >= goalMl) {
    return null;
  }
  final minutes = now.hour * 60 + now.minute;
  final start = settings.startHour * 60;
  final end = settings.endHour * 60;
  if (minutes < start || minutes >= end) return null;

  final progress = ((minutes - start) / (end - start))
      .clamp(0.0, 1.0)
      .toDouble();
  final behind = goalMl * progress - drankMl;
  final threshold = (goalMl * 0.10).clamp(250.0, 500.0).toDouble();
  if (behind < threshold) return null;

  final behindMl = (behind / 50).round() * 50;
  final add = behind >= 750 ? 500 : 250;
  return ReminderNudge(
    kind: ReminderKind.hydration,
    message: l10n('You are about $behindMl ml behind on water. Have a glass now.', 'ينقصك حوالي $behindMl مل من الماء. اشرب كوبًا الآن.'),
    actionLabel: l10n('+$add ml', '+$add مل'),
    addMl: add,
  );
}

/// A gentle reminder in the late afternoon when today's planned workout has
/// not been done. Pure function.
ReminderNudge? workoutNudge({
  required DateTime now,
  required ReminderSettings settings,
  required bool isTrainingDay,
  required bool done,
  String title = 'workout',
}) {
  if (!settings.workoutEnabled || !isTrainingDay || done) return null;
  if (now.hour < 16 || now.hour >= 22) return null;
  return ReminderNudge(
    kind: ReminderKind.workout,
    message:
        l10n('Your $title is planned for today. There is still time to fit it in.', 'تمرين $title مخطط لهذا اليوم. ما زال لديك وقت لإدراجه.'),
    actionLabel: 'Start'.tr,
  );
}

/// "08:00", "22:00", "24:00"
String hourLabel(int hour) => '${hour.toString().padLeft(2, '0')}:00';
