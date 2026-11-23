import 'package:flutter/material.dart';
import '../core/network/api_exception.dart';
import '../models/user_model.dart';
import '../state/session_controller.dart';
import 'coming_soon_screen.dart';
import 'create_account_screen.dart';
import 'login_screen.dart';
import 'welcome_screen.dart';

/// Welcome -> Login | Sign up. On success the [SessionController] changes
/// status and the gate replaces this whole flow, so nothing here navigates
/// forward by itself.
class AuthFlow extends StatelessWidget {
  final SessionController session;
  const AuthFlow({super.key, required this.session});

  static void _comingSoon(BuildContext context, String title, IconData icon) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (ctx) => ComingSoonScreen(
          title: title, icon: icon, onBack: () => Navigator.of(ctx).pop()),
    ));
  }

  static void openSignUp(BuildContext context, SessionController session,
      {bool replace = false}) {
    final route = MaterialPageRoute<void>(
        builder: (_) => _SignUpPage(session: session));
    replace
        ? Navigator.of(context).pushReplacement(route)
        : Navigator.of(context).push(route);
  }

  static void openLogin(BuildContext context, SessionController session,
      {bool replace = false}) {
    final route =
        MaterialPageRoute<void>(builder: (_) => _LoginPage(session: session));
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

  @override
  Widget build(BuildContext context) {
    return LoginScreen(
      isLoading: _loading,
      errorMessage: _error,
      onBack: () => Navigator.of(context).pop(),
      onLogin: _login,
      onGoToSignup: () =>
          AuthFlow.openSignUp(context, widget.session, replace: true),
      onGoogle: () => AuthFlow._comingSoon(
          context, 'Continue with Google', Icons.account_circle_outlined),
      onForgotPassword: () => AuthFlow._comingSoon(
          context, 'Reset password', Icons.lock_reset_rounded),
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
              ? 'This email already has an account. Try logging in.'
              : (e.fieldErrors.values.isNotEmpty
                  ? e.fieldErrors.values.first
                  : e.message);
        });
      }
    }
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
      onGoogle: () => AuthFlow._comingSoon(
          context, 'Continue with Google', Icons.account_circle_outlined),
    );
  }
}
