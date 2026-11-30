import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/reminders.dart';
import '../core/widgets/forma_ui.dart';
import '../state/reminder_controller.dart';

/// More > Notifications: hydration and workout reminders.
/// Changes are saved at once (no Save button) and the screen says so.
class NotificationsScreen extends StatelessWidget {
  final ReminderController controller;
  final VoidCallback? onBack;
  const NotificationsScreen({super.key, required this.controller, this.onBack});

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final s = controller.settings;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  FormaSquareIconButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: onBack ?? () => Navigator.maybePop(context),
                  ),
                  Expanded(
                    child: Center(
                      child: Text('Notifications',
                          style: formaText(20, FontWeight.w800, AppColors.textPrimary)),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                  'Reminders show on your Home screen while Forma is open. '
                  'Changes are saved automatically.',
                  style: formaText(14, FontWeight.w400, AppColors.textMuted, h: 1.35)),
              const SizedBox(height: 18),

              FormaPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SwitchRow(
                      icon: Icons.water_drop_rounded,
                      iconColor: AppColors.water,
                      title: 'Hydration reminders',
                      subtitle: 'Nudges you when you are behind on water',
                      value: s.hydrationEnabled,
                      onChanged: (v) =>
                          controller.update(s.copyWith(hydrationEnabled: v)),
                    ),
                    if (s.hydrationEnabled) ...[
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          FormaStepper(
                            label: 'FROM',
                            value: hourLabel(s.startHour),
                            onMinus: s.startHour > 0
                                ? () => controller
                                    .update(s.copyWith(startHour: s.startHour - 1))
                                : null,
                            onPlus: s.startHour < s.endHour - 1
                                ? () => controller
                                    .update(s.copyWith(startHour: s.startHour + 1))
                                : null,
                          ),
                          FormaStepper(
                            label: 'UNTIL',
                            value: hourLabel(s.endHour),
                            onMinus: s.endHour > s.startHour + 1
                                ? () => controller
                                    .update(s.copyWith(endHour: s.endHour - 1))
                                : null,
                            onPlus: s.endHour < 24
                                ? () => controller
                                    .update(s.copyWith(endHour: s.endHour + 1))
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                          'Water is spread evenly across this window. If you '
                          'fall behind you get a reminder with a one-tap +250 ml.',
                          style: formaText(13, FontWeight.w400, AppColors.textMuted,
                              h: 1.35)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormaPanel(
                child: _SwitchRow(
                  icon: Icons.fitness_center,
                  iconColor: AppColors.primary,
                  title: 'Workout reminder',
                  subtitle: 'In the late afternoon if today\'s workout is not done',
                  value: s.workoutEnabled,
                  onChanged: (v) =>
                      controller.update(s.copyWith(workoutEnabled: v)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: iconColor, size: 28),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: formaText(17, FontWeight.w800, AppColors.textPrimary)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: formaText(13, FontWeight.w400, AppColors.textMuted)),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.onPrimary,
          activeTrackColor: AppColors.primary,
        ),
      ],
    );
  }
}
