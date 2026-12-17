import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/reminders.dart';
import '../core/widgets/forma_ui.dart';
import '../state/reminder_controller.dart';

/// More > Notifications: hydration and workout reminders.
/// Changes are saved at once (no Save button) and the screen says so.
///
/// Reminders are real system notifications once the user allows them. The
/// screen never talks to the OS itself: [isPermissionGranted] and
/// [onRequestPermission] are provided by the shell.
class NotificationsScreen extends StatefulWidget {
  final ReminderController controller;
  final VoidCallback? onBack;

  /// Whether the OS currently lets Forma show notifications.
  final Future<bool> Function()? isPermissionGranted;

  /// Shows the OS permission prompt; returns whether it was granted.
  final Future<bool> Function()? onRequestPermission;

  const NotificationsScreen({
    super.key,
    required this.controller,
    this.onBack,
    this.isPermissionGranted,
    this.onRequestPermission,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with WidgetsBindingObserver {
  /// null = still checking.
  bool? _granted;
  bool _asking = false;

  ReminderController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The user may have changed the permission in the phone's settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshPermission();
  }

  Future<void> _refreshPermission() async {
    final check = widget.isPermissionGranted;
    if (check == null) return;
    final ok = await check();
    if (mounted) setState(() => _granted = ok);
  }

  Future<void> _ask() async {
    final request = widget.onRequestPermission;
    if (request == null || _asking) return;
    setState(() => _asking = true);
    final ok = await request();
    if (!mounted) return;
    setState(() {
      _asking = false;
      _granted = ok;
    });
  }

  /// Turning a reminder ON is the natural moment to ask for permission.
  void _toggle(ReminderSettings next, bool turnedOn) {
    _c.update(next);
    if (turnedOn && _granted == false) _ask();
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) {
          final s = _c.settings;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  FormaSquareIconButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: widget.onBack ?? () => Navigator.maybePop(context),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        'Notifications'.tr,
                        style: formaText(
                          20,
                          FontWeight.w800,
                          AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Reminders arrive as phone notifications, even when Forma is '
                'closed. Changes are saved automatically.'.tr,
                style: formaText(
                  14,
                  FontWeight.w400,
                  AppColors.textMuted,
                  h: 1.35,
                ),
              ),
              const SizedBox(height: 18),

              if (widget.isPermissionGranted != null && _granted != null) ...[
                _PermissionPanel(
                  granted: _granted!,
                  asking: _asking,
                  onAllow: _ask,
                ),
                const SizedBox(height: 14),
              ],

              FormaPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SwitchRow(
                      icon: Icons.water_drop_rounded,
                      iconColor: AppColors.water,
                      title: 'Hydration reminders'.tr,
                      subtitle: 'A water reminder every 2 hours'.tr,
                      value: s.hydrationEnabled,
                      onChanged: (v) =>
                          _toggle(s.copyWith(hydrationEnabled: v), v),
                    ),
                    if (s.hydrationEnabled) ...[
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Expanded(
                            child: FormaStepper(
                              label: 'FROM',
                              value: hourLabel(s.startHour),
                              onMinus: s.startHour > 0
                                  ? () => _c.update(
                                      s.copyWith(startHour: s.startHour - 1),
                                    )
                                  : null,
                              onPlus: s.startHour < s.endHour - 1
                                  ? () => _c.update(
                                      s.copyWith(startHour: s.startHour + 1),
                                    )
                                  : null,
                            ),
                          ),
                          Expanded(
                            child: FormaStepper(
                              label: 'UNTIL',
                              value: hourLabel(s.endHour),
                              onMinus: s.endHour > s.startHour + 1
                                  ? () => _c.update(
                                      s.copyWith(endHour: s.endHour - 1),
                                    )
                                  : null,
                              onPlus: s.endHour < 24
                                  ? () => _c.update(
                                      s.copyWith(endHour: s.endHour + 1),
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'You get a reminder every 2 hours inside this window. '
                        'While Forma is open, Home also shows a one-tap '
                        '+250 ml if you fall behind.'.tr,
                        style: formaText(
                          13,
                          FontWeight.w400,
                          AppColors.textMuted,
                          h: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormaPanel(
                child: _SwitchRow(
                  icon: Icons.fitness_center,
                  iconColor: AppColors.primary,
                  title: 'Workout reminder'.tr,
                  subtitle: 'At 17:00 on training days. Skipped once you have trained.'.tr,
                  value: s.workoutEnabled,
                  onChanged: (v) => _toggle(s.copyWith(workoutEnabled: v), v),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Shows whether the phone lets Forma send notifications, with an Allow button.
class _PermissionPanel extends StatelessWidget {
  final bool granted;
  final bool asking;
  final VoidCallback onAllow;
  const _PermissionPanel({
    required this.granted,
    required this.asking,
    required this.onAllow,
  });

  @override
  Widget build(BuildContext context) {
    if (granted) {
      return FormaPanel(
        highlighted: true,
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.primary,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Phone notifications are on'.tr,
                style: formaText(15, FontWeight.w700, AppColors.textPrimary),
              ),
            ),
          ],
        ),
      );
    }
    return FormaPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_off_outlined,
                color: AppColors.textMuted,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Phone notifications are off'.tr,
                  style: formaText(15, FontWeight.w700, AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Allow notifications to get reminders when Forma is closed. '
            'If the prompt does not appear, turn them on for Forma in your '
            'phone settings.'.tr,
            style: formaText(13, FontWeight.w400, AppColors.textMuted, h: 1.35),
          ),
          const SizedBox(height: 12),
          FormaSecondaryButton(
            label: asking ? 'Asking...' : 'Allow notifications',
            onTap: asking ? null : onAllow,
          ),
        ],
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
              Text(
                title,
                style: formaText(17, FontWeight.w800, AppColors.textPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: formaText(13, FontWeight.w400, AppColors.textMuted),
              ),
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
