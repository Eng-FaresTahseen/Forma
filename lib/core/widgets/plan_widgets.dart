import '../l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../../models/subscription_models.dart';
import '../theme/app_colors.dart';
import 'forma_ui.dart';

/// Small "PREMIUM" (green) or "FREE" (grey) tag.
class PlanBadge extends StatelessWidget {
  final bool premium;
  const PlanBadge({super.key, required this.premium});

  @override
  Widget build(BuildContext context) {
    final color = premium ? AppColors.primary : AppColors.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: premium ? AppColors.primaryGlow : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: premium ? AppColors.primaryBorder : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (premium) ...[
            Icon(Icons.workspace_premium_rounded, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            premium ? 'PREMIUM' : 'FREE'.tr,
            style: formaText(11, FontWeight.w800, color, ls: 1),
          ),
        ],
      ),
    );
  }
}

/// "Your plan" card: which plan the user is on, what it includes, and an
/// Upgrade button on the Free plan. Used in Goals and plan.
class PlanPanel extends StatelessWidget {
  final SubscriptionInfo info;

  /// Opens the Premium popup (Free plan).
  final VoidCallback? onUpgrade;

  /// Goes back to Free (Premium plan). Optional.
  final VoidCallback? onCancel;
  const PlanPanel({
    super.key,
    required this.info,
    this.onUpgrade,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final premium = info.premium;
    return FormaPanel(
      highlighted: premium,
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
                    premium ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
              ),
              PlanBadge(premium: premium),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            premium
                ? 'Meal photos in Add food and with Shafeq, and a bigger '
                      'daily AI allowance.'.tr
                : 'Upgrade to estimate calories from a photo of your meal, '
                      'in Add food and with Shafeq.'.tr,
            style: formaText(14, FontWeight.w400, AppColors.textMuted, h: 1.35),
          ),
          if (premium) ...[
            if (info.canSubscribe) ...[
              const SizedBox(height: 8),
              Text(
                info.monthlyLabel,
                style: formaText(14, FontWeight.w700, AppColors.textPrimary),
              ),
            ],
            if (onCancel != null) ...[
              const SizedBox(height: 12),
              GestureDetector(
                onTap: onCancel,
                child: Text(
                  'Switch back to Free'.tr,
                  style: formaText(14, FontWeight.w800, AppColors.textMuted),
                ),
              ),
            ],
          ] else if (onUpgrade != null) ...[
            const SizedBox(height: 14),
            FormaPrimaryButton(
              label: info.canSubscribe
                  ? l10n('Go Premium · ${info.monthlyLabel}', 'اشترك في Premium · ${info.monthlyLabel}')
                  : 'Get Premium',
              onTap: onUpgrade,
            ),
          ],
        ],
      ),
    );
  }
}
