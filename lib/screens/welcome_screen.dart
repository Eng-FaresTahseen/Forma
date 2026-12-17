import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

/// First screen for signed-out users. Scrolls on small phones / large fonts
/// instead of overflowing, and centres its content on tall ones.
class WelcomeScreen extends StatelessWidget {
  final VoidCallback? onGetStarted;
  final VoidCallback? onLogin;

  const WelcomeScreen({super.key, this.onGetStarted, this.onLogin});

  static const _features = ['Shafeq', 'Nutrition', 'Groups', 'Works offline'];

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      ribbons: 1,
      body: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight - 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () => showLanguageSheet(context),
                    icon: const Icon(Icons.language_rounded),
                    label: Text(AppLocale.isArabic ? 'العربية' : 'English'.tr),
                  ),
                ),
                const FormaLogo(size: 96),
                const SizedBox(height: 24),
                Text(
                  'AI FITNESS COACH'.tr,
                  style: formaText(
                    13,
                    FontWeight.w800,
                    AppColors.primary,
                    ls: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Train smarter.\nEat better.\nTogether.'.tr,
                  textAlign: TextAlign.center,
                  style: formaText(
                    40,
                    FontWeight.w800,
                    AppColors.textPrimary,
                    h: 1.1,
                    ls: -1,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Personal workout plans, nutrition targets and an AI coach that adapts to you. Compete with your crew.'.tr
                      .tr,
                  textAlign: TextAlign.center,
                  style: formaText(
                    16,
                    FontWeight.w400,
                    AppColors.textMuted,
                    h: 1.4,
                  ),
                ),
                const SizedBox(height: 32),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [for (final f in _features) _FeatureChip(f)],
                ),
                const SizedBox(height: 40),
                FormaPrimaryButton(label: 'Get started', onTap: onGetStarted),
                const SizedBox(height: 14),
                FormaSecondaryButton(
                  label: 'I already have an account',
                  onTap: onLogin,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final String label;
  const _FeatureChip(this.label);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.border),
    ),
    child: Text(
      label.tr,
      style: formaText(14, FontWeight.w600, AppColors.textPrimary),
    ),
  );
}
