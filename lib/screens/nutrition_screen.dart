import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../models/nutrition_models.dart';
import '../state/load_status.dart';
import '../state/nutrition_controller.dart';
import 'add_food_sheet.dart';

class MacroEntry {
  final String label;
  final double current;
  final double target;
  const MacroEntry(this.label, this.current, this.target);
}

/// Today's food, macros and water. Everything comes from [controller]
/// (GET /api/nutrition/summary) and every change goes back through it.
class NutritionScreen extends StatelessWidget {
  final NutritionController controller;
  final VoidCallback? onBack;
  final VoidCallback? onSuggestDinner;

  /// Set when shown as a tab: adds the bottom bar, hides Back.
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const NutritionScreen({
    super.key,
    required this.controller,
    this.onBack,
    this.onSuggestDinner,
    this.onNavTap,
    this.navIndex = FormaBottomNav.moreIndex,
  });

  static const double _glass = 0.25;

  String _fmt(double v) {
    var s = v.toStringAsFixed(2);
    s = s.replaceFirst(RegExp(r'0+$'), '');
    s = s.replaceFirst(RegExp(r'\.$'), '');
    return s;
  }

  /// Runs an API action and shows the server's message if it fails.
  Future<void> _run(BuildContext context, Future<void> Function() job) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await job();
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      bottom: onNavTap == null
          ? null
          : FormaBottomNav(currentIndex: navIndex, onTap: onNavTap),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => _content(context),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final day = controller.day;
    final goal = day.goal;
    final progress = goal.calories == 0 ? 0.0 : day.eatenKcal / goal.calories;
    final macros = [
      MacroEntry('Protein', day.protein, goal.proteinG),
      MacroEntry('Carbs', day.carbs, goal.carbsG),
      MacroEntry('Fat', day.fat, goal.fatG),
    ];
    final loading = controller.status == LoadStatus.loading &&
        day.goal.calories == 0 &&
        day.foods.isEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            if (onNavTap == null)
              FormaSquareIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: onBack ?? () => Navigator.maybePop(context),
              )
            else
              const SizedBox(width: 48),
            Expanded(
              child: Center(
                child: Text('Nutrition',
                    style:
                        formaText(20, FontWeight.w800, AppColors.textPrimary)),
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
        if (loading)
          const Padding(
            padding: EdgeInsets.only(top: 80),
            child: FormaLoading(label: 'Loading your day'),
          )
        else if (controller.status == LoadStatus.error)
          FormaRetryBanner(
              message: controller.error ?? 'Could not load nutrition.',
              onRetry: controller.load)
        else ...[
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
                            Text('${day.remainingKcal}',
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
                      for (var i = 0; i < macros.length; i++) ...[
                        _MacroRow(macro: macros[i]),
                        if (i != macros.length - 1) const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final type in MealType.values) ...[
            _MealCard(
              type: type,
              foods: [for (final f in day.foods) if (f.meal == type) f],
              onAdd: () => showAddFoodSheet(context,
                  initialMeal: type, onSave: controller.addFood),
              onRemove: (f) =>
                  _run(context, () => controller.removeFood(f.id)),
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
                          style: formaText(
                              20, FontWeight.w800, AppColors.textPrimary)),
                      const SizedBox(height: 2),
                      Text('${_fmt(day.waterL)} of ${_fmt(goal.waterL)} L',
                          style: formaText(
                              14, FontWeight.w400, AppColors.textMuted)),
                    ],
                  ),
                ),
                Material(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () =>
                        _run(context, () => controller.addWater(_glass)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 14),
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
              onTap: onSuggestDinner,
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
      ],
    );
  }
}

class _MealCard extends StatelessWidget {
  final MealType type;
  final List<FoodLog> foods;
  final VoidCallback onAdd;
  final ValueChanged<FoodLog> onRemove;
  const _MealCard({
    required this.type,
    required this.foods,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final total = foods.fold(0, (a, f) => a + f.kcal);
    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(type.label,
                        style: formaText(
                            20, FontWeight.w800, AppColors.textPrimary)),
                    if (foods.isEmpty) ...[
                      const SizedBox(height: 2),
                      Text('Nothing logged yet',
                          style: formaText(
                              14, FontWeight.w400, AppColors.textMuted)),
                    ],
                  ],
                ),
              ),
              Text('$total kcal',
                  style: formaText(16, FontWeight.w800, AppColors.textPrimary)),
              const SizedBox(width: 12),
              _AddButton(onTap: onAdd),
            ],
          ),
          for (final f in foods) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(f.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: formaText(
                          15, FontWeight.w500, AppColors.textPrimary)),
                ),
                Text('${f.kcal} kcal',
                    style:
                        formaText(14, FontWeight.w500, AppColors.textMuted)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Remove',
                  onPressed: () => onRemove(f),
                  icon: const Icon(Icons.close_rounded,
                      size: 18, color: AppColors.textMuted),
                ),
              ],
            ),
          ],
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
