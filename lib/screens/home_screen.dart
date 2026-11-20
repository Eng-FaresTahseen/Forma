import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

/// One food item logged from the "Add food" sheet.
class FoodEntry {
  final String name;
  final String meal; // Breakfast / Lunch / Dinner / Snack
  final int kcal;
  final double protein;
  final double carbs;
  final double fat;
  const FoodEntry({
    required this.name,
    required this.meal,
    required this.kcal,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
  });
}

/// Home dashboard (updated layout).
class HomeScreen extends StatefulWidget {
  final String userName;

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
  final ValueChanged<FoodEntry>? onFoodAdded;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const HomeScreen({
    super.key,
    this.userName = 'Fares',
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
    this.onFoodAdded,
    this.onNavTap,
    this.navIndex = 0,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _eaten = widget.eaten;
  late double _protein = widget.protein;
  late double _carbs = widget.carbs;
  late double _fat = widget.fat;

  int get _remaining => math.max(0, widget.calorieGoal - _eaten);

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  String get _insight {
    if (widget.insight != null) return widget.insight!;
    final gap = (widget.proteinTarget - _protein).round();
    return gap > 0
        ? "You're making progress! You're still $gap g away from your daily protein target."
        : 'Great job! You hit your protein target today.';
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
    final entry = await showModalBottomSheet<FoodEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddFoodSheet(),
    );
    if (entry == null || !mounted) return;

    setState(() {
      _eaten += entry.kcal;
      _protein += entry.protein;
      _carbs += entry.carbs;
      _fat += entry.fat;
    });
    widget.onFoodAdded?.call(entry);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${entry.name} added to ${entry.meal}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      bottom: FormaBottomNav(currentIndex: widget.navIndex, onTap: widget.onNavTap),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        children: [
          // ── Header ──
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Center(
                  child: Image.asset('assets/icons/icon.png',
                      width: 22, height: 22),
                ),
              ),
              const SizedBox(width: 10),
              Text('FORMA',
                  style: formaText(14, FontWeight.w800, AppColors.primary,
                      ls: 1.6)),
              const Spacer(),
              FormaSquareIconButton(
                icon: Icons.person_outline_rounded,
                onTap: widget.onProfileTap,
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text('$_greeting!',
              style: formaText(34, FontWeight.w800, AppColors.textPrimary,
                  ls: -0.5)),
          const SizedBox(height: 2),
          Text('Ready to reach your goals, ${widget.userName}?',
              style: formaText(16, FontWeight.w400, AppColors.textMuted)),
          const SizedBox(height: 20),

          // ── Daily calories ──
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onOpenNutrition,
            child: FormaPanel(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text('Daily Calories',
                            style: formaText(
                                20, FontWeight.w800, AppColors.textPrimary)),
                      ),
                      Text(
                          '${_n(_eaten)} / ${_n(widget.calorieGoal)} kcal',
                          style: formaText(
                              14, FontWeight.w500, AppColors.textMuted)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: _ratio(_eaten, widget.calorieGoal).clamp(0.0, 1.0),
                      minHeight: 12,
                      backgroundColor: AppColors.track,
                      valueColor:
                          const AlwaysStoppedAnimation(AppColors.primary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('${_n(_remaining)} kcal remaining',
                      style: formaText(15, FontWeight.w700, AppColors.primary)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),

          // ── Today's nutrition + Add food ──
          Row(
            children: [
              Expanded(
                child: Text("Today's Nutrition",
                    style: formaText(22, FontWeight.w800, AppColors.textPrimary)),
              ),
              _AddFoodButton(onTap: _openAddFood),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _MacroCard('Fats', _fat, widget.fatTarget)),
              const SizedBox(width: 10),
              Expanded(child: _MacroCard('Carbs', _carbs, widget.carbsTarget)),
              const SizedBox(width: 10),
              Expanded(
                  child: _MacroCard('Protein', _protein, widget.proteinTarget)),
            ],
          ),
          const SizedBox(height: 16),

          // ── Today's workout ──
          FormaPanel(
            highlighted: true,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text("Today's Workout",
                          style: formaText(
                              16, FontWeight.w700, AppColors.textMuted)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGlow,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text('Upcoming',
                          style: formaText(
                              13, FontWeight.w800, AppColors.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(widget.workoutTitle,
                    style: formaText(
                        30, FontWeight.w800, AppColors.textPrimary, ls: -0.3)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.fitness_center,
                        size: 16, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    Text('${widget.exerciseCount} Exercises',
                        style: formaText(
                            14, FontWeight.w500, AppColors.textMuted)),
                    const SizedBox(width: 18),
                    const Icon(Icons.schedule_rounded,
                        size: 16, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    Text('${widget.workoutMinutes} min',
                        style: formaText(
                            14, FontWeight.w500, AppColors.textMuted)),
                  ],
                ),
                const SizedBox(height: 18),
                FormaPrimaryButton(
                    label: 'Start Workout', onTap: widget.onStartWorkout),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Water + burned ──
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _InfoTile(
                    icon: Icons.water_drop_outlined,
                    value:
                        '${_l(widget.waterLiters)} / ${_l(widget.waterGoalLiters)} L',
                    label: 'Water Intake',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _InfoTile(
                    icon: Icons.local_fire_department_outlined,
                    value: '${widget.burned} kcal',
                    label: 'Calories Burned',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── AI coach ──
          FormaPanel(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome,
                        color: AppColors.primary, size: 22),
                    const SizedBox(width: 10),
                    Text('AI Coach',
                        style: formaText(
                            20, FontWeight.w800, AppColors.textPrimary)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(_insight,
                    style: formaText(
                        16, FontWeight.w400, AppColors.textPrimary, h: 1.4)),
                const SizedBox(height: 12),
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
        ],
      ),
    );
  }
}

// ───────────────────────── Small widgets ─────────────────────────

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
          padding: const EdgeInsets.fromLTRB(12, 9, 16, 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add_rounded, size: 20, color: AppColors.onPrimary),
              const SizedBox(width: 4),
              Text('Add food',
                  style: formaText(14, FontWeight.w800, AppColors.onPrimary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MacroCard extends StatelessWidget {
  final String label;
  final double current;
  final double target;
  const _MacroCard(this.label, this.current, this.target);

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: formaText(14, FontWeight.w600, AppColors.textMuted)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('${current.round()}g',
                style: formaText(28, FontWeight.w800, AppColors.textPrimary)),
          ),
          Text('of ${target.round()}g',
              style: formaText(13, FontWeight.w500, AppColors.textMuted)),
          const SizedBox(height: 10),
          FormaProgressBar(target == 0 ? 0 : current / target),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _InfoTile(
      {required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: formaText(26, FontWeight.w800, AppColors.textPrimary)),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: formaText(14, FontWeight.w500, AppColors.textMuted)),
        ],
      ),
    );
  }
}

// ───────────────────────── Add food bottom sheet ─────────────────────────

class _AddFoodSheet extends StatefulWidget {
  const _AddFoodSheet();

  @override
  State<_AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends State<_AddFoodSheet> {
  static const _meals = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];

  final _name = TextEditingController();
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();

  int _meal = 1;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _kcal.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    super.dispose();
  }

  double _num(TextEditingController c) =>
      double.tryParse(c.text.trim()) ?? 0;

  void _submit() {
    final name = _name.text.trim();
    final kcal = int.tryParse(_kcal.text.trim()) ?? 0;
    if (name.isEmpty) {
      setState(() => _error = 'Enter the food name');
      return;
    }
    if (kcal <= 0) {
      setState(() => _error = 'Enter the calories');
      return;
    }
    Navigator.of(context).pop(FoodEntry(
      name: name,
      meal: _meals[_meal],
      kcal: kcal,
      protein: _num(_protein),
      carbs: _num(_carbs),
      fat: _num(_fat),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.track,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('Add food',
                  style: formaText(24, FontWeight.w800, AppColors.textPrimary)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _meals.length; i++)
                    Material(
                      color: i == _meal
                          ? AppColors.primary
                          : AppColors.surfaceHigh,
                      shape: const StadiumBorder(),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => setState(() => _meal = i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          child: Text(_meals[i],
                              style: formaText(
                                  14,
                                  FontWeight.w800,
                                  i == _meal
                                      ? AppColors.onPrimary
                                      : AppColors.textPrimary)),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              _SheetField(
                  label: 'FOOD NAME',
                  hint: 'e.g. Chicken and rice',
                  controller: _name,
                  numeric: false),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                      child: _SheetField(
                          label: 'CALORIES (KCAL)',
                          hint: '450',
                          controller: _kcal)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _SheetField(
                          label: 'PROTEIN (G)',
                          hint: '35',
                          controller: _protein)),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                      child: _SheetField(
                          label: 'CARBS (G)', hint: '50', controller: _carbs)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _SheetField(
                          label: 'FAT (G)', hint: '12', controller: _fat)),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style: formaText(13, FontWeight.w600,
                        Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 20),
              FormaPrimaryButton(label: 'Add food', onTap: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool numeric;
  const _SheetField({
    required this.label,
    required this.hint,
    required this.controller,
    this.numeric = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: formaText(12, FontWeight.w700, AppColors.textMuted, ls: 1.2)),
        const SizedBox(height: 8),
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: TextField(
            controller: controller,
            keyboardType: numeric
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.text,
            textCapitalization:
                numeric ? TextCapitalization.none : TextCapitalization.sentences,
            style: formaText(16, FontWeight.w500, AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: formaText(16, FontWeight.w400, AppColors.textMuted),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }
}