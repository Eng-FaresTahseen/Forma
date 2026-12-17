import '../core/l10n/app_locale.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/validators.dart';
import '../core/widgets/forma_ui.dart';

/// Forgot password, step 2: the 6 digit code from the email plus the new
/// password. [onSubmit] gets the digits of the code and the new password.
/// [onResend] asks for another code; it is blocked for [resendSeconds] after
/// a code was sent (the server also refuses to send more than one a minute).
class ResetPasswordScreen extends StatefulWidget {
  final String email;
  final VoidCallback? onBack;
  final void Function(String code, String newPassword)? onSubmit;
  final VoidCallback? onResend;
  final bool isLoading;
  final bool isResending;
  final String? errorMessage;

  /// Green-ish hint under the title, e.g. "A new code was sent."
  final String? noticeMessage;

  /// Counts down from this value when the screen opens or a code is re-sent.
  final int resendSeconds;

  /// How long a new code works, as reported by the server.
  final int expiresInSeconds;

  const ResetPasswordScreen({
    super.key,
    required this.email,
    this.onBack,
    this.onSubmit,
    this.onResend,
    this.isLoading = false,
    this.isResending = false,
    this.errorMessage,
    this.noticeMessage,
    this.resendSeconds = 60,
    this.expiresInSeconds = 900,
  });

  @override
  State<ResetPasswordScreen> createState() => ResetPasswordScreenState();
}

class ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _codeErr, _passErr, _confirmErr;

  Timer? _timer;
  late int _cooldown;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// Called by the parent after a new code was sent.
  void restartCooldown([int? seconds]) =>
      setState(() => _startCooldown(seconds));

  String get _lifetime {
    final s = widget.expiresInSeconds;
    if (s % 60 != 0) return l10n('$s seconds', '$s ثانية');
    return s == 60 ? '1 minute'.tr : l10n('${s ~/ 60} minutes', '${s ~/ 60} دقيقة');
  }

  void _startCooldown([int? seconds]) {
    _timer?.cancel();
    _cooldown = seconds ?? widget.resendSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() {
        if (_cooldown > 0) _cooldown--;
        if (_cooldown == 0) t.cancel();
      });
    });
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() {
      _codeErr = Validators.resetCode(_code.text);
      _passErr = Validators.newPassword(_password.text);
      _confirmErr = Validators.confirmPassword(_confirm.text, _password.text);
    });
    if (_codeErr != null || _passErr != null || _confirmErr != null) return;
    widget.onSubmit?.call(
      _code.text.replaceAll(RegExp(r'\D'), ''),
      _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final canResend =
        _cooldown == 0 && !widget.isResending && !widget.isLoading;
    return FormaScaffold(
      ribbons: 0.7,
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
              'Check your email'.tr,
              style: formaText(
                34,
                FontWeight.w800,
                AppColors.textPrimary,
                ls: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n('If ${widget.email} has a Forma account, we sent it a 6 digit '
              'code. It works for $_lifetime.', 'إذا كان لـ ${widget.email} حساب في Forma فقد أرسلنا إليه رمزًا من 6 أرقام. صالح لمدة $_lifetime.'),
              style: formaText(16, FontWeight.w400, AppColors.textMuted),
            ),
            if (widget.noticeMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                widget.noticeMessage!,
                style: formaText(14, FontWeight.w600, AppColors.primary),
              ),
            ],
            const SizedBox(height: 28),
            if (widget.errorMessage != null) ...[
              FormaErrorBanner(widget.errorMessage!),
              const SizedBox(height: 20),
            ],
            FormaTextField(
              label: 'CODE',
              hint: '123456',
              controller: _code,
              errorText: _codeErr,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              enabled: !widget.isLoading,
              onChanged: (_) {
                if (_codeErr != null) setState(() => _codeErr = null);
              },
            ),
            const SizedBox(height: 20),
            FormaTextField(
              label: 'NEW PASSWORD',
              hint: 'At least 8 characters',
              controller: _password,
              errorText: _passErr,
              obscureText: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !widget.isLoading,
              onChanged: (_) {
                if (_passErr != null) setState(() => _passErr = null);
              },
            ),
            const SizedBox(height: 20),
            FormaTextField(
              label: 'REPEAT NEW PASSWORD',
              hint: '••••••••',
              controller: _confirm,
              errorText: _confirmErr,
              obscureText: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !widget.isLoading,
              onChanged: (_) {
                if (_confirmErr != null) setState(() => _confirmErr = null);
              },
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 28),
            FormaPrimaryButton(
              label: 'Reset password',
              loading: widget.isLoading,
              onTap: _submit,
            ),
            const SizedBox(height: 20),
            Center(
              child: GestureDetector(
                onTap: canResend ? widget.onResend : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    widget.isResending
                        ? 'Sending...'.tr
                        : _cooldown > 0
                        ? l10n('Send a new code in ${_cooldown}s', 'أرسل رمزًا جديدًا خلال ${_cooldown} ث')
                        : 'Send a new code'.tr,
                    style: formaText(
                      15,
                      FontWeight.w700,
                      canResend ? AppColors.primary : AppColors.textMuted,
                    ),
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
