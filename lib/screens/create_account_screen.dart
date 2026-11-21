import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

/// Callbacks return an error message to show, or null on success.
class CreateAccountScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final Future<String?> Function(String name, String email, String password)?
      onCreateAccount;
  final Future<String?> Function()? onGoogle;
  final VoidCallback? onGoToLogin;

  const CreateAccountScreen({
    super.key,
    this.onBack,
    this.onCreateAccount,
    this.onGoogle,
    this.onGoToLogin,
  });

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _nameError;
  String? _emailError;
  String? _passError;
  String? _formError;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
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
    if (!mounted) return;
    setState(() {
      _loading = false;
      _formError = error;
    });
  }

  void _submit() {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final pw = _password.text;
    setState(() {
      _nameError = name.length < 2 ? 'Enter your full name' : null;
      _emailError = _emailRe.hasMatch(email) ? null : 'Enter a valid email';
      _passError = pw.length < 8 ? 'At least 8 characters' : null;
    });
    if (_nameError != null || _emailError != null || _passError != null) return;
    _run(() async => await widget.onCreateAccount?.call(name, email, pw));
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
                  const SizedBox(height: 32),
                  Text('Create your account',
                      style: formaText(36, FontWeight.w800, AppColors.textPrimary,
                          ls: -0.5)),
                  const SizedBox(height: 6),
                  Text('Takes less than a minute.',
                      style: formaText(16, FontWeight.w400, AppColors.textMuted)),
                  const SizedBox(height: 28),
                  FormaTextField(
                    label: 'FULL NAME',
                    hint: 'Alex Morgan',
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    errorText: _nameError,
                  ),
                  const SizedBox(height: 20),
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
                    hint: 'At least 8 characters',
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _loading ? null : _submit(),
                    errorText: _passError,
                  ),
                  const SizedBox(height: 16),
                  Text('By continuing you agree to the Terms and Privacy Policy.',
                      style: formaText(13, FontWeight.w400, AppColors.textMuted,
                          h: 1.4)),
                  if (_formError != null) ...[
                    const SizedBox(height: 12),
                    Text(_formError!,
                        style: formaText(14, FontWeight.w600, AppColors.danger)),
                  ],
                  const SizedBox(height: 20),
                  FormaPrimaryButton(
                    label: _loading ? 'Please wait...' : 'Create account',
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
              onTap: widget.onGoToLogin,
              child: RichText(
                text: TextSpan(
                  text: 'Already a member? ',
                  style: formaText(15, FontWeight.w400, AppColors.textMuted),
                  children: [
                    TextSpan(
                        text: 'Log in',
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
