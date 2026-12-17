
import 'package:flutter/material.dart';

import '../core/config/plan_labels.dart';
import '../core/l10n/app_locale.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../state/pro_request_controller.dart';
import '../state/subscription_controller.dart';
import 'plans_screen.dart';

/// The Pro access popup. Shown when a Free user taps the photo icon
/// in Add food or with Shafeq (and from the Upgrade buttons).
///
/// Returns true when the user has paid-plan access afterwards.
Future<bool> showPremiumSheet(
  BuildContext context,
  SubscriptionController subscription, {
  ProRequestController? proRequests,
}) async {
  if (subscription.isPremium) return true;

  final subscribed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PremiumSheet(
      subscription: subscription,
      proRequests: proRequests,
    ),
  );

  return subscribed ?? false;
}

class _PremiumSheet extends StatefulWidget {
  final SubscriptionController subscription;
  final ProRequestController? proRequests;

  const _PremiumSheet({
    required this.subscription,
    this.proRequests,
  });

  @override
  State<_PremiumSheet> createState() => _PremiumSheetState();
}

class _PremiumSheetState extends State<_PremiumSheet> {
  bool _working = false;

  /// Redeem an activation code.
  /// The subscription is refreshed after successful redemption.
  Future<void> _redeem() async {
    if (_working || widget.proRequests == null) return;

    setState(() => _working = true);

    try {
      final ok = await showRedeemCodeSheet(
        context,
        widget.proRequests!,
        onRedeemed: widget.subscription.refresh,
      );

      if (!mounted) return;

      if (ok) {
        Navigator.of(context).pop(widget.subscription.isPremium);
      } else {
        setState(() => _working = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _working = false);
    }
  }

  /// Send a Pro activation request to the Forma team.
  Future<void> _request() async {
    if (_working || widget.proRequests == null) return;

    setState(() => _working = true);

    try {
      final sent = await showProRequestSheet(
        context,
        widget.proRequests!,
      );

      if (!mounted) return;

      if (sent) {
        Navigator.of(context).pop(false);
      } else {
        setState(() => _working = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final manual = widget.proRequests != null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(28),
        ),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sheet handle.
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.track,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Pro icon.
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.primaryGlow,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: AppColors.primary,
                  size: 30,
                ),
              ),

              const SizedBox(height: 14),

              Text(
                'Forma Pro'.tr,
                style: formaText(
                  26,
                  FontWeight.w800,
                  AppColors.textPrimary,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                'Snap your meal. Let the AI count the calories.'.tr,
                style: formaText(
                  15,
                  FontWeight.w400,
                  AppColors.textMuted,
                ),
              ),

              const SizedBox(height: 18),

              // Pro benefits.
              _Benefit(
                icon: Icons.photo_camera_rounded,
                text: 'Add food from a photo: calories and macros estimated'.tr,
              ),

              _Benefit(
                icon: Icons.chat_bubble_rounded,
                text: 'Send meal photos to Shafeq'.tr,
              ),

              _Benefit(
                icon: Icons.bolt_rounded,
                text: 'A bigger daily AI allowance'.tr,
              ),

              const SizedBox(height: 14),

              Text(
                PlanLabels.proMonthlyPriceLabel,
                style: formaText(
                  34,
                  FontWeight.w800,
                  AppColors.primary,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                'Pro activation is handled by the Forma team. Redeem a code or send a request.'.tr,
                style: formaText(
                  14,
                  FontWeight.w400,
                  AppColors.textMuted,
                  h: 1.4,
                ),
              ),

              const SizedBox(height: 16),

              if (manual) ...[
                FormaPrimaryButton(
                  label: 'I have a code'.tr,
                  loading: _working,
                  onTap: _working ? null : _redeem,
                ),

                const SizedBox(height: 10),

                FormaSecondaryButton(
                  label: l10n(
                    'Request ${PlanLabels.paid}',
                    'اطلب ${PlanLabels.paid}',
                  ),
                  onTap: _working ? null : _request,
                ),
              ] else
                FormaPanel(
                  child: Text(
                    'Contact the Forma team to activate Pro.'.tr,
                    style: formaText(
                      14,
                      FontWeight.w500,
                      AppColors.textMuted,
                      h: 1.4,
                    ),
                  ),
                ),

              const SizedBox(height: 10),

              FormaSecondaryButton(
                label: 'Not now'.tr,
                onTap: _working
                    ? null
                    : () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Benefit({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: formaText(
                15,
                FontWeight.w600,
                AppColors.textPrimary,
                h: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
