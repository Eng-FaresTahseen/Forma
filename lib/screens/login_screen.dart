import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/validators.dart';
import '../core/widgets/forma_ui.dart';
import '../models/user_model.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final ValueChanged<LoginData>? onLogin;
  final VoidCallback? onGoogle;
  final VoidCallback? onForgotPassword;
  final VoidCallback? onGoToSignup;
  final bool isLoading;
  final String? errorMessage;

  const LoginScreen({
    super.key,
    this.onBack,
    this.onLogin,
    this.onGoogle,
    this.onForgotPassword,
    this.onGoToSignup,
    this.isLoading = false,
    this.errorMessage,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _emailErr, _passErr;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() {
      _emailErr = Validators.email(_email.text);
      _passErr = Validators.password(_password.text);
    });
    if (_emailErr != null || _passErr != null) return;
    widget.onLogin?.call(
      LoginData(
        email: _email.text.trim().toLowerCase(),
        password: _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      ribbons: 0.85,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  FormaSquareIconButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: widget.onBack ?? () => Navigator.maybePop(context),
                  ),
                  const FormaLogo(size: 48),
                ],
              ),
              const SizedBox(height: 40),
              Text(
                'Welcome back'.tr,
                style: formaText(
                  36,
                  FontWeight.w800,
                  AppColors.textPrimary,
                  ls: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Log in to continue your streak.'.tr,
                style: formaText(16, FontWeight.w400, AppColors.textMuted),
              ),
              const SizedBox(height: 32),
              if (widget.errorMessage != null) ...[
                FormaErrorBanner(widget.errorMessage!),
                const SizedBox(height: 20),
              ],
              FormaTextField(
                label: 'EMAIL',
                hint: 'you@example.com',
                controller: _email,
                errorText: _emailErr,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                enabled: !widget.isLoading,
                onChanged: (_) {
                  if (_emailErr != null) setState(() => _emailErr = null);
                },
              ),
              const SizedBox(height: 20),
              FormaTextField(
                label: 'PASSWORD',
                hint: '••••••••',
                controller: _password,
                errorText: _passErr,
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                enabled: !widget.isLoading,
                onChanged: (_) {
                  if (_passErr != null) setState(() => _passErr = null);
                },
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: GestureDetector(
                  onTap: widget.onForgotPassword,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      'Forgot password?'.tr,
                      style: formaText(
                        15,
                        FontWeight.w600,
                        AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FormaPrimaryButton(
                label: 'Log in',
                loading: widget.isLoading,
                onTap: _submit,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(child: Divider(color: AppColors.border)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'or'.tr,
                      style: formaText(
                        14,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider(color: AppColors.border)),
                ],
              ),
              const SizedBox(height: 20),
              FormaSecondaryButton(
                label: 'Continue with Google',
                onTap: widget.onGoogle,
              ),
              const SizedBox(height: 40),
              Center(
                child: GestureDetector(
                  onTap: widget.onGoToSignup,
                  child: RichText(
                    text: TextSpan(
                      text: 'New to Forma? '.tr,
                      style: formaText(
                        15,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                      children: [
                        TextSpan(
                          text: 'Create account'.tr,
                          style: formaText(
                            15,
                            FontWeight.w800,
                            AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
