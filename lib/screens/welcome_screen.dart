import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

class WelcomeScreen extends StatelessWidget {
  final VoidCallback? onGetStarted;
  final VoidCallback? onLogin;

  const WelcomeScreen({super.key, this.onGetStarted, this.onLogin});

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Spacer(flex: 2),
            const FormaLogo(size: 96),
            const SizedBox(height: 24),
            Text('AI FITNESS COACH', style: formaText(13, FontWeight.w800, AppColors.primary, ls: 1.5)),
            const SizedBox(height: 16),
            Text('Train smarter.\nEat better.\nTogether.',
                textAlign: TextAlign.center,
                style: formaText(40, FontWeight.w800, AppColors.textPrimary, h: 1.1, ls: -1)),
            const SizedBox(height: 16),
            Text('Personal workout plans, nutrition targets and an\nAI coach that adapts to you. Compete with your crew.',
                textAlign: TextAlign.center,
                style: formaText(16, FontWeight.w400, AppColors.textMuted, h: 1.4)),
            const Spacer(flex: 2),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _buildChip('AI Coach'),
                _buildChip('Nutrition'),
                _buildChip('Groups'),
              ],
            ),
            const SizedBox(height: 40),
            FormaPrimaryButton(label: 'Get started', onTap: onGetStarted),
            const SizedBox(height: 14),
            FormaSecondaryButton(label: 'I already have an account', onTap: onLogin),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(label, style: formaText(14, FontWeight.w600, AppColors.textPrimary)),
    );
  }
}