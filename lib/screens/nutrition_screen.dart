import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

class MealEntry {
  final String name;
  final String items;
  final int kcal;
  const MealEntry(this.name, this.items, this.kcal);
}

class MacroEntry {
  final String label;
  final double current;
  final double target;
  const MacroEntry(this.label, this.current, this.target);
}

class NutritionScreen extends StatefulWidget {
  final int calorieGoal;
  final List<MealEntry> meals;
  final List<MacroEntry> macros;
  final double waterLiters;
  final double waterGoalLiters;
  final VoidCallback? onBack;
  final ValueChanged<MealEntry>? onAddMeal;
  final VoidCallback? onSuggestDinner;

  const NutritionScreen({
    super.key,
    this.calorieGoal = 2200,
    this.meals = const [
      MealEntry('Breakfast', 'Oats, eggs, banana', 520),
      MealEntry('Lunch', 'Chicken, rice, salad', 640),
      MealEntry('Dinner', 'Nothing logged yet', 0),
      MealEntry('Snacks', 'Shake, yogurt, nuts', 480),
    ],
    this.macros = const [
      MacroEntry('Protein', 112, 150),
      MacroEntry('Carbs', 170, 240),
      MacroEntry('Fat', 48, 70),
    ],
    this.waterLiters = 1.5,
    this.waterGoalLiters = 3,
    this.onBack,
    this.onAddMeal,
    this.onSuggestDinner,
  });

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  static const double _glass = 0.25;
  late double _water = widget.waterLiters;

  int get _eaten => widget.meals.fold(0, (sum, m) => sum + m.kcal);
  int get _left => math.max(0, widget.calorieGoal - _eaten);

  String _fmt(double v) {
    var s = v.toStringAsFixed(2);
    s = s.replaceFirst(RegExp(r'0+$'), '');
    s = s.replaceFirst(RegExp(r'\.$'), '');
    return s;
  }

  void _addGlass() {
    setState(() => _water = math.min(widget.waterGoalLiters, _water + _glass));
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.calorieGoal == 0 ? 0.0 : _eaten / widget.calorieGoal;

    return FormaScaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(
            children: [
              FormaSquareIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: widget.onBack ?? () => Navigator.maybePop(context),
              ),
              Expanded(
                child: Center(
                  child: Text('Nutrition',
                      style: formaText(20, FontWeight.w800, AppColors.textPrimary)),
                ),
              ),
              SizedBox(
                width: 48,
                child: Text('Today',
                    textAlign: TextAlign.right,
                    style: formaText(14, FontWeight.w500, AppColors.textMuted)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          FormaPanel(
            highlighted: true,
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                SizedBox(
                  width: 128,
                  height: 128,
                  child: CustomPaint(
                    painter: _RingPainter(progress: progress),
                    child: Center(
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: const BoxDecoration(
                          color: AppColors.background,
                          shape: BoxShape.circle,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('$_left',
                                style: formaText(
                                    30, FontWeight.w800, AppColors.primary)),
                            Text('left',
                                style: formaText(
                                    14, FontWeight.w500, AppColors.textMuted)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    children: [
                      for (final m in widget.macros) ...[
                        _MacroRow(macro: m),
                        if (m != widget.macros.last) const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          for (final meal in widget.meals) ...[
            FormaPanel(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(meal.name,
                            style: formaText(
                                20, FontWeight.w800, AppColors.textPrimary)),
                        const SizedBox(height: 2),
                        Text(meal.items,
                            style: formaText(
                                14, FontWeight.w400, AppColors.textMuted)),
                      ],
                    ),
                  ),
                  Text('${meal.kcal} kcal',
                      style: formaText(16, FontWeight.w800, AppColors.textPrimary)),
                  const SizedBox(width: 12),
                  _AddButton(onTap: () {
                    if (widget.onAddMeal != null) {
                      widget.onAddMeal!(meal);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('Add food to ${meal.name} (coming soon)')),
                      );
                    }
                  }),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          FormaPanel(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Water',
                          style: formaText(20, FontWeight.w800, AppColors.textPrimary)),
                      const SizedBox(height: 2),
                      Text('${_fmt(_water)} of ${_fmt(widget.waterGoalLiters)} L',
                          style:
                              formaText(14, FontWeight.w400, AppColors.textMuted)),
                    ],
                  ),
                ),
                Material(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: _addGlass,
                    child: Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      child: Text('Add glass',
                          style: formaText(
                              15, FontWeight.w800, AppColors.onPrimary)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: widget.onSuggestDinner,
              child: FormaPanel(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AI COACH',
                              style: formaText(
                                  12, FontWeight.w700, AppColors.textMuted,
                                  ls: 1.2)),
                          const SizedBox(height: 4),
                          Text('Suggest a high-protein dinner',
                              style: formaText(
                                  17, FontWeight.w800, AppColors.textPrimary)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.textPrimary, size: 28),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroRow extends StatelessWidget {
  final MacroEntry macro;
  const _MacroRow({required this.macro});

  @override
  Widget build(BuildContext context) {
    final cur = macro.current.round();
    final tgt = macro.target.round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(macro.label,
            style: formaText(14, FontWeight.w500, AppColors.textMuted)),
        const SizedBox(height: 2),
        Text('$cur / $tgt g',
            style: formaText(18, FontWeight.w800, AppColors.textPrimary)),
        const SizedBox(height: 6),
        FormaProgressBar(macro.target == 0 ? 0 : macro.current / macro.target),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback? onTap;
  const _AddButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: const SizedBox(
          width: 48,
          height: 48,
          child: Icon(Icons.add_rounded, color: AppColors.onPrimary, size: 26),
        ),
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

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.track;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = AppColors.primary;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}
