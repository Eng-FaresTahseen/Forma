import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/network/api_exception.dart';
import '../data/auth_repository.dart';
import '../models/user_model.dart';
import '../state/session_controller.dart';
import 'create_account_screen.dart';
import 'forgot_password_screen.dart';
import 'login_screen.dart';
import 'reset_password_screen.dart';
import 'welcome_screen.dart';

/// Welcome -> Login | Sign up. On success the [SessionController] changes
/// status and the gate replaces this whole flow, so nothing here navigates
/// forward by itself.
class AuthFlow extends StatelessWidget {
  final SessionController session;
  const AuthFlow({super.key, required this.session});

  static void openSignUp(
    BuildContext context,
    SessionController session, {
    bool replace = false,
  }) {
    final route = MaterialPageRoute<void>(
      builder: (_) => _SignUpPage(session: session),
    );
    replace
        ? Navigator.of(context).pushReplacement(route)
        : Navigator.of(context).push(route);
  }

  static void openLogin(
    BuildContext context,
    SessionController session, {
    bool replace = false,
  }) {
    final route = MaterialPageRoute<void>(
      builder: (_) => _LoginPage(session: session),
    );
    replace
        ? Navigator.of(context).pushReplacement(route)
        : Navigator.of(context).push(route);
  }

  @override
  Widget build(BuildContext context) {
    return WelcomeScreen(
      onGetStarted: () => openSignUp(context, session),
      onLogin: () => openLogin(context, session),
    );
  }
}

class _LoginPage extends StatefulWidget {
  final SessionController session;
  const _LoginPage({required this.session});

  @override
  State<_LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<_LoginPage> {
  bool _loading = false;
  String? _error;

  Future<void> _login(LoginData d) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.session.login(d);
      // The gate swaps the screen; nothing else to do.
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    }
  }

  Future<void> _google() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.session.loginWithGoogle();
      // Signed in: the gate swaps the screen. (false = the user closed the sheet.)
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return LoginScreen(
      isLoading: _loading,
      errorMessage: _error,
      onBack: () => Navigator.of(context).pop(),
      onLogin: _login,
      onGoToSignup: () =>
          AuthFlow.openSignUp(context, widget.session, replace: true),
      onGoogle: _google,
      onForgotPassword: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _ForgotPasswordPage(session: widget.session),
        ),
      ),
    );
  }
}

class _SignUpPage extends StatefulWidget {
  final SessionController session;
  const _SignUpPage({required this.session});

  @override
  State<_SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<_SignUpPage> {
  bool _loading = false;
  String? _error;

  Future<void> _register(SignUpData d) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.session.register(d);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          // 409 = that email already has an account
          _error = e.statusCode == 409
              ? 'This email already has an account. Try logging in.'.tr
              : (e.fieldErrors.values.isNotEmpty
                    ? e.fieldErrors.values.first
                    : e.message);
        });
      }
    }
  }

  Future<void> _google() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.session.loginWithGoogle();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return CreateAccountScreen(
      isLoading: _loading,
      errorMessage: _error,
      onBack: () => Navigator.of(context).pop(),
      onCreateAccount: _register,
      onGoToLogin: () =>
          AuthFlow.openLogin(context, widget.session, replace: true),
      onGoogle: _google,
    );
  }
}

/// Forgot password, step 1: ask for the email, then open step 2.
/// The same forgot-password flow for someone who is signed in (this is how a
/// Google-only account sets its first password).
Route<void> signedInPasswordResetRoute(SessionController session) =>
    MaterialPageRoute<void>(
      builder: (_) => _ForgotPasswordPage(session: session, signedIn: true),
    );

class _ForgotPasswordPage extends StatefulWidget {
  final SessionController session;
  final bool signedIn;
  const _ForgotPasswordPage({required this.session, this.signedIn = false});

  @override
  State<_ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<_ForgotPasswordPage> {
  bool _loading = false;
  String? _error;

  Future<void> _send(String email) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final timing = await widget.session.requestPasswordReset(email);
      if (!mounted) return;
      setState(() => _loading = false);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _ResetPasswordPage(
            session: widget.session,
            email: email,
            timing: timing,
            signedIn: widget.signedIn,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.fieldErrors.values.isNotEmpty
              ? e.fieldErrors.values.first
              : e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ForgotPasswordScreen(
      isLoading: _loading,
      errorMessage: _error,
      initialEmail: widget.signedIn ? widget.session.user?.email ?? '' : '',
      onBack: () => Navigator.of(context).pop(),
      onSend: _send,
    );
  }
}

/// Forgot password, step 2: the code and the new password. On success it goes
/// back to the login screen (the user then logs in with the new password).
class _ResetPasswordPage extends StatefulWidget {
  final SessionController session;
  final String email;
  final PasswordResetTiming timing;
  final bool signedIn;
  const _ResetPasswordPage({
    required this.session,
    required this.email,
    required this.timing,
    this.signedIn = false,
  });

  @override
  State<_ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<_ResetPasswordPage> {
  final _screenKey = GlobalKey<ResetPasswordScreenState>();
  bool _loading = false;
  bool _resending = false;
  late PasswordResetTiming _timing = widget.timing;
  String? _error;
  String? _notice;

  Future<void> _submit(String code, String newPassword) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _notice = null;
    });
    try {
      await widget.session.resetPassword(
        email: widget.email,
        code: code,
        newPassword: newPassword,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final nav = Navigator.of(context);
      if (widget.signedIn) {
        // The server revoked this session too. The gate in main.dart closes
        // these pages and shows the login screen.
        await widget.session.signOutKeepingData();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Password set. Log in with your new password.'),
          ),
        );
        return;
      }
      // Close this page and the "forgot password" page: back on the login screen.
      nav.pop();
      nav.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Password changed. Log in with your new password.'.tr),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.fieldErrors.values.isNotEmpty
              ? e.fieldErrors.values.first
              : e.message;
        });
      }
    }
  }

  Future<void> _resend() async {
    if (_resending) return;
    setState(() {
      _resending = true;
      _error = null;
      _notice = null;
    });
    try {
      final timing = await widget.session.requestPasswordReset(widget.email);
      if (!mounted) return;
      setState(() {
        _timing = timing;
        _resending = false;
        _notice = 'We sent a new code. Use the newest email.'.tr;
      });
      _screenKey.currentState?.restartCooldown(timing.resendAfterSeconds);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _resending = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResetPasswordScreen(
      key: _screenKey,
      email: widget.email,
      expiresInSeconds: _timing.expiresInSeconds,
      resendSeconds: _timing.resendAfterSeconds,
      isLoading: _loading,
      isResending: _resending,
      errorMessage: _error,
      noticeMessage: _notice,
      onBack: () => Navigator.of(context).pop(),
      onSubmit: _submit,
      onResend: _resend,
    );
  }
}
