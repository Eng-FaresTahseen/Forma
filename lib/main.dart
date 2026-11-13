import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/forma_ui.dart';
import 'screens/coach_screen.dart';
import 'screens/home_screen.dart';
import 'screens/nutrition_screen.dart';
import 'screens/train_screen.dart';
import 'screens/workout_complete_screen.dart';
import 'screens/workout_screen.dart';
import 'screens/swap_exercise_screen.dart';
import 'screens/today_workout_screen.dart';
// Reachable later from the onboarding flow (login / goal screens not built yet):
// import 'screens/about_you_screen.dart';
// import 'screens/plan_ready_screen.dart';

void main() => runApp(const FormaApp());

class FormaApp extends StatelessWidget {
  const FormaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Forma',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const MainShell(), // opens on Home (tab 0)
    );
  }
}

/// Holds the 5 bottom-nav tabs: Home, Train, Coach, Groups, Me.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _goTab(int i) => setState(() => _index = i);

  /// Today's workout overview -> Start -> active workout.
  void _openWorkout() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (ctx) => TodayWorkoutScreen(
        onBack: () => Navigator.of(ctx).pop(),
        onStart: () => _openActiveWorkout(ctx),
      ),
    ));
  }

  void _openActiveWorkout(BuildContext ctx) {
    Navigator.of(ctx).push(MaterialPageRoute(
      builder: (c) => WorkoutScreen(
        onBack: () => Navigator.of(c).pop(),
        // Temporary: jumps to the summary so the flow can be tested end to end.
        onLogSet: () => _openWorkoutComplete(c),
        onSwap: () => _openSwap(c),
      ),
    ));
  }

  void _openSwap(BuildContext ctx) {
    Navigator.of(ctx).push(MaterialPageRoute(
      builder: (c) => SwapExerciseScreen(
        onBack: () => Navigator.of(c).pop(),
        onConfirm: (_) => Navigator.of(c).pop(), // back to the active workout
      ),
    ));
  }

  void _openWorkoutComplete(BuildContext ctx) {
    Navigator.of(ctx).push(MaterialPageRoute(
      builder: (c) => WorkoutCompleteScreen(
        onShareToGroup: () {
          Navigator.of(c).popUntil((r) => r.isFirst);
          _goTab(3);
        },
        onBackToDashboard: () {
          Navigator.of(c).popUntil((r) => r.isFirst);
          _goTab(0);
        },
      ),
    ));
  }

  void _openNutrition() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (ctx) => NutritionScreen(
        onSuggestDinner: () {
          Navigator.of(ctx).pop();
          _goTab(2);
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: _index,
      children: [
        HomeScreen(
          navIndex: 0,
          onNavTap: _goTab,
          onStartWorkout: _openWorkout,
          onOpenNutrition: _openNutrition,
          onSeeAll: () => _goTab(3),
        ),
        TrainScreen(
          navIndex: 1,
          onNavTap: _goTab,
          onOpenWorkout: _openWorkout,
        ),
        CoachScreen(navIndex: 2, onNavTap: _goTab),
        _ComingSoon(title: 'Gym Crew', index: 3, onNavTap: _goTab),
        _ComingSoon(title: 'Me', index: 4, onNavTap: _goTab),
      ],
    );
  }
}

/// Placeholder for tabs whose screens are not built yet.
class _ComingSoon extends StatelessWidget {
  final String title;
  final int index;
  final ValueChanged<int> onNavTap;
  const _ComingSoon(
      {required this.title, required this.index, required this.onNavTap});

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      bottom: FormaBottomNav(currentIndex: index, onTap: onNavTap),
      body: Center(
        child: Text('$title (coming soon)',
            style: formaText(20, FontWeight.w800, Colors.white)),
      ),
    );
  }
}