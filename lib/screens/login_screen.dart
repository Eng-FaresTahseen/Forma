import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

/// Callbacks return an error message to show, or null on success.
class LoginScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final Future<String?> Function(String email, String password)? onLogin;
  final Future<String?> Function()? onGoogle;
  final VoidCallback? onForgotPassword;
  final VoidCallback? onGoToSignup;

  const LoginScreen({
    super.key,
    this.onBack,
    this.onLogin,
    this.onGoogle,
    this.onForgotPassword,
    this.onGoToSignup,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _emailError;
  String? _passError;
  String? _formError;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action) async {
    setState(() {
      _loading = true;
      _formError = null;
    });
    String? error;
    try {
      error = await action();
    } catch (_) {
      error = 'Could not connect. Check your internet and try again.';
    }
    if (!mounted) return; // success: the app already moved to the next screen
    setState(() {
      _loading = false;
      _formError = error;
    });
  }

  void _submit() {
    final email = _email.text.trim();
    final pw = _password.text;
    setState(() {
      _emailError = _emailRe.hasMatch(email) ? null : 'Enter a valid email';
      _passError = pw.isEmpty ? 'Enter your password' : null;
    });
    if (_emailError != null || _passError != null) return;
    _run(() async => await widget.onLogin?.call(email, pw));
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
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
                  Text('Welcome back',
                      style: formaText(36, FontWeight.w800, AppColors.textPrimary,
                          ls: -0.5)),
                  const SizedBox(height: 6),
                  Text('Log in to continue your streak.',
                      style: formaText(16, FontWeight.w400, AppColors.textMuted)),
                  const SizedBox(height: 32),
                  FormaTextField(
                    label: 'EMAIL',
                    hint: 'you@example.com',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    errorText: _emailError,
                  ),
                  const SizedBox(height: 20),
                  FormaTextField(
                    label: 'PASSWORD',
                    hint: '••••••••',
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _loading ? null : _submit(),
                    errorText: _passError,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: widget.onForgotPassword,
                      child: Text('Forgot password?',
                          style: formaText(
                              15, FontWeight.w600, AppColors.textMuted)),
                    ),
                  ),
                  if (_formError != null) ...[
                    const SizedBox(height: 12),
                    Text(_formError!,
                        style: formaText(14, FontWeight.w600, AppColors.danger)),
                  ],
                  const SizedBox(height: 20),
                  FormaPrimaryButton(
                    label: _loading ? 'Please wait...' : 'Log in',
                    onTap: _loading ? null : _submit,
                  ),
                  const SizedBox(height: 20),
                  const FormaOrDivider(),
                  const SizedBox(height: 20),
                  FormaSecondaryButton(
                    label: 'Continue with Google',
                    onTap: _loading
                        ? null
                        : () => _run(() async => await widget.onGoogle?.call()),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: GestureDetector(
              onTap: widget.onGoToSignup,
              child: RichText(
                text: TextSpan(
                  text: 'New to Forma? ',
                  style: formaText(15, FontWeight.w400, AppColors.textMuted),
                  children: [
                    TextSpan(
                        text: 'Create account',
                        style: formaText(15, FontWeight.w800, AppColors.primary)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
