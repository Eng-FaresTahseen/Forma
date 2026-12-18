import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/theme/app_theme.dart';
import 'package:forma/core/widgets/forma_ui.dart';
import 'package:forma/screens/welcome_screen.dart';

/// Smoke tests for the signed-out entry screen. The screen is pumped on its
/// own (no AppServices, session, network or database).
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
        home: WelcomeScreen(onGetStarted: onGetStarted, onLogin: onLogin),
      ),
    );
    // The hero loop repeats forever, so pumpAndSettle would never finish.
    await tester.pump(const Duration(seconds: 2));
  }

  final getStarted = find.text('Get started');
  final logIn = find.text('I already have an account');

  testWidgets('welcome screen renders its content without exceptions', (
    tester,
  ) async {
    await pumpWelcome(tester);

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('FORMA'), findsOneWidget);
    expect(
      find.textContaining('strongest self.', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('AI Coach'), findsOneWidget);
    expect(find.text('Fitness Goals'), findsOneWidget);
    expect(getStarted, findsOneWidget);
    expect(
      find.textContaining('Already have an account?', findRichText: true),
      findsOneWidget,
    );
    expect(logIn, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Get started calls onGetStarted only', (tester) async {
    var started = 0, login = 0;
    await pumpWelcome(
      tester,
      onGetStarted: () => started++,
      onLogin: () => login++,
    );

    await tester.ensureVisible(getStarted);
    await tester.tap(getStarted);
    await tester.pump();

    expect(started, 1);
    expect(login, 0);
  });

  testWidgets('I already have an account calls onLogin only', (tester) async {
    var started = 0, login = 0;
    await pumpWelcome(
      tester,
      onGetStarted: () => started++,
      onLogin: () => login++,
    );

    await tester.ensureVisible(logIn);
    await tester.tap(logIn);
    await tester.pump();

    expect(login, 1);
    expect(started, 0);
  });

  testWidgets('renders on a small phone with large text, no overflow', (
    tester,
  ) async {
    await pumpWelcome(
      tester,
      logicalSize: const Size(320, 568),
      textScale: 1.6,
    );

    expect(tester.takeException(), isNull);
    expect(getStarted, findsOneWidget);
  });

  testWidgets('renders with reduced motion', (tester) async {
    await pumpWelcome(tester, reduceMotion: true);

    expect(tester.takeException(), isNull);
    expect(getStarted, findsOneWidget);
  });
}
