import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/background_motion.dart';
import '../core/widgets/forma_ui.dart';
import '../models/user_model.dart';

/// "More" tab: a plain menu. It does NOT show the profile page; Profile is
/// just one entry in the list, like every other item.
class MoreScreen extends StatelessWidget {
  final UserModel user;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenNutrition;
  final VoidCallback? onOpenGroups;
  final VoidCallback? onGoalsAndPlan;
  final VoidCallback? onNotifications;
  final VoidCallback? onUnitsAndLanguage;
  final VoidCallback? onLogOut;
  final VoidCallback? onChangePassword;

  /// Plan, help and updates.
  final VoidCallback? onOpenPlans;
  final VoidCallback? onOpenFaq;
  final VoidCallback? onOpenSupport;
  final VoidCallback? onCheckUpdates;

  /// Null hides the Admin entry (the server still protects every admin action).
  final VoidCallback? onOpenAdmin;

  /// "Free" / "Pro" / "Max": shown under Plans and usage.
  final String planName;

  /// Offline sync: status line; tapping opens the sync details page.
  final String syncTitle;
  final String syncDetail;
  final VoidCallback? onSyncNow;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const MoreScreen({
    super.key,
    required this.user,
    this.onOpenProfile,
    this.onOpenNutrition,
    this.onOpenGroups,
    this.onGoalsAndPlan,
    this.onNotifications,
    this.onUnitsAndLanguage,
    this.onLogOut,
    this.onChangePassword,
    this.onOpenPlans,
    this.onOpenFaq,
    this.onOpenSupport,
    this.onCheckUpdates,
    this.onOpenAdmin,
    this.planName = '',
    this.syncTitle = 'All changes saved',
    this.syncDetail = '',
    this.onSyncNow,
    this.onNavTap,
    this.navIndex = FormaBottomNav.moreIndex,
  });

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      bottom: FormaBottomNav(currentIndex: navIndex, onTap: onNavTap),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        children: [
          const FormaPageTitle('More'),
          const SizedBox(height: 18),

          const FormaSectionLabel('Account'),
          const SizedBox(height: 10),
          FormaMenuTile(
            icon: Icons.person_outline_rounded,
            title: 'Profile',
            subtitle: user.name,
            onTap: onOpenProfile,
          ),
          const SizedBox(height: 22),

          const FormaSectionLabel('Train and eat'),
          const SizedBox(height: 10),
          FormaMenuTile(
            icon: Icons.restaurant_rounded,
            title: 'Nutrition',
            subtitle: 'Meals, macros and water',
            onTap: onOpenNutrition,
          ),
          const SizedBox(height: 12),
          FormaMenuTile(
            icon: Icons.group_outlined,
            title: 'Gym Crew',
            subtitle: 'Leaderboard and challenges',
            onTap: onOpenGroups,
          ),
          const SizedBox(height: 22),

          const FormaSectionLabel('Plan and help'),
          const SizedBox(height: 10),
          FormaMenuTile(
            icon: Icons.workspace_premium_rounded,
            title: 'Plans and usage',
            subtitle: planName.isEmpty
                ? 'Compare plans, see your AI allowance'
                : AppLocale.isArabic
                ? 'باقة $planName · رصيد الذكاء الاصطناعي'
                : '$planName plan · AI allowance',
            onTap: onOpenPlans,
          ),
          const SizedBox(height: 12),
          FormaMenuTile(
            icon: Icons.help_outline_rounded,
            title: 'Help & FAQ',
            subtitle: 'Answers to common questions',
            onTap: onOpenFaq,
          ),
          const SizedBox(height: 12),
          FormaMenuTile(
            icon: Icons.support_agent_rounded,
            title: 'Contact support',
            subtitle: 'Talk to the Forma team',
            onTap: onOpenSupport,
          ),
          if (onCheckUpdates != null) ...[
            const SizedBox(height: 12),
            FormaMenuTile(
              icon: Icons.system_update_rounded,
              title: 'Check for updates',
              subtitle: 'Get the latest version of Forma',
              onTap: onCheckUpdates,
            ),
          ],
          if (onOpenAdmin != null) ...[
            const SizedBox(height: 12),
            FormaMenuTile(
              icon: Icons.admin_panel_settings_outlined,
              title: 'Admin',
              subtitle: 'Support inbox and subscriptions',
              onTap: onOpenAdmin,
            ),
          ],
          const SizedBox(height: 22),

          const FormaSectionLabel('Data'),
          const SizedBox(height: 10),
          FormaMenuTile(
            icon: Icons.sync_rounded,
            title: syncTitle,
            subtitle: syncDetail.isEmpty
                ? 'Tap for details'
                : '${syncDetail.tr} ${'Tap for details'.tr}',
            onTap: onSyncNow,
          ),
          const SizedBox(height: 22),

          const FormaSectionLabel('Settings'),
          const SizedBox(height: 10),
          FormaMenuTile(
            icon: Icons.flag_outlined,
            title: 'Goals and plan',
            onTap: onGoalsAndPlan,
          ),
          const SizedBox(height: 12),
          FormaMenuTile(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            onTap: onNotifications,
          ),
          const SizedBox(height: 12),
          FormaMenuTile(
            icon: Icons.language_rounded,
            title: 'Language',
            onTap: onUnitsAndLanguage,
          ),
          if (onChangePassword != null) ...[
            const SizedBox(height: 12),
            FormaMenuTile(
              icon: Icons.lock_outline_rounded,
              title: 'Change password',
              onTap: onChangePassword,
            ),
          ],
          const SizedBox(height: 12),
          const _BackgroundAnimationTile(),
          const SizedBox(height: 22),

          Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onLogOut,
              child: SizedBox(
                height: 56,
                width: double.infinity,
                child: Center(
                  child: Text(
                    'Log out'.tr,
                    style: formaText(16, FontWeight.w800, AppColors.danger),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Settings switch: flowing background animation on every page, on or off.
class _BackgroundAnimationTile extends StatelessWidget {
  const _BackgroundAnimationTile();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: BackgroundMotion.enabled,
      builder: (context, on, _) => Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        child: SwitchListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          activeThumbColor: AppColors.primary,
          secondary: const Icon(Icons.waves_rounded, color: AppColors.primary),
          title: Text(
            'Background animation'.tr,
            style: formaText(16, FontWeight.w700, AppColors.textPrimary),
          ),
          subtitle: Text(
            (on ? 'On: flowing ribbons on every page'.tr : 'Off: plain background'.tr)
                .tr,
            style: formaText(13, FontWeight.w400, AppColors.textMuted),
          ),
          value: on,
          onChanged: (v) => BackgroundMotion.set(v),
        ),
      ),
    );
  }
}
