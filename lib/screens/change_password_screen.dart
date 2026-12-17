import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/validators.dart';
import '../core/widgets/forma_states.dart';
import '../core/widgets/forma_ui.dart';
import '../state/session_controller.dart';
import 'auth_flow.dart';

class ChangePasswordScreen extends StatefulWidget {
  final SessionController session;
  const ChangePasswordScreen({super.key, required this.session});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  String? _currentErr, _nextErr, _confirmErr, _error;
  bool _loading = false;

  /// The account signed up with Google and never set a password.
  bool _notSet = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _notSet = false;
      _currentErr = Validators.password(_current.text);
      _nextErr =
          Validators.newPassword(_next.text) ??
          (_next.text == _current.text ? 'Choose a different password' : null);
      _confirmErr = Validators.confirmPassword(_confirm.text, _next.text);
    });
    if (_currentErr != null || _nextErr != null || _confirmErr != null) return;
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      final stayed = await widget.session.changePassword(
        _current.text,
        _next.text,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            stayed
                ? 'Password changed.'
                : 'Password changed. Log in with your new password.',
          ),
        ),
      );
      if (stayed && mounted) nav.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _notSet = e.code == 'PASSWORD_NOT_SET';
        _error = e.fieldErrors.values.isNotEmpty
            ? e.fieldErrors.values.first
            : e.message;
      });
    }
  }

  Widget _field(
    String label,
    TextEditingController c,
    String? error, {
    bool last = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: FormaTextField(
      label: label,
      hint: '',
      controller: c,
      errorText: error,
      obscureText: true, // the field has its own show / hide button
      enabled: !_loading,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      onSubmitted: last ? (_) => _submit() : null,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: Column(
        children: [
          FormaSubHeader(
            title: 'Change password',
            onBack: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_error != null) ...[
                  FormaErrorBanner(_error!),
                  const SizedBox(height: 16),
                ],
                if (_notSet) ...[
                  Text(
                    ('You signed up with Google, so there is no password to '
                            'change. Set one with a code sent to your email.')
                        .tr,
                    style: formaText(14, FontWeight.w400, AppColors.textMuted),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context)
                            .push(signedInPasswordResetRoute(widget.session)),
                    child: Text('Forgot password'.tr),
                  ),
                  const SizedBox(height: 16),
                ],
                _field('CURRENT PASSWORD', _current, _currentErr),
                _field('NEW PASSWORD', _next, _nextErr),
                _field(
                  'CONFIRM NEW PASSWORD',
                  _confirm,
                  _confirmErr,
                  last: true,
                ),
                const SizedBox(height: 8),
                FormaPrimaryButton(
                  label: 'Change password',
                  loading: _loading,
                  onTap: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
