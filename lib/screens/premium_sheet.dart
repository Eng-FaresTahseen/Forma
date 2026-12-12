import 'package:flutter/material.dart';

import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../state/subscription_controller.dart';

/// The "Go Premium" popup. Shown when a Free user taps the photo icon in Add
/// food or in the AI Coach (and from the Upgrade buttons).
///
/// Returns true when the user is Premium afterwards (they subscribed, or
/// already were), so the caller can carry on with what they were doing.
Future<bool> showPremiumSheet(
  BuildContext context,
  SubscriptionController subscription,
) async {
  if (subscription.isPremium) return true;
  final subscribed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PremiumSheet(subscription: subscription),
  );
  return subscribed ?? false;
}

class _PremiumSheet extends StatefulWidget {
  final SubscriptionController subscription;
  const _PremiumSheet({required this.subscription});

  @override
  State<_PremiumSheet> createState() => _PremiumSheetState();
}

class _PremiumSheetState extends State<_PremiumSheet> {
  String? _error;
  bool _working = false;

  Future<void> _subscribe() async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await widget.subscription.subscribe();
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _working = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _working = false;
          _error = 'Could not start Premium. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.subscription.info;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.track,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                    color: AppColors.primaryGlow, shape: BoxShape.circle),
                child: const Icon(Icons.workspace_premium_rounded,
                    color: AppColors.primary, size: 30),
              ),
              const SizedBox(height: 14),
              Text('Forma Premium',
                  style: formaText(26, FontWeight.w800, AppColors.textPrimary)),
              const SizedBox(height: 6),
              Text('Snap your meal. Let the AI count the calories.',
                  style: formaText(15, FontWeight.w400, AppColors.textMuted)),
              const SizedBox(height: 18),
              const _Benefit(
                  icon: Icons.photo_camera_rounded,
                  text: 'Add food from a photo: calories and macros estimated'),
              const _Benefit(
                  icon: Icons.chat_bubble_rounded,
                  text: 'Send meal photos to your AI Coach'),
              const _Benefit(
                  icon: Icons.bolt_rounded,
                  text: 'A bigger daily AI allowance'),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(info.priceLabel,
                      style:
                          formaText(34, FontWeight.w800, AppColors.primary)),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('per month',
                        style: formaText(
                            15, FontWeight.w500, AppColors.textMuted)),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                FormaErrorBanner(_error!),
              ],
              const SizedBox(height: 16),
              FormaPrimaryButton(
                  label: 'Subscribe · ${info.monthlyLabel}',
                  loading: _working,
                  onTap: _working || !info.canSubscribe ? null : _subscribe),
              const SizedBox(height: 10),
              FormaSecondaryButton(
                  label: 'Not now',
                  onTap: _working ? null : () => Navigator.of(context).pop(false)),
              const SizedBox(height: 10),
              Center(
                child: Text('Cancel any time.',
                    style: formaText(12, FontWeight.w400, AppColors.textMuted)),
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
  const _Benefit({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text,
                  style: formaText(15, FontWeight.w600, AppColors.textPrimary,
                      h: 1.3)),
            ),
          ],
        ),
      );
}
