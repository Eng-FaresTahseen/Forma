import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/services/plan_generator.dart';
import '../core/utils/format.dart';
import '../core/widgets/add_food_sheet.dart';
import '../screens/coach_screen.dart';
import '../screens/groups_screen.dart';
import '../screens/home_screen.dart';
import '../screens/me_screen.dart';
import '../screens/nutrition_screen.dart';
import '../screens/progress_screen.dart';
import '../screens/swap_exercise_screen.dart';
import '../screens/today_workout_screen.dart';
import '../screens/train_screen.dart';
import '../screens/workout_complete_screen.dart';
import '../screens/workout_screen.dart';
import '../state/app_session.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Which weekdays (0 = Mon) each training day lands on.
List<int> _schedule(int days) => switch (days) {
      <= 2 => [0, 3],
      3 => [0, 2, 4],
      4 => [0, 1, 3, 4],
      5 => [0, 1, 2, 4, 5],
      _ => [0, 1, 2, 3, 4, 5],
    };

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String _equipLabel(Equipment e) => switch (e) {
      Equipment.bodyweight => 'Bodyweight',
      Equipment.dumbbells => 'Dumbbells',
      Equipment.fullGym => 'Gym equipment',
    };

/// The 5 tabs + every screen that opens on top of them.
class MainShell extends StatefulWidget {
  final AppSession session;
  const MainShell({super.key, required this.session});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  final Stopwatch _clock = Stopwatch();

  AppSession get s => widget.session;

  void _goTab(int i) => setState(() => _tab = i);

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  // ───────────── Workout flow: Today -> exercise 1..n -> Complete ─────────────

