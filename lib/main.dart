import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'screens/coach_screen.dart';
import 'screens/groups_screen.dart';
import 'screens/home_screen.dart';
import 'screens/me_screen.dart';
import 'screens/nutrition_screen.dart';
import 'screens/progress_screen.dart';
import 'screens/swap_exercise_screen.dart';
import 'screens/today_workout_screen.dart';
import 'screens/train_screen.dart';
import 'screens/workout_complete_screen.dart';
import 'screens/workout_screen.dart';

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

  /// Active workout -> Finish -> summary, or Swap -> alternatives.
  void _openActiveWorkout(BuildContext ctx) {
    Navigator.of(ctx).push(MaterialPageRoute(
      builder: (c) => WorkoutScreen(
        onBack: () => Navigator.of(c).pop(),
        onFinish: () => _openWorkoutComplete(c),
        onSwap: () => _openSwap(c),
      ),
    ));
  }

  /// Swap exercise -> pick an alternative -> back to the workout.
  void _openSwap(BuildContext ctx) {
    Navigator.of(ctx).push(MaterialPageRoute(
      builder: (c) => SwapExerciseScreen(
        onBack: () => Navigator.of(c).pop(),
        onConfirm: (_) => Navigator.of(c).pop(),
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

  /// Me -> Progress and stats. Back goes to Me; the bottom bar jumps to a tab.
  void _openProgress() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (ctx) => ProgressScreen(
        onBack: () => Navigator.of(ctx).pop(),
        onNavTap: (i) {
          Navigator.of(ctx).popUntil((r) => r.isFirst);
          _goTab(i);
        },
      ),
    ));
  }

  /// Temporary message for buttons that have no screen yet.
  void _comingSoon(String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name - coming soon')),
    );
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
        GroupsScreen(
          navIndex: 3,
          onNavTap: _goTab,
          onInvite: () => _comingSoon('Invite'),
          onStartGroupWorkout: _openWorkout,
        ),
        MeScreen(
          navIndex: 4,
          onNavTap: _goTab,
          onOpenProgress: _openProgress,
          onGoalsAndPlan: () => _comingSoon('Goals and plan'),
          onNotifications: () => _comingSoon('Notifications'),
          onUnitsAndLanguage: () => _comingSoon('Units and language'),
          onLogOut: () => _comingSoon('Log out'),
        ),
      ],
    );
  }
}
