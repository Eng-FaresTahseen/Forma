import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

class CrewEntry {
  final int rank;
  final String initials;
  final String name;
  final int points;
  final bool isYou;
  const CrewEntry(this.rank, this.initials, this.name, this.points,
      {this.isYou = false});
}

/// Design page 8: Home dashboard.
class HomeScreen extends StatelessWidget {
  final String userName;
  final String initials;
  final String dateLabel;
  final int streakDays;

  final int calorieGoal;
  final int eaten;
  final int burned;
  final double protein, proteinTarget;
  final double carbs, carbsTarget;
  final double fat, fatTarget;

  final int steps, stepsGoal;
  final double waterLiters, waterGoalLiters;
  final String sleep;
  final double sleepFill;
  final int workoutsDone, workoutsGoal;

  final List<double> weekActivity; // 0..1, Mon..Sun
  final int highlightedDay; // index into weekActivity
  final String activityChange;

  final String nextWorkoutTitle;
  final String nextWorkoutSubtitle;
  final String insight;
  final List<CrewEntry> crew;

  final VoidCallback? onStartWorkout;
  final VoidCallback? onSeeAll;
  final VoidCallback? onOpenNutrition;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const HomeScreen({
    super.key,
    this.userName = 'Fares',
    this.initials = 'AL',
    this.dateLabel = 'Tuesday, October 27',
    this.streakDays = 7,
    this.calorieGoal = 2200,
    this.eaten = 1640,
    this.burned = 420,
    this.protein = 112,
    this.proteinTarget = 150,
    this.carbs = 170,
    this.carbsTarget = 240,
    this.fat = 48,
    this.fatTarget = 70,
    this.steps = 7420,
    this.stepsGoal = 10000,
    this.waterLiters = 1.5,
    this.waterGoalLiters = 3,
    this.sleep = '7h 20m',
    this.sleepFill = 0.92,
    this.workoutsDone = 4,
    this.workoutsGoal = 5,
    this.weekActivity = const [0.55, 0.78, 0.03, 0.9, 0.68, 1.0, 0.03],
    this.highlightedDay = 5,
    this.activityChange = '+12%',
    this.nextWorkoutTitle = 'Push Day: Chest and Triceps',
    this.nextWorkoutSubtitle = '6 exercises, about 55 min',
    this.insight =
        'Your protein is 38 g short today. A chicken meal or a shake will close the gap before your session tonight.',
    this.crew = const [
      CrewEntry(1, 'OM', 'Omar', 1420),
      CrewEntry(2, 'AL', 'You', 1180, isYou: true),
      CrewEntry(3, 'SA', 'Sara', 1090),
    ],
    this.onStartWorkout,
    this.onSeeAll,
    this.onOpenNutrition,
    this.onNavTap,
    this.navIndex = 0,
  });

  int get _net => eaten - burned;
  int get _left => math.max(0, calorieGoal - eaten);

  String _n(int v) {
    final s = v.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }

