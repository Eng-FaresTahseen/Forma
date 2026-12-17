import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

class WorkoutCompleteScreen extends StatelessWidget {
  /// First name of the signed-in user (UserModel.firstName).
  final String userName;
  final String workoutName;
  final String time;
  final String volume;
  final String sets;
  final String newPrs;

  /// Shown in the Gym Crew card; null hides the card (not in a crew).
  final String? crewMessage;
  final VoidCallback? onShareToGroup;
  final VoidCallback? onBackToDashboard;

  const WorkoutCompleteScreen({
    super.key,
    required this.userName,
    required this.workoutName,
    required this.time,
    required this.volume,
    required this.sets,
    required this.newPrs,
    this.crewMessage,
    this.onShareToGroup,
    this.onBackToDashboard,
  });

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
        child: Column(
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryGlowStrong,
                    blurRadius: 50,
                    spreadRadius: 6,
                  ),
                ],
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 56,
                color: AppColors.onPrimary,
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Workout complete'.tr,
              style: formaText(
                32,
                FontWeight.w800,
                AppColors.textPrimary,
                ls: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n(
                '$workoutName finished. Nice work, $userName.',
                'أنهيت ${workoutName.tr}. أحسنت يا $userName.',
              ),
              textAlign: TextAlign.center,
              style: formaText(16, FontWeight.w400, AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _StatCard(label: 'TIME', value: time),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(label: 'VOLUME', value: volume),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatCard(label: 'SETS', value: sets),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(label: 'NEW PR'.tr, value: newPrs),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (crewMessage != null) ...[
              FormaPanel(
                highlighted: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GYM CREW'.tr,
                      style: formaText(
                        12,
                        FontWeight.w700,
                        AppColors.textMuted,
                        ls: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      crewMessage!,
                      style: formaText(
                        17,
                        FontWeight.w700,
                        AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            FormaSecondaryButton(
              label: 'Share to group',
              onTap: onShareToGroup,
            ),
            const SizedBox(height: 14),
            FormaPrimaryButton(
              label: 'Back to dashboard',
              onTap: onBackToDashboard,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.tr,
            style: formaText(12, FontWeight.w700, AppColors.textMuted, ls: 1.2),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: formaText(30, FontWeight.w800, AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}
