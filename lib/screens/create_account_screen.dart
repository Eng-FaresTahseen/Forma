import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/validators.dart';
import '../core/widgets/forma_ui.dart';
import '../models/user_model.dart';

/// Sign-up. Collects exactly what the backend `User` needs: name, email,
/// password. [onCreateAccount] receives validated values; the backend step
/// will plug in there. Drive [isLoading] / [errorMessage] from the result.
class CreateAccountScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final ValueChanged<SignUpData>? onCreateAccount;
  final VoidCallback? onGoogle;
  final VoidCallback? onGoToLogin;
  final bool isLoading;
  final String? errorMessage;

  const CreateAccountScreen({
    super.key,
    this.onBack,
    this.onCreateAccount,
    this.onGoogle,
    this.onGoToLogin,
    this.isLoading = false,
    this.errorMessage,
  });

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  String? _nameErr, _emailErr, _passErr;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() {
      _nameErr = Validators.name(_name.text);
      _emailErr = Validators.email(_email.text);
      _passErr = Validators.newPassword(_password.text);
    });
    if (_nameErr != null || _emailErr != null || _passErr != null) return;

    widget.onCreateAccount?.call(
      SignUpData(
        name: _name.text.trim(),
        email: _email.text.trim().toLowerCase(),
        password: _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      ribbons: 0.7,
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
                'Create your account'.tr,
                style: formaText(
                  36,
                  FontWeight.w800,
                  AppColors.textPrimary,
                  ls: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Takes less than a minute.'.tr,
                style: formaText(16, FontWeight.w400, AppColors.textMuted),
              ),
              const SizedBox(height: 32),
              if (widget.errorMessage != null) ...[
                FormaErrorBanner(widget.errorMessage!),
                const SizedBox(height: 20),
              ],
              FormaTextField(
                label: 'FULL NAME',
                hint: 'Alex Morgan',
                controller: _name,
                errorText: _nameErr,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                enabled: !widget.isLoading,
                onChanged: (_) {
                  if (_nameErr != null) setState(() => _nameErr = null);
                },
              ),
              const SizedBox(height: 20),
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
                hint: 'At least 8 characters',
                controller: _password,
                errorText: _passErr,
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                enabled: !widget.isLoading,
                onChanged: (_) {
                  if (_passErr != null) setState(() => _passErr = null);
                },
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              Text(
                'By continuing you agree to the Terms and Privacy Policy.'.tr,
                style: formaText(
                  13,
                  FontWeight.w400,
                  AppColors.textMuted,
                  h: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              FormaPrimaryButton(
                label: 'Create account',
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
                      'or',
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
                  onTap: widget.onGoToLogin,
                  child: RichText(
                    text: TextSpan(
                      text: 'Already a member? '.tr,
                      style: formaText(
                        15,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                      children: [
                        TextSpan(
                          text: 'Log in'.tr,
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