  String _l(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  double _ratio(num a, num b) => b == 0 ? 0 : a / b;

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      bottom: FormaBottomNav(currentIndex: navIndex, onTap: onNavTap),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        children: [
          // Top bar
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Image.asset('assets/icons/icon.png', width: 24, height: 24),
              ),
              const SizedBox(width: 12),
              Text('Forma',
                  style: formaText(22, FontWeight.w800, AppColors.textPrimary)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text('$streakDays-day streak',
                    style:
                        formaText(14, FontWeight.w700, AppColors.textPrimary)),
              ),
              const SizedBox(width: 10),
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                    color: AppColors.primary, shape: BoxShape.circle),
                child: Text(initials,
                    style: formaText(15, FontWeight.w800, AppColors.onPrimary)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(dateLabel,
              style: formaText(14, FontWeight.w400, AppColors.textMuted)),
          const SizedBox(height: 2),
          Text('Good morning, $userName',
              style: formaText(32, FontWeight.w800, AppColors.textPrimary,
                  ls: -0.5)),
          const SizedBox(height: 14),

          // Nutrition today
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpenNutrition,
            child: FormaPanel(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Nutrition today',
                          style: formaText(
                              20, FontWeight.w800, AppColors.textPrimary)),
                    ),
                    Text('Goal ${_n(calorieGoal)} kcal',
                        style:
                            formaText(14, FontWeight.w400, AppColors.textMuted)),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    SizedBox(
                      width: 128,
                      height: 128,
                      child: CustomPaint(
                        painter: _RingPainter(progress: _ratio(eaten, calorieGoal)),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('$_left',
                                  style: formaText(
                                      34, FontWeight.w800, AppColors.primary)),
                              Text('kcal left',
                                  style: formaText(
                                      14, FontWeight.w400, AppColors.textMuted)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        children: [
                          _KeyValue('Eaten', _n(eaten), AppColors.textPrimary),
                          const SizedBox(height: 14),
                          _KeyValue('Burned', _n(burned), AppColors.textPrimary),
                          const SizedBox(height: 14),
                          _KeyValue('Net', _n(_net), AppColors.primary),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _Macro('Protein', protein, proteinTarget)),
                    const SizedBox(width: 14),
                    Expanded(child: _Macro('Carbs', carbs, carbsTarget)),
                    const SizedBox(width: 14),
                    Expanded(child: _Macro('Fat', fat, fatTarget)),
                  ],
                ),
              ],
            ),
          ),
          ),
          const SizedBox(height: 12),

          // Stat tiles
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'STEPS',
                  value: _n(steps),
                  sub: 'Goal ${_n(stepsGoal)}',
                  fill: _ratio(steps, stepsGoal).toDouble(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: 'WATER',
                  value: '${_l(waterLiters)} L',
                  sub: 'Goal ${_l(waterGoalLiters)} L',
                  fill: _ratio(waterLiters, waterGoalLiters).toDouble(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'SLEEP',
                  value: sleep,
                  sub: 'Goal 8h',
                  fill: sleepFill,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: 'WORKOUTS',
                  value: '$workoutsDone / $workoutsGoal',
                  sub: 'This week',
                  fill: _ratio(workoutsDone, workoutsGoal).toDouble(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Weekly activity
          FormaPanel(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Weekly activity',
                          style: formaText(
                              20, FontWeight.w800, AppColors.textPrimary)),
                    ),
                    Text(activityChange,
                        style: formaText(16, FontWeight.w800, AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 104,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < weekActivity.length; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: FractionallySizedBox(
                              heightFactor: weekActivity[i].clamp(0.03, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: i == highlightedDay
                                      ? AppColors.primary
                                      : AppColors.surfaceHigh,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                      Expanded(
                        child: Text(d,
                            textAlign: TextAlign.center,
                            style: formaText(
                                14, FontWeight.w400, AppColors.textMuted)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Up next
          FormaPanel(
            highlighted: true,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('UP NEXT',
                    style: formaText(12, FontWeight.w700, AppColors.textMuted,
                        ls: 1.2)),
                const SizedBox(height: 6),
                Text(nextWorkoutTitle,
                    style:
                        formaText(22, FontWeight.w800, AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(nextWorkoutSubtitle,
                    style: formaText(14, FontWeight.w400, AppColors.textMuted)),
                const SizedBox(height: 14),
                FormaPrimaryButton(label: 'Start workout', onTap: onStartWorkout),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // AI coach insight
          FormaPanel(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('AI COACH INSIGHT',
                          style: formaText(
                              12, FontWeight.w700, AppColors.textMuted,
                              ls: 1.2)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text('New',
                          style: formaText(
                              14, FontWeight.w800, AppColors.onPrimary)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(insight,
                    style: formaText(
                        17, FontWeight.w500, AppColors.textPrimary, h: 1.35)),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Gym crew
          FormaPanel(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Gym Crew this week',
                          style: formaText(
                              20, FontWeight.w800, AppColors.textPrimary)),
                    ),
                    GestureDetector(
                      onTap: onSeeAll,
                      child: Text('See all',
                          style: formaText(
                              14, FontWeight.w400, AppColors.textMuted)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final c in crew) ...[
                  _CrewRow(entry: c, pts: _n(c.points)),
                  if (c != crew.last) const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyValue extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  const _KeyValue(this.label, this.value, this.valueColor);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label,
              style: formaText(14, FontWeight.w400, AppColors.textMuted)),
        ),
        Text(value, style: formaText(18, FontWeight.w800, valueColor)),
      ],
    );
  }
}

class _Macro extends StatelessWidget {
  final String label;
  final double current;
  final double target;
  const _Macro(this.label, this.current, this.target);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: formaText(14, FontWeight.w400, AppColors.textMuted)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('${current.round()} / ${target.round()} g',
              style: formaText(16, FontWeight.w800, AppColors.textPrimary)),
        ),
        const SizedBox(height: 6),
        FormaProgressBar(target == 0 ? 0 : current / target),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final double fill;
  const _StatTile(
      {required this.label,
      required this.value,
      required this.sub,
      required this.fill});

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: formaText(12, FontWeight.w700, AppColors.textMuted,
                  ls: 1.2)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: formaText(30, FontWeight.w800, AppColors.textPrimary)),
          ),
          const SizedBox(height: 2),
          Text(sub, style: formaText(14, FontWeight.w400, AppColors.textMuted)),
          const SizedBox(height: 10),
          FormaProgressBar(fill),
        ],
      ),
    );
  }
}

class _CrewRow extends StatelessWidget {
  final CrewEntry entry;
  final String pts;
  const _CrewRow({required this.entry, required this.pts});

  @override
  Widget build(BuildContext context) {
    final you = entry.isYou;
    final fg = you ? AppColors.onPrimary : AppColors.textPrimary;
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: you ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: you ? null : Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text('${entry.rank}',
                style: formaText(18, FontWeight.w700, fg)),
          ),
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: you ? AppColors.onPrimary : AppColors.surfaceHigh,
              shape: BoxShape.circle,
            ),
            child: Text(entry.initials,
                style: formaText(13, FontWeight.w800,
                    you ? AppColors.primary : AppColors.textPrimary)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(entry.name, style: formaText(18, FontWeight.w700, fg)),
          ),
          Text('$pts pts', style: formaText(18, FontWeight.w800, fg)),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  const _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = AppColors.track,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = AppColors.primary,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}