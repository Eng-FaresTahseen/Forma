import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/l10n/app_locale.dart';

import 'core/network/api_config.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/background_motion.dart';
import 'screens/auth_flow.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_flow.dart';
import 'screens/splash_screen.dart';
import 'screens/verify_email_screen.dart';
import 'state/app_services.dart';
import 'state/session_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Tokens must never travel over plain http in a real build.
  if (kReleaseMode && !ApiConfig.baseUrl.startsWith('https://')) {
    throw StateError(
      'Release builds must use https. Set API_BASE_URL=https://your-domain '
      'in .env and build with --dart-define-from-file=.env',
    );
  }
  runApp(const FormaApp());
}

class FormaApp extends StatefulWidget {
  const FormaApp({super.key});

  @override
  State<FormaApp> createState() => _FormaAppState();
}

class _FormaAppState extends State<FormaApp> {
  final _navKey = GlobalKey<NavigatorState>();
  late final AppServices _services = AppServices.create();
  SessionStatus? _lastStatus;

  @override
  void initState() {
    super.initState();
    BackgroundMotion.init(_services.database);
    AppLocale.init(_services.database);
    AppLocale.current.addListener(_onLocaleChanged);
    _services.session.addListener(_onSessionChanged);
    _services.session.boot();
  }

  @override
  void dispose() {
    AppLocale.current.removeListener(_onLocaleChanged);
    _services.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  /// `tr` does not depend on a BuildContext, so mark every widget (const ones
  /// too) for rebuild. Screens keep their state and navigation position.
  void _onLocaleChanged() {
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    setState(() {});
    (context as Element).visitChildren(rebuild);
  }

  /// When the session changes (login, logout, expired refresh token) the gate
  /// swaps the root screen. Pages that were pushed on top (login form,
  /// profile, a workout in progress...) must go away too.
  void _onSessionChanged() {
    final s = _services.session.status;
    if (s == _lastStatus) return;
    _lastStatus = s;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navKey.currentState?.popUntil((r) => r.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Forma',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: AppLocale.current.value,
      supportedLocales: AppLocale.supported,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      navigatorKey: _navKey,
      home: _SessionGate(services: _services),
    );
  }
}

/// Decides what the user sees from the session state:
/// unknown -> splash, signed out -> welcome/login, new account -> onboarding,
/// signed in -> the app.
class _SessionGate extends StatelessWidget {
  final AppServices services;
  const _SessionGate({required this.services});

  @override
  Widget build(BuildContext context) {
    final session = services.session;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        switch (session.status) {
          case SessionStatus.unknown:
            return SplashScreen(
              error: session.bootError,
              onRetry: session.boot,
            );
          case SessionStatus.unauthenticated:
            return AuthFlow(session: session);
          case SessionStatus.verifyEmail:
            return VerifyEmailScreen(
              key: ValueKey('verify-${session.user?.id}'),
              session: session,
            );
          case SessionStatus.onboarding:
            return OnboardingFlow(
              key: ValueKey('onboarding-${session.user?.id}'),
              session: session,
              profile: services.profile,
            );
          case SessionStatus.authenticated:
            return MainShell(
              key: ValueKey('shell-${session.user!.id}'),
              services: services,
              user: session.user!,
            );
        }
      },
    );
  }
}
