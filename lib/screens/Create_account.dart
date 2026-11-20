import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

class CreateAccountScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final VoidCallback? onCreateAccount;
  final VoidCallback? onGoToLogin;

  const CreateAccountScreen({super.key, this.onBack, this.onCreateAccount, this.onGoToLogin});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                FormaSquareIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: widget.onBack ?? () => Navigator.maybePop(context)),
                const FormaLogo(size: 48),
              ],
            ),
            const SizedBox(height: 40),
            Text('Create your account', style: formaText(36, FontWeight.w800, AppColors.textPrimary, ls: -0.5)),
            const SizedBox(height: 6),
            Text('Takes less than a minute.', style: formaText(16, FontWeight.w400, AppColors.textMuted)),
            const SizedBox(height: 32),
            FormaTextField(label: 'FULL NAME', hint: 'Alex Morgan', controller: _name),
            const SizedBox(height: 20),
            FormaTextField(label: 'EMAIL', hint: 'you@example.com', controller: _email, keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 20),
            FormaTextField(label: 'PASSWORD', hint: 'At least 8 characters', controller: _password, obscureText: true),
            const SizedBox(height: 16),
            Text('By continuing you agree to the Terms and Privacy Policy.',
                style: formaText(13, FontWeight.w400, AppColors.textMuted, h: 1.4)),
            const SizedBox(height: 20),
            FormaPrimaryButton(label: 'Create account', onTap: widget.onCreateAccount),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(child: Divider(color: AppColors.border)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('or', style: formaText(14, FontWeight.w400, AppColors.textMuted)),
                ),
                const Expanded(child: Divider(color: AppColors.border)),
              ],
            ),
            const SizedBox(height: 20),
            FormaSecondaryButton(label: 'Continue with Google', onTap: () {}),
            const SizedBox(height: 40),
            Center(
              child: GestureDetector(
                onTap: widget.onGoToLogin,
                child: RichText(
                  text: TextSpan(
                    text: 'Already a member? ',
                    style: formaText(15, FontWeight.w400, AppColors.textMuted),
                    children: [
                      TextSpan(text: 'Log in', style: formaText(15, FontWeight.w800, AppColors.primary)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}