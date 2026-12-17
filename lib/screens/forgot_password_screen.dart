import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/validators.dart';
import '../core/widgets/forma_ui.dart';

/// Forgot password, step 1: ask for the email. [onSend] gets the validated,
/// lower-cased email; the caller sends the code and opens the next screen.
class ForgotPasswordScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final ValueChanged<String>? onSend;
  final bool isLoading;
  final String? errorMessage;
  final String initialEmail;

  const ForgotPasswordScreen({
    super.key,
    this.onBack,
    this.onSend,
    this.isLoading = false,
    this.errorMessage,
    this.initialEmail = '',
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.initialEmail);
  String? _emailErr;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() => _emailErr = Validators.email(_email.text));
    if (_emailErr != null) return;
    widget.onSend?.call(_email.text.trim().toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      ribbons: 0.85,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
              'Forgot password?'.tr,
              style: formaText(
                34,
                FontWeight.w800,
                AppColors.textPrimary,
                ls: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Enter the email of your account and we will send you a 6 digit code.'.tr,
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
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              enabled: !widget.isLoading,
              onChanged: (_) {
                if (_emailErr != null) setState(() => _emailErr = null);
              },
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 28),
            FormaPrimaryButton(
              label: 'Send code',
              loading: widget.isLoading,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
