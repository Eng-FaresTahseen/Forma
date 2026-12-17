import '../core/l10n/app_locale.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/validators.dart';
import '../core/widgets/forma_ui.dart';
import '../state/session_controller.dart';

/// Shown by the session gate while the signed-in account is unverified.
class VerifyEmailScreen extends StatefulWidget {
  final SessionController session;
  const VerifyEmailScreen({super.key, required this.session});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _code = TextEditingController();
  String? _codeErr, _error, _notice;
  bool _verifying = false;
  bool _resending = false;

  // No cooldown until the server reports one: after a login (or a failed
  // signup email) the user must be able to ask for a code at once.
  Timer? _timer;
  int _cooldown = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    _cooldown = seconds;
    if (seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() {
        if (_cooldown > 0) _cooldown--;
        if (_cooldown == 0) t.cancel();
      });
    });
  }

  Future<void> _verify() async {
    if (_verifying) return;
    FocusScope.of(context).unfocus();
    final codeErr = Validators.resetCode(_code.text);
    setState(() {
      _codeErr = codeErr;
      _error = null;
      _notice = null;
    });
    if (codeErr != null) return;
    setState(() => _verifying = true);
    // This screen is replaced on success, so keep the messenger now.
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.session.verifyEmail(_code.text);
      if (widget.session.status == SessionStatus.onboarding ||
          widget.session.status == SessionStatus.authenticated) {
        messenger.showSnackBar(
          SnackBar(content: Text('Email verified.'.tr)),
        );
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
    if (mounted) setState(() => _verifying = false);
  }

  Future<void> _resend() async {
    if (_resending) return;
    setState(() {
      _resending = true;
      _error = null;
      _notice = null;
    });
    try {
      final seconds = await widget.session.resendVerification();
      if (!mounted) return;
      setState(() {
        _notice = 'A new code is on its way. Use the newest email.'.tr;
        _startCooldown(seconds);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.code == 'EMAIL_RESEND_COOLDOWN' && e.retryAfterSeconds != null) {
          // The countdown below says how long; a fixed number would go stale.
          _notice = 'A code was sent a moment ago. Check your email.'.tr;
        } else {
          _error = e.message;
        }
        _startCooldown(e.retryAfterSeconds ?? 0);
      });
    }
    if (mounted) setState(() => _resending = false);
  }

  /// Logging out deletes unsent offline changes, so ask first if there are any.
  Future<void> _logout() async {
    final unsynced = await widget.session.unsyncedChanges();
    if (!mounted) return;
    if (unsynced > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('Log out?'.tr),
          content: Text(
            l10n('$unsynced unsaved change(s) on this phone will be deleted.', 'سيتم حذف $unsynced من التغييرات غير المحفوظة على هذا الهاتف.'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text('Cancel'.tr),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text('Log out'.tr),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await widget.session.logout();
  }

  /// Long waits (the hourly cap) are unreadable in seconds.
  String get _wait =>
      _cooldown < 120 ? l10n('${_cooldown}s', '${_cooldown} ث') : l10n('${(_cooldown / 60).ceil()} min', '${(_cooldown / 60).ceil()} د');

  @override
  Widget build(BuildContext context) {
    final canResend = _cooldown == 0 && !_resending && !_verifying;
    return FormaScaffold(
      ribbons: 0.7,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Align(
              alignment: Alignment.centerRight,
              child: FormaLogo(size: 48),
            ),
            const SizedBox(height: 40),
            Text(
              'Verify your email'.tr,
              style: formaText(
                34,
                FontWeight.w800,
                AppColors.textPrimary,
                ls: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n('Enter the 6 digit code sent to '
              '${widget.session.user?.email ?? 'your email'}. '
              'No code, or an old one? Send a new one.', 'أدخل الرمز المكوّن من 6 أرقام المُرسل إلى ${widget.session.user?.email ?? 'بريدك الإلكتروني'}. لم يصلك رمز أو انتهت صلاحيته؟ أرسل رمزًا جديدًا.'),
              style: formaText(16, FontWeight.w400, AppColors.textMuted),
            ),
            if (_notice != null) ...[
              const SizedBox(height: 10),
              Text(
                _notice!,
                style: formaText(14, FontWeight.w600, AppColors.primary),
              ),
            ],
            const SizedBox(height: 28),
            if (_error != null) ...[
              FormaErrorBanner(_error!),
              const SizedBox(height: 20),
            ],
            FormaTextField(
              label: 'CODE',
              hint: '123456',
              controller: _code,
              errorText: _codeErr,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              enabled: !_verifying,
              onChanged: (_) {
                if (_codeErr != null) setState(() => _codeErr = null);
              },
              onSubmitted: (_) => _verify(),
            ),
            const SizedBox(height: 28),
            FormaPrimaryButton(
              label: 'Verify',
              loading: _verifying,
              onTap: _verify,
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: canResend ? _resend : null,
                child: Text(
                  _resending
                      ? 'Sending...'.tr
                      : _cooldown > 0
                      ? l10n('Send a new code in $_wait', 'أرسل رمزًا جديدًا خلال $_wait')
                      : 'Send a new code'.tr,
                ),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: _verifying ? null : _logout,
                child: Text('Log out'.tr),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
