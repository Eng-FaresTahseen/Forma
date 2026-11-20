import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final VoidCallback? onLogin;
  final VoidCallback? onGoToSignup;

  const LoginScreen({super.key, this.onBack, this.onLogin, this.onGoToSignup});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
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
            Text('Welcome back', style: formaText(36, FontWeight.w800, AppColors.textPrimary, ls: -0.5)),
            const SizedBox(height: 6),
            Text('Log in to continue your streak.', style: formaText(16, FontWeight.w400, AppColors.textMuted)),
            const SizedBox(height: 32),
            FormaTextField(label: 'EMAIL', hint: 'you@example.com', controller: _email, keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 20),
            FormaTextField(label: 'PASSWORD', hint: '••••••••', controller: _password, obscureText: true),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Text('Forgot password?', style: formaText(15, FontWeight.w600, AppColors.textPrimary)),
            ),
            const SizedBox(height: 20),
            FormaPrimaryButton(label: 'Log in', onTap: widget.onLogin),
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
                onTap: widget.onGoToSignup,
                child: RichText(
                  text: TextSpan(
                    text: 'New to Forma? ',
                    style: formaText(15, FontWeight.w400, AppColors.textMuted),
                    children: [
                      TextSpan(text: 'Create account', style: formaText(15, FontWeight.w800, AppColors.primary)),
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