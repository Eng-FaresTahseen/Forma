import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/add_food_sheet.dart';
import '../core/widgets/forma_ui.dart';
import '../models/food_entry.dart';

/// Home dashboard (new design).
class HomeScreen extends StatefulWidget {
  final String userName;
  final ImageProvider? avatar; // e.g. AssetImage('assets/images/me.jpg')

  final int calorieGoal;
  final int eaten;
  final double protein, proteinTarget;
  final double carbs, carbsTarget;
  final double fat, fatTarget;

  final String workoutTitle;
  final int exerciseCount;
  final int workoutMinutes;

  final double waterLiters, waterGoalLiters;
  final int burned;

  /// Leave null to build the message from the protein numbers.
  final String? insight;

  final VoidCallback? onStartWorkout;
  final VoidCallback? onChatWithCoach;
  final VoidCallback? onProfileTap;
  final VoidCallback? onOpenNutrition;
  final VoidCallback? onWaterTap;
  final VoidCallback? onBurnedTap;
  final ValueChanged<FoodEntry>? onFoodAdded;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const HomeScreen({
    super.key,
    this.userName = 'Fares',
    this.avatar,
    this.calorieGoal = 2400,
    this.eaten = 1650,
    this.protein = 90,
    this.proteinTarget = 150,
    this.carbs = 180,
    this.carbsTarget = 250,
    this.fat = 45,
    this.fatTarget = 70,
    this.workoutTitle = 'Chest & Triceps',
    this.exerciseCount = 6,
    this.workoutMinutes = 50,
    this.waterLiters = 1.5,
    this.waterGoalLiters = 2.5,
    this.burned = 320,
    this.insight,
    this.onStartWorkout,
    this.onChatWithCoach,
    this.onProfileTap,
    this.onOpenNutrition,
    this.onWaterTap,
    this.onBurnedTap,
    this.onFoodAdded,
    this.onNavTap,
    this.navIndex = 0,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Values come from the parent (AppSession), so Home and Nutrition always match.
  int get _eaten => widget.eaten;
  double get _protein => widget.protein;
  double get _carbs => widget.carbs;
  double get _fat => widget.fat;

  int get _remaining => math.max(0, widget.calorieGoal - _eaten);

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  String get _initials {
    final parts = widget.userName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, math.min(2, parts.first.length)).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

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

  double _ratio(num a, num b) => b == 0 ? 0 : (a / b).toDouble();

  Future<void> _openAddFood() async {
    final entry = await showAddFoodSheet(context);
    if (entry == null || !mounted) return;
    widget.onFoodAdded?.call(entry);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${entry.name} added to ${entry.meal}')),
    );
  }

  Widget _insightText() {
    final base = formaText(16, FontWeight.w400, AppColors.textPrimary, h: 1.4);
    if (widget.insight != null) return Text(widget.insight!, style: base);
    final gap = (widget.proteinTarget - _protein).round();
    if (gap <= 0) {
      return Text('Great job! You hit your protein target today.', style: base);
    }
    return Text.rich(TextSpan(style: base, children: [
      const TextSpan(text: "You're making progress! You're still "),
      TextSpan(
          text: '$gap g',
          style: formaText(16, FontWeight.w800, AppColors.primary, h: 1.4)),
      const TextSpan(text: ' away from your daily protein target.'),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      bottom: FormaBottomNav(currentIndex: widget.navIndex, onTap: widget.onNavTap),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        children: [
          // ── Header ──
          Row(
            children: [
              const FormaLogo(size: 34),
              const SizedBox(width: 10),
              Text('FORMA',
                  style: formaText(26, FontWeight.w800, AppColors.primary,
                      ls: 1.2)),
              const Spacer(),
              _Avatar(
                  initials: _initials,
                  image: widget.avatar,
                  onTap: widget.onProfileTap),
            ],
          ),
          const SizedBox(height: 14),
          Text('$_greeting!',
              style: formaText(42, FontWeight.w800, AppColors.textPrimary,
                  ls: -1)),
          const SizedBox(height: 2),
          Text('Ready to reach your goals?',
              style: formaText(18, FontWeight.w400, AppColors.textMuted)),
          const SizedBox(height: 20),

          // ── Calories consumed ──
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onOpenNutrition,
            child: FormaPanel(
              highlighted: true,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          color: AppColors.primary, size: 36),
                      const SizedBox(width: 10),
                      Container(width: 1, height: 48, color: AppColors.border),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Calories Consumed',
                                style: formaText(
                                    13, FontWeight.w500, AppColors.textMuted)),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text.rich(TextSpan(children: [
                                TextSpan(
                                    text: _n(_eaten),
                                    style: formaText(30, FontWeight.w800,
                                        AppColors.textPrimary)),
                                TextSpan(
                                    text: ' / ${_n(widget.calorieGoal)} kcal',
                                    style: formaText(17, FontWeight.w500,
                                        AppColors.textPrimary)),
                              ])),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(width: 1, height: 48, color: AppColors.border),
                      const SizedBox(width: 10),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGlow,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text('${_n(_remaining)} kcal',
                                style: formaText(
                                    14, FontWeight.w800, AppColors.primary)),
                          ),
                          const SizedBox(height: 4),
                          Text('remaining',
                              style: formaText(
                                  13, FontWeight.w400, AppColors.textMuted)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: _ratio(_eaten, widget.calorieGoal).clamp(0.0, 1.0),
                      minHeight: 14,
                      backgroundColor: AppColors.track,
                      valueColor:
                          const AlwaysStoppedAnimation(AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ── Today's nutrition + Add Food ──
          Row(
            children: [
              Expanded(
                child: Text("Today's Nutrition",
                    style: formaText(22, FontWeight.w800, AppColors.textPrimary)),
              ),
              _AddFoodButton(onTap: _openAddFood),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  child: _MacroCard(Icons.egg_alt_rounded, 'Protein', _protein,
                      widget.proteinTarget)),
              const SizedBox(width: 10),
              Expanded(
                  child: _MacroCard(Icons.grass_rounded, 'Carbs', _carbs,
                      widget.carbsTarget)),
              const SizedBox(width: 10),
              Expanded(
                  child: _MacroCard(Icons.water_drop_rounded, 'Fats', _fat,
                      widget.fatTarget)),
            ],
          ),
          const SizedBox(height: 18),

          // ── Today's workout ──
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                FormaPanel(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calendar_month_outlined,
                              color: AppColors.primary, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text("Today's Workout",
                                style: formaText(
                                    16, FontWeight.w500, AppColors.textMuted)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGlow,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 6),
                                Text('Upcoming',
                                    style: formaText(13, FontWeight.w700,
                                        AppColors.primary)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(widget.workoutTitle,
                          style: formaText(
                              32, FontWeight.w800, AppColors.textPrimary,
                              ls: -0.4)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.schedule_rounded,
                              size: 18, color: AppColors.textMuted),
                          const SizedBox(width: 6),
                          Text('${widget.workoutMinutes} min',
                              style: formaText(
                                  15, FontWeight.w500, AppColors.textMuted)),
                          Container(
                            width: 1,
                            height: 18,
                            margin: const EdgeInsets.symmetric(horizontal: 14),
                            color: AppColors.border,
                          ),
                          const Icon(Icons.fitness_center,
                              size: 18, color: AppColors.textMuted),
                          const SizedBox(width: 6),
                          Text('${widget.exerciseCount} Exercises',
                              style: formaText(
                                  15, FontWeight.w500, AppColors.textMuted)),
                        ],
                      ),
                      const SizedBox(height: 18),
                      FractionallySizedBox(
                        widthFactor: 0.74,
                        alignment: Alignment.centerLeft,
                        child: _StartButton(onTap: widget.onStartWorkout),
                      ),
                    ],
                  ),
                ),
                // Soft decorative dumbbell (replace with an image if you have one)
                Positioned(
                  right: -24,
                  bottom: -14,
                  child: IgnorePointer(
                    child: Transform.rotate(
                      angle: -0.55,
                      child: Icon(Icons.fitness_center,
                          size: 150,
                          color: AppColors.textPrimary.withValues(alpha: 0.06)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Water + burned ──
          Row(
            children: [
              Expanded(
                child: _InfoTile(
                  icon: Icons.water_drop_rounded,
                  iconColor: AppColors.water,
                  label: 'Water Intake',
                  value:
                      '${_l(widget.waterLiters)} / ${_l(widget.waterGoalLiters)} L',
                  onTap: widget.onWaterTap,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _InfoTile(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: AppColors.primary,
                  label: 'Calories Burned',
                  value: '${widget.burned} kcal',
                  onTap: widget.onBurnedTap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── AI coach ──
          FormaPanel(
            highlighted: true,
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome,
                              color: AppColors.primary, size: 22),
                          const SizedBox(width: 8),
                          Text('AI Coach',
                              style: formaText(
                                  19, FontWeight.w800, AppColors.primary)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _insightText(),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: widget.onChatWithCoach,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Chat with your coach',
                                style: formaText(
                                    15, FontWeight.w800, AppColors.primary)),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_forward_rounded,
                                color: AppColors.primary, size: 18),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                      color: AppColors.primaryGlow, shape: BoxShape.circle),
                  child: const Icon(Icons.smart_toy_rounded,
                      color: AppColors.primary, size: 34),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Small widgets ─────────────────────────

class _Avatar extends StatelessWidget {
  final String initials;
  final ImageProvider? image;
  final VoidCallback? onTap;
  const _Avatar({required this.initials, this.image, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 58,
        height: 58,
        child: Stack(
          children: [
            Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: CircleAvatar(
                backgroundColor: AppColors.surfaceHigh,
                backgroundImage: image,
                child: image == null
                    ? Text(initials,
                        style: formaText(
                            16, FontWeight.w800, AppColors.textPrimary))
                    : null,
              ),
            ),
            Positioned(
              right: 0,
              bottom: 2,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.background, width: 2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddFoodButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddFoodButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 20, 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add_rounded, size: 22, color: AppColors.onPrimary),
              const SizedBox(width: 6),
              Text('Add Food',
                  style: formaText(15, FontWeight.w800, AppColors.onPrimary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MacroCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final double current;
  final double target;
  const _MacroCard(this.icon, this.label, this.current, this.target);

  @override
  Widget build(BuildContext context) {
    final ratio = target == 0 ? 0.0 : current / target;
    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: formaText(14, FontWeight.w500, AppColors.textMuted)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(TextSpan(children: [
              TextSpan(
                  text: '${current.round()}',
                  style: formaText(26, FontWeight.w800, AppColors.textPrimary)),
              TextSpan(
                  text: ' / ${target.round()} g',
                  style: formaText(14, FontWeight.w500, AppColors.textMuted)),
            ])),
          ),
          const SizedBox(height: 4),
          Text('${(ratio * 100).round()}%',
              style: formaText(15, FontWeight.w800, AppColors.primary)),
          const SizedBox(height: 8),
          FormaProgressBar(ratio),
        ],
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  final VoidCallback? onTap;
  const _StartButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
              color: AppColors.primaryGlow, blurRadius: 22, offset: Offset(0, 8)),
        ],
      ),
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.play_arrow_rounded,
                      color: AppColors.onPrimary, size: 26),
                  const SizedBox(width: 8),
                  Text('Start Workout',
                      style:
                          formaText(16, FontWeight.w800, AppColors.onPrimary)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final VoidCallback? onTap;
  const _InfoTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: FormaPanel(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      overflow: TextOverflow.ellipsis,
                      style: formaText(13, FontWeight.w500, AppColors.textMuted)),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value,
                        style: formaText(
                            21, FontWeight.w800, AppColors.textPrimary)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 22),
          ],
        ),
      ),
    );
  }
}
