import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/theme/app_theme.dart';
import 'package:forma/core/widgets/forma_ui.dart';
import 'package:forma/screens/welcome_screen.dart';

/// Smoke tests for the signed-out entry screen.
/// No AppServices, session, network or database required.
void main() {
  Future<void> pumpWelcome(
    WidgetTester tester, {
    VoidCallback? onGetStarted,
    VoidCallback? onLogin,
    Size logicalSize = const Size(360, 780),
    double textScale = 1,
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = logicalSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
        home: WelcomeScreen(
          onGetStarted: onGetStarted,
          onLogin: onLogin,
        ),
      ),
    );

    // The hero may contain repeating animations.
    await tester.pump(const Duration(seconds: 2));
  }

  final getStarted = find.text('Get started');
  final login = find.text('I already have an account');

  testWidgets('welcome screen renders its current content', (tester) async {
    await pumpWelcome(tester);

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(FormaLogo), findsOneWidget);

    expect(find.text('AI FITNESS COACH'), findsOneWidget);
    expect(
      find.text('Train smarter.\nEat better.\nTogether.'),
      findsOneWidget,
    );

    expect(find.text('Shafeq'), findsOneWidget);
    expect(find.text('Nutrition'), findsOneWidget);
    expect(find.text('Groups'), findsOneWidget);
    expect(find.text('Works offline'), findsOneWidget);

    expect(getStarted, findsOneWidget);
    expect(login, findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Get started calls onGetStarted only', (tester) async {
    var started = 0;
    var loginCount = 0;

    await pumpWelcome(
      tester,
      onGetStarted: () => started++,
      onLogin: () => loginCount++,
    );

    await tester.ensureVisible(getStarted);
    await tester.tap(getStarted);
    await tester.pump();

    expect(started, 1);
    expect(loginCount, 0);
  });

  testWidgets('Login calls onLogin only', (tester) async {
    var started = 0;
    var loginCount = 0;

    await pumpWelcome(
      tester,
      onGetStarted: () => started++,
      onLogin: () => loginCount++,
    );

    await tester.ensureVisible(login);
    await tester.tap(login);
    await tester.pump();

    expect(loginCount, 1);
    expect(started, 0);
  });

  testWidgets('renders on a small phone with large text without overflow', (
    tester,
  ) async {
    await pumpWelcome(
      tester,
      logicalSize: const Size(320, 568),
      textScale: 1.6,
    );

    expect(tester.takeException(), isNull);
    expect(getStarted, findsOneWidget);
    expect(login, findsOneWidget);
  });

  testWidgets('renders with reduced motion', (tester) async {
    await pumpWelcome(tester, reduceMotion: true);

    expect(tester.takeException(), isNull);
    expect(getStarted, findsOneWidget);
    expect(login, findsOneWidget);
  });
}