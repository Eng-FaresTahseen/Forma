import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

/// A real page (not a SnackBar) for features that are not built yet.
class ComingSoonScreen extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback? onBack;
  const ComingSoonScreen({
    super.key,
    required this.title,
    this.icon = Icons.construction_rounded,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FormaSquareIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: onBack ?? () => Navigator.maybePop(context),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      title,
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
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryGlow,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: AppColors.primary, size: 40),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Coming soon'.tr,
                      style: formaText(
                        28,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n('$title is being built.', 'جارٍ العمل على ${title.tr}.'),
                      textAlign: TextAlign.center,
                      style: formaText(
                        16,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
