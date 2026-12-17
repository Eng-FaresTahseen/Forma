import '../core/l10n/app_locale.dart';
import '../core/config/plan_labels.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../core/widgets/plan_widgets.dart';
import '../models/subscription_models.dart';
import '../models/user_model.dart';

/// Profile page (opened from More or the Home avatar). Shows the data that
/// lives on the backend `User`: name, email, publicId, createdAt.
class ProfileScreen extends StatefulWidget {
  final UserModel user;
  final ImageProvider? avatar;

  /// e.g. "Intermediate · Build muscle" (from the profile / goal later).
  final String levelAndGoal;
  final int streakDays;
  final int workouts;
  final VoidCallback? onBack;

  /// The user's plan (Free / Premium), shown under the name and in Account.
  final SubscriptionInfo subscription;

  /// "Upgrade" on the Free plan (opens the Premium popup).
  final VoidCallback? onUpgrade;

  const ProfileScreen({
    super.key,
    required this.user,
    this.avatar,
    this.levelAndGoal = '',
    this.streakDays = 0,
    this.workouts = 0,
    this.onBack,
    this.subscription = const SubscriptionInfo(),
    this.onUpgrade,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _copied = false;

  Future<void> _copyId() async {
    await Clipboard.setData(ClipboardData(text: widget.user.publicId));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return FormaScaffold(
      body: ListView(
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
                    'Profile'.tr,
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

          FormaPanel(
            highlighted: true,
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                FormaAvatar(
                  initials: u.initials,
                  image: widget.avatar,
                  size: 88,
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        u.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: formaText(
                          26,
                          FontWeight.w800,
                          AppColors.textPrimary,
                        ),
                      ),
                      if (widget.levelAndGoal.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          widget.levelAndGoal,
                          style: formaText(
                            16,
                            FontWeight.w400,
                            AppColors.textMuted,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      PlanBadge(premium: widget.subscription.premium),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: FormaStatTile(
                  label: 'Streak',
                  value: l10n('${widget.streakDays} days', '${widget.streakDays} أيام'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FormaStatTile(
                  label: 'Workouts',
                  value: '${widget.workouts}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          FormaPanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FormaSectionLabel('Account'),
                const SizedBox(height: 14),
                _InfoRow(label: 'Email'.tr, value: u.email),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _InfoRow(
                        label: 'Plan'.tr,
                        value: widget.subscription.premium
                            ? (widget.subscription.canSubscribe
                                  ? l10n('Premium · ${widget.subscription.monthlyLabel}', '${PlanLabels.paid} · ${widget.subscription.monthlyLabel}')
                                  : 'Premium'.tr)
                            : 'Free'.tr,
                        valueColor: widget.subscription.premium
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                    ),
                    if (!widget.subscription.premium &&
                        widget.onUpgrade != null)
                      TextButton(
                        onPressed: widget.onUpgrade,
                        child: Text(
                          'Upgrade'.tr,
                          style: formaText(
                            15,
                            FontWeight.w800,
                            AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _InfoRow(label: 'Member since'.tr, value: u.memberSince),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _InfoRow(
                        label: 'Your ID (share with friends)'.tr,
                        value: u.publicId,
                        valueColor: AppColors.primary,
                      ),
                    ),
                    FormaSquareIconButton(
                      icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
                      onTap: _copyId,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: formaText(14, FontWeight.w500, AppColors.textMuted)),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: formaText(18, FontWeight.w800, valueColor),
        ),
      ],
    );
  }
}
