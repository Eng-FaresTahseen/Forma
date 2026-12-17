
import 'package:flutter/material.dart';

import '../../models/subscription_models.dart';
import '../config/plan_labels.dart';
import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';
import 'forma_ui.dart';

/// Small canonical plan badge (FREE, PRO or MAX).
class PlanBadge extends StatelessWidget {
  final String planCode;

  const PlanBadge({super.key, this.planCode = 'FREE'});

  @override
  Widget build(BuildContext context) {
    final normalized = planCode.toUpperCase();
    final paid = normalized == 'PRO' || normalized == 'MAX';

    final color = paid ? AppColors.primary : AppColors.textMuted;

    final label = switch (normalized) {
      'PRO' => 'PRO',
      'MAX' => 'MAX',
      _ => 'FREE',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: paid ? AppColors.primaryGlow : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: paid ? AppColors.primaryBorder : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (paid) ...[
            Icon(
              Icons.workspace_premium_rounded,
              size: 14,
              color: color,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: formaText(11, FontWeight.w800, color, ls: 1),
          ),
        ],
      ),
    );
  }
}

/// "Your plan" card: which plan the user is on, what it includes,
/// and an Upgrade button on the Free plan.
class PlanPanel extends StatelessWidget {
  final SubscriptionInfo info;

  /// Opens the Pro access flow (Free plan).
  final VoidCallback? onUpgrade;

  /// Legacy cancellation callback. Optional.
  final VoidCallback? onCancel;

  const PlanPanel({
    super.key,
    required this.info,
    this.onUpgrade,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      highlighted: info.isPaid,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  info.planName,
                  style: formaText(
                    26,
                    FontWeight.w800,
                    info.isPaid
                        ? AppColors.primary
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              PlanBadge(planCode: info.planCode),
            ],
          ),
          const SizedBox(height: 6),

          Text(
            info.isMax
                ? 'Your administrator-assigned Max plan is active. It keeps its own higher limits and features; Max is not offered for purchase.'.tr
                : info.isPro
                    ? 'Pro gives you more Shafeq conversations, full workout and nutrition plan widgets, up to 5 meal-photo analyses each day, and a larger monthly AI allowance.'.tr
                    : 'Free includes the core Forma experience and limited plan widgets. Pro unlocks full workout and nutrition widgets, meal-photo analysis, more Shafeq usage, and a larger monthly AI allowance.'.tr,
            style: formaText(
              14,
              FontWeight.w400,
              AppColors.textMuted,
              h: 1.35,
            ),
          ),

          // Pro plan details.
          if (info.isPro) ...[
            const SizedBox(height: 8),
            Text(
              PlanLabels.proMonthlyPriceLabel,
              style: formaText(
                14,
                FontWeight.w800,
                AppColors.primary,
              ),
            ),

            if (onCancel != null) ...[
              const SizedBox(height: 12),
              GestureDetector(
                onTap: onCancel,
                child: Text(
                  'Switch back to Free'.tr,
                  style: formaText(
                    14,
                    FontWeight.w800,
                    AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ],

          // Free plan upgrade option.
          if (info.isFree && onUpgrade != null) ...[
            const SizedBox(height: 14),
            Text(
              PlanLabels.proMonthlyPriceLabel,
              style: formaText(
                15,
                FontWeight.w800,
                AppColors.primary,
              ),
            ),
            const SizedBox(height: 10),
            FormaPrimaryButton(
              label: 'Get Pro'.tr,
              onTap: onUpgrade,
            ),
          ],
        ],
      ),
    );
  }
}