  void _openToday(PlanDay day) {
    final minutes = s.plan!.minutesPerSession;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (ctx) => TodayWorkoutScreen(
        dayTitle: day.name,
        heading: day.focus,
        time: '$minutes min',
        sets: '${day.totalSets}',
        exercises: [
          for (final e in day.exercises)
            WorkoutExercise(e.name, _cap(e.muscle), '${e.sets} x ${e.reps}'),
        ],
        onStart: () {
          _clock
            ..reset()
            ..start();
          Navigator.of(ctx).push(_exerciseRoute(day, 0));
        },
      ),
    ));
  }

  Route<void> _exerciseRoute(PlanDay day, int index, {String? name}) {
    final ex = day.exercises[index];
    final exName = name ?? ex.name;
    final sets = [
      for (var i = 0; i < ex.sets; i++)
        SetEntry(i + 1, '—', ex.reps, i == 0 ? SetStatus.now : SetStatus.next),
    ];
    return MaterialPageRoute<void>(
      builder: (ctx) => WorkoutScreen(
        key: ValueKey('${day.name}-$index-$exName'),
        exercise: exName,
        muscles: _cap(ex.muscle),
        exerciseIndex: index + 1,
        exerciseCount: day.exercises.length,
        progressSegments: day.exercises.length,
        progressDone: index + 1,
        restTotalSeconds: 90,
        restRemainingSeconds: 0,
        sets: sets,
        onBack: () => Navigator.of(ctx).pop(),
        onExerciseDone: () {
          if (index + 1 < day.exercises.length) {
            Navigator.of(ctx).pushReplacement(_exerciseRoute(day, index + 1));
          } else {
            _finishWorkout(ctx, day);
          }
        },
        onFinish: () => _finishWorkout(ctx, day),
        onSwap: () => _swap(ctx, day, index, exName),
      ),
    );
  }

  Future<void> _swap(
      BuildContext ctx, PlanDay day, int index, String current) async {
    final equipment = s.profile?.equipment ?? Equipment.fullGym;
    final alts = PlanGenerator.alternatives(current, equipment);
    if (alts.isEmpty) {
      _toast('No alternatives found for your equipment.');
      return;
    }
    final chosen = await Navigator.of(ctx).push<ExerciseAlternative>(
      MaterialPageRoute(
        builder: (c) => SwapExerciseScreen(
          replacing: current,
          reasons: const ['Equipment is taken', 'Not available', 'Injury'],
          alternatives: [
            for (var i = 0; i < alts.length; i++)
              ExerciseAlternative(
                alts[i].name,
                _equipLabel(alts[i].tier),
                'Works the same muscle group.',
                '${94 - i * 6}% match',
              ),
          ],
          onConfirm: (a) => Navigator.of(c).pop(a),
        ),
      ),
    );
    if (chosen == null || !ctx.mounted) return;
    Navigator.of(ctx).pushReplacement(_exerciseRoute(day, index, name: chosen.name));
  }

  void _finishWorkout(BuildContext ctx, PlanDay day) {
    _clock.stop();
    final e = _clock.elapsed;
    final mm = e.inMinutes.toString().padLeft(2, '0');
    final ss = (e.inSeconds % 60).toString().padLeft(2, '0');
    s.completeWorkout();
    Navigator.of(ctx).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (c) => WorkoutCompleteScreen(
          userName: s.user!.firstName,
          workoutName: day.name,
          time: '$mm:$ss',
          volume: '—',
          sets: '${day.totalSets}',
          newPrs: '0',
          crewMessage: '+100 pts for finishing today',
          onShareToGroup: () => _backToShell(c, 3),
          onBackToDashboard: () => _backToShell(c, 0),
        ),
      ),
      (route) => route.isFirst,
    );
  }

  void _backToShell(BuildContext c, int tab) {
    Navigator.of(c).popUntil((r) => r.isFirst);
    _goTab(tab);
  }

  // ───────────── Other pushed screens ─────────────

  List<MealEntry> _meals() {
    MealEntry one(String meal) {
      final items = s.foods.where((f) => f.meal == meal).toList();
      return MealEntry(
        meal == 'Snack' ? 'Snacks' : meal,
        items.isEmpty ? 'Nothing logged yet' : items.map((f) => f.name).join(', '),
        items.fold(0, (a, f) => a + f.kcal),
      );
    }

    return [for (final m in const ['Breakfast', 'Lunch', 'Dinner', 'Snack']) one(m)];
  }

  void _openNutrition() {
    final n = s.plan!.nutrition;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (ctx) => ListenableBuilder(
        listenable: s,
        builder: (context, child) => NutritionScreen(
          calorieGoal: n.calories,
          meals: _meals(),
          macros: [
            MacroEntry('Protein', s.proteinG, n.proteinG.toDouble()),
            MacroEntry('Carbs', s.carbsG, n.carbsG.toDouble()),
            MacroEntry('Fat', s.fatG, n.fatG.toDouble()),
          ],
          waterLiters: 0,
          waterGoalLiters: s.waterGoalLiters,
          onAddMeal: (meal) async {
            final food = await showAddFoodSheet(ctx, initialMeal: meal.name);
            if (food != null) s.addFood(food);
          },
          onSuggestDinner: () {
            Navigator.of(ctx).pop();
            _goTab(2);
          },
        ),
      ),
    ));
  }

  void _openProgress() {
    final n = s.plan!.nutrition;
    final w = s.profile?.weightKg ?? 0;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (ctx) => ProgressScreen(
        weights: [w],
        weeklyVolume: List.filled(7, 0.0),
        volumeChange: '0%',
        benchValue: '—',
        benchChange: 'No data yet',
        squatValue: '—',
        squatChange: 'No data yet',
        caloriesTarget: formatThousands(n.calories),
        proteinTarget: '${n.proteinG} g',
        waterTarget: '${s.waterGoalLiters} L',
        caloriesFill: 0,
        proteinFill: 0,
        waterFill: 0,
      ),
    ));
  }

  void _invite() {
    final code = s.user!.publicId;
    Clipboard.setData(ClipboardData(text: code));
    _toast('Your invite code $code was copied.');
  }

  // ───────────── Train tab helpers ─────────────

  List<DayStatus> _week(int n) {
    final sched = _schedule(n);
    final done = s.nextWorkoutIndex;
    return List.generate(7, (d) {
      final idx = sched.indexOf(d);
      if (idx == -1 || idx >= n) return DayStatus.none;
      if (idx < done) return DayStatus.done;
      if (idx == done) return DayStatus.today;
      return DayStatus.none;
    });
  }

  @override
  Widget build(BuildContext context) {
    final plan = s.plan;
    final user = s.user;
    final today = s.todayWorkout;
    if (plan == null || user == null || today == null) {
      return const SizedBox.shrink();
    }
    final n = plan.nutrition;
    final sched = _schedule(plan.days.length);

    return IndexedStack(
      index: _tab,
      children: [
        HomeScreen(
          navIndex: 0,
          onNavTap: _goTab,
          userName: user.firstName,
          calorieGoal: n.calories,
          eaten: s.eatenKcal,
          protein: s.proteinG,
          proteinTarget: n.proteinG.toDouble(),
          carbs: s.carbsG,
          carbsTarget: n.carbsG.toDouble(),
          fat: s.fatG,
          fatTarget: n.fatG.toDouble(),
          workoutTitle: today.name,
          exerciseCount: today.exercises.length,
          workoutMinutes: plan.minutesPerSession,
          waterLiters: 0,
          waterGoalLiters: s.waterGoalLiters,
          burned: 0,
          onStartWorkout: () => _openToday(today),
          onChatWithCoach: () => _goTab(2),
          onProfileTap: () => _goTab(4),
          onOpenNutrition: _openNutrition,
          onFoodAdded: s.addFood,
        ),
        TrainScreen(
          navIndex: 1,
          onNavTap: _goTab,
          week: _week(plan.days.length),
          todayTitle: today.name,
          todaySubtitle: '${today.focus} · ${plan.minutesPerSession} min',
          plan: [
            for (var i = 0; i < plan.days.length; i++)
              TrainPlanItem(plan.days[i].name, plan.days[i].focus,
                  _weekdays[sched[i % sched.length]]),
          ],
          onOpenWorkout: () => _openToday(today),
          onPlanTap: (item) => _openToday(
              plan.days.firstWhere((d) => d.name == item.title, orElse: () => today)),
        ),
        CoachScreen(navIndex: 2, onNavTap: _goTab, userName: user.firstName),
        GroupsScreen(
          navIndex: 3,
          onNavTap: _goTab,
          podium: [
            const CrewEntry(3, 'SA', 'Sara', 1090),
            CrewEntry(2, user.initials, 'You', 1180, isYou: true),
            const CrewEntry(1, 'OM', 'Omar', 1420),
          ],
          onInvite: _invite,
          onStartGroupWorkout: () => _toast('Group workouts are coming soon.'),
        ),
        MeScreen(
          navIndex: 4,
          onNavTap: _goTab,
          name: user.name,
          initials: user.initials,
          levelAndGoal: s.profile == null
              ? ''
              : '${AppSession.experienceLabel(s.profile!.experience)} · ${AppSession.goalLabel(s.profile!.goal)}',
          streakDays: 0,
          workouts: s.completedWorkouts,
          onOpenProgress: _openProgress,
          onGoalsAndPlan: s.restartOnboarding,
          onNotifications: () => _toast('Notifications are coming soon.'),
          onUnitsAndLanguage: () => _toast('Units and language are coming soon.'),
          onLogOut: s.logOut,
        ),
      ],
    );
  }
}
