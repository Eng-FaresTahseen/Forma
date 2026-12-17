import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/network/api_exception.dart';
import '../data/profile_repository.dart';
import '../models/profile_models.dart';
import '../state/session_controller.dart';
import 'about_you_screen.dart';
import 'goal_screen.dart';
import 'plan_ready_screen.dart';

/// Goal -> About you -> Plan ready, shown right after sign-up (and again on
/// the next launch if the user quit before finishing).
///
/// The three answers are sent in ONE request when "Build my plan" is tapped,
/// so the server can create profile + nutrition goal + workout plan together.
class OnboardingFlow extends StatefulWidget {
  final SessionController session;
  final ProfileRepository profile;
  const OnboardingFlow({
    super.key,
    required this.session,
    required this.profile,
  });

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  int _step = 0;
  GoalData? _goal;
  OnboardingResult? _result;
  bool _loading = false;
  String? _error;

  Future<void> _build(AboutYouData about) async {
    final goal = _goal;
    if (goal == null || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await widget.profile.completeOnboarding(
        OnboardingRequest(goal.type, about),
      );
      if (!mounted) return;
      setState(() {
        _result = r;
        _loading = false;
        _step = 2;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.fieldErrors.values.isNotEmpty
            ? e.fieldErrors.values.first
            : e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Something went wrong. Please try again.'.tr;
      });
    }
  }

  Future<void> _backFromGoal() async {
    final out = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Sign out?'.tr),
        content: Text(
          'You can log in again and finish setting up later.'.tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Stay'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Sign out'.tr),
          ),
        ],
      ),
    );
    if (out == true) await widget.session.logout();
  }

  void _back() {
    if (_step == 0) {
      _backFromGoal();
    } else {
      setState(() => _step--);
    }
  }

  Widget _ready(OnboardingResult r) {
    final g = r.nutritionGoal;
    final cal = g.calories == 0 ? 1 : g.calories;
    double fill(double grams, int kcalPerG) =>
        (grams * kcalPerG / cal).clamp(0.05, 1.0).toDouble();

    final days = r.plan.trainingDays;
    final minutes = days.isEmpty
        ? 0
        : (days.fold<int>(0, (a, d) => a + r.plan.minutesOn(d)) / days.length)
              .round();

    return PlanReadyScreen(
      calories: g.calories,
      macros: [
        PlanMacro('Protein'.tr, g.proteinG.round(), fill(g.proteinG, 4)),
        PlanMacro('Carbs'.tr, g.carbsG.round(), fill(g.carbsG, 4)),
        PlanMacro('Fat'.tr, g.fatG.round(), fill(g.fatG, 9)),
      ],
      trainingTitle: days.isEmpty
          ? 'Your plan is empty. Add exercises in Workouts.'.tr
          : l10n('${days.length} days a week, ${r.plan.name}', '${days.length} أيام في الأسبوع، ${r.plan.name}'),
      trainingSubtitle: minutes == 0
          ? ''
          : l10n('About $minutes minutes per session', 'حوالي $minutes دقيقة لكل جلسة'),
      onBack: _back,
      onGoToDashboard: widget.session.finishOnboarding,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      // IndexedStack keeps the About-you form filled in when going back.
      child: IndexedStack(
        index: _step,
        children: [
          TickerMode(
            enabled: _step == 0,
            child: GoalScreen(
              onBack: _back,
              onContinue: (g) => setState(() {
                _goal = g;
                _step = 1;
              }),
            ),
          ),
          TickerMode(
            enabled: _step == 1,
            child: AboutYouScreen(
              onBack: _back,
              onBuildPlan: _build,
              isLoading: _loading,
              errorMessage: _error,
            ),
          ),
          TickerMode(
            enabled: _step == 2,
            child: _result == null
                ? const SizedBox.shrink()
                : _ready(_result!),
          ),
        ],
      ),
    );
  }
}
