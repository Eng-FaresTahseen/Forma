import 'package:flutter/material.dart';

import '../core/services/plan_generator.dart';
import '../screens/about_you_screen.dart';
import '../screens/create_account_screen.dart';
import '../screens/goal_screen.dart';
import '../screens/login_screen.dart';
import '../screens/plan_ready_screen.dart';
import '../screens/welcome_screen.dart';
import '../state/app_session.dart';
import 'main_shell.dart';

/// Decides what the user sees:
///   not logged in      -> AuthFlow (Welcome / Login / Create account)
///   logged in, no plan -> OnboardingFlow (Goal / About you / Plan ready)
///   otherwise          -> MainShell (Home, Train, Coach, Groups, Me)
class AppRoot extends StatelessWidget {
  final AppSession session;
  const AppRoot({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, child) {
        if (!session.isLoggedIn) return AuthFlow(session: session);
        if (!session.onboardingDone) return OnboardingFlow(session: session);
        return MainShell(session: session);
      },
    );
  }
}

// ───────────────────────── Auth ─────────────────────────

enum _AuthPage { welcome, login, signup }

class AuthFlow extends StatefulWidget {
  final AppSession session;
  const AuthFlow({super.key, required this.session});

  @override
  State<AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<AuthFlow> {
  _AuthPage _page = _AuthPage.welcome;

  void _go(_AuthPage p) => setState(() => _page = p);

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    switch (_page) {
      case _AuthPage.welcome:
        return WelcomeScreen(
          onGetStarted: () => _go(_AuthPage.signup),
          onLogin: () => _go(_AuthPage.login),
        );
      case _AuthPage.login:
        return LoginScreen(
          onBack: () => _go(_AuthPage.welcome),
          onLogin: s.logIn,
          onGoogle: s.signInWithGoogle,
          onGoToSignup: () => _go(_AuthPage.signup),
          onForgotPassword: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Password reset is coming soon.')),
          ),
        );
      case _AuthPage.signup:
        return CreateAccountScreen(
          onBack: () => _go(_AuthPage.welcome),
          onCreateAccount: s.register,
          onGoogle: s.signInWithGoogle,
          onGoToLogin: () => _go(_AuthPage.login),
        );
    }
  }
}

// ───────────────────────── Onboarding ─────────────────────────

enum _Step { goal, about, plan }

class OnboardingFlow extends StatefulWidget {
  final AppSession session;
  const OnboardingFlow({super.key, required this.session});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  _Step _step = _Step.goal;
  Goal _goal = Goal.buildMuscle;

  AppSession get _s => widget.session;

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Goal _goalFrom(GoalData g) => switch (g.letter) {
        'B' => Goal.buildMuscle,
        'L' => Goal.loseFat,
        'G' => Goal.getStronger,
        _ => Goal.stayActive,
      };

  void _build(AboutYouData d) {
    final age = int.tryParse(d.age);
    final height = double.tryParse(d.heightCm);
    final weight = double.tryParse(d.weightKg);
    final days = int.tryParse(d.daysPerWeek);
    if (age == null || height == null || weight == null || days == null) {
      _toast('Please fill in all the fields.');
      return;
    }
    final error = _s.buildPlan(UserProfile(
      goal: _goal,
      sex: d.isMale ? Sex.male : Sex.female,
      age: age,
      heightCm: height,
      weightKg: weight,
      daysPerWeek: days,
      experience: switch (d.experience) {
        'Beginner' => Experience.beginner,
        'Advanced' => Experience.advanced,
        _ => Experience.intermediate,
      },
      equipment: switch (d.equipment) {
        'Dumbbells' => Equipment.dumbbells,
        'Bodyweight' => Equipment.bodyweight,
        _ => Equipment.fullGym,
      },
    ));
    if (error != null) {
      _toast(error);
      return;
    }
    setState(() => _step = _Step.plan);
  }

  String _short(String dayName) {
    if (dayName == 'Upper Body') return 'Upper';
    if (dayName == 'Lower Body') return 'Lower';
    return dayName.replaceAll(' Day', '');
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case _Step.goal:
        return GoalScreen(
          onBack: _s.logOut, // first step: back = return to Welcome
          onContinue: (g) {
            _goal = _goalFrom(g);
            setState(() => _step = _Step.about);
          },
        );
      case _Step.about:
        return AboutYouScreen(
          onBack: () => setState(() => _step = _Step.goal),
          onBuildPlan: _build,
        );
      case _Step.plan:
        final plan = _s.plan;
        if (plan == null) return const SizedBox.shrink();
        final n = plan.nutrition;
        final kcal = n.calories == 0 ? 1 : n.calories;
        final names = <String>[];
        for (final d in plan.days) {
          final short = _short(d.name);
          if (!names.contains(short)) names.add(short);
        }
        return PlanReadyScreen(
          calories: n.calories,
          macros: [
            PlanMacro('Protein', n.proteinG, n.proteinG * 4 / kcal),
            PlanMacro('Carbs', n.carbsG, n.carbsG * 4 / kcal),
            PlanMacro('Fat', n.fatG, n.fatG * 9 / kcal),
          ],
          trainingTitle: '${plan.days.length} days a week, ${names.join(' / ')}',
          trainingSubtitle: 'About ${plan.minutesPerSession} minutes per session',
          onBack: () => setState(() => _step = _Step.about),
          onTrainWithFriends: () => _toast('Groups are coming soon.'),
          onGoToDashboard: _s.completeOnboarding,
        );
    }
  }
}
