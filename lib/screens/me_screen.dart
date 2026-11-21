import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

/// Design page: Me tab (profile and settings menu).
class MeScreen extends StatelessWidget {
  final String name;
  final String initials;
  final String levelAndGoal;
  final int streakDays;
  final int workouts;
  final VoidCallback? onOpenProgress;
  final VoidCallback? onGoalsAndPlan;
  final VoidCallback? onNotifications;
  final VoidCallback? onUnitsAndLanguage;
  final VoidCallback? onLogOut;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const MeScreen({
    super.key,
    this.name = 'Alex Morgan',
    this.initials = 'AL',
    this.levelAndGoal = 'Intermediate · Build muscle',
    this.streakDays = 7,
    this.workouts = 48,
    this.onOpenProgress,
    this.onGoalsAndPlan,
    this.onNotifications,
    this.onUnitsAndLanguage,
    this.onLogOut,
    this.onNavTap,
    this.navIndex = 4,
  });

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      bottom: FormaBottomNav(currentIndex: navIndex, onTap: onNavTap),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Text(
                  'Me',
                  style: formaText(
                    36,
                    FontWeight.w800,
                    AppColors.textPrimary,
                    ls: -0.5,
                  ),
                ),
              ),
              const FormaSquareIconButton(icon: Icons.person_outline),
            ],
          ),
          const SizedBox(height: 18),

          // Profile card
          FormaPanel(
            highlighted: true,
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    initials,
                    style: formaText(32, FontWeight.w800, AppColors.onPrimary),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: formaText(
                          26,
                          FontWeight.w800,
                          AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        levelAndGoal,
                        style: formaText(
                          16,
                          FontWeight.w400,
                          AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Streak and workouts
          Row(
            children: [
              Expanded(
                child: _StatPanel(label: 'STREAK', value: '$streakDays days'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatPanel(label: 'WORKOUTS', value: '$workouts'),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Menu
          _MenuTile(title: 'Progress and stats', onTap: onOpenProgress),
          const SizedBox(height: 12),
          _MenuTile(title: 'Goals and plan', onTap: onGoalsAndPlan),
          const SizedBox(height: 12),
          _MenuTile(title: 'Notifications', onTap: onNotifications),
          const SizedBox(height: 12),
          _MenuTile(title: 'Units and language', onTap: onUnitsAndLanguage),
          const SizedBox(height: 16),

          // Log out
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
                    'Log out',
                    style: formaText(
                      16,
                      FontWeight.w800,
                      Colors.redAccent.shade100,
                    ),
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

class _StatPanel extends StatelessWidget {
  final String label;
  final String value;
  const _StatPanel({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: formaText(13, FontWeight.w700, AppColors.textMuted, ls: 1.2),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: formaText(32, FontWeight.w800, AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final String title;
  final VoidCallback? onTap;
  const _MenuTile({required this.title, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: FormaPanel(
          padding: const EdgeInsets.fromLTRB(22, 20, 18, 20),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: formaText(18, FontWeight.w800, AppColors.textPrimary),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textPrimary),
            ],
          ),
        ),
      ),
    );
  }
}
