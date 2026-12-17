import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/network/api_exception.dart';
import '../models/coach_models.dart';
import '../models/nutrition_models.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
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

  /// Pro meal photos: run when the image icon in Add food is tapped
  /// (shows the subscription popup to Free users).
  final Future<bool> Function()? onRequirePro;
  final bool hasPaidAccess;
  final bool foodImageEnabled;
  final FoodAnalysisUsage? photoUsage;
  final Future<MealEstimate> Function(Uint8List image, String description)?
  onEstimateMealPhoto;
  final Future<FoodAnalysisUsage?> Function()? onRefreshPhotoUsage;
  final Future<bool> Function()? onRefreshFoodImageAccess;

  /// Set when shown as a tab: adds the bottom bar, hides Back.
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const NutritionScreen({
    super.key,
    required this.controller,
    this.onBack,
    this.onSuggestDinner,
    this.onRequirePro,
    this.hasPaidAccess = false,
    this.foodImageEnabled = true,
    this.photoUsage,
    this.onEstimateMealPhoto,
    this.onRefreshPhotoUsage,
    this.onRefreshFoodImageAccess,
    this.onNavTap,
    this.navIndex = FormaBottomNav.moreIndex,
  });

  static const int _glassMl = 250;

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

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Reset today?'.tr),
        content: Text(
          'Protein, carbs and fat for today go back to zero. Water is kept.'.tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Reset'.tr),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await _run(context, controller.resetFood);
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
      MacroEntry('Protein'.tr, day.protein, goal.proteinG),
      MacroEntry('Carbs'.tr, day.carbs, goal.carbsG),
      MacroEntry('Fat'.tr, day.fat, goal.fatG),
    ];
    final loading =
        controller.status == LoadStatus.loading &&
        day.goal.calories == 0 &&
        !day.hasFood;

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
                child: Text(
                  'Nutrition'.tr,
                  style: formaText(20, FontWeight.w800, AppColors.textPrimary),
                ),
              ),
            ),
            SizedBox(
              width: 48,
              child: Text(
                'Today'.tr,
                textAlign: TextAlign.end,
                style: formaText(14, FontWeight.w500, AppColors.textMuted),
              ),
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
            message: controller.error ?? 'Could not load nutrition.'.tr,
            onRetry: controller.load,
          )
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
                            Text(
                              '${day.remainingKcal}',
                              style: formaText(
                                30,
                                FontWeight.w800,
                                AppColors.primary,
                              ),
                            ),
                            Text(
                              'left'.tr,
                              style: formaText(
                                14,
                                FontWeight.w500,
                                AppColors.textMuted,
                              ),
                            ),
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
          FormaPanel(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Eaten today'.tr,
                        style: formaText(
                          20,
                          FontWeight.w800,
                          AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '${day.eatenKcal} ${'kcal'.tr}',
                      style: formaText(
                        18,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  day.hasFood
                      ? l10n(
                          '${day.protein.round()} g protein · ${day.carbs.round()} g carbs · ${day.fat.round()} g fat',
                          'بروتين ${day.protein.round()} جم · كربوهيدرات ${day.carbs.round()} جم · دهون ${day.fat.round()} جم',
                        )
                      : 'Nothing logged yet'.tr,
                  style: formaText(14, FontWeight.w400, AppColors.textMuted),
                ),
                const SizedBox(height: 14),
                FormaPrimaryButton(
                  label: 'Add food',
                  onTap: () => showAddFoodSheet(
                    context,
                    onSave: controller.addFood,
                    onEstimate: controller.estimateMeal,
                    onEstimatePhoto:
                        onEstimateMealPhoto ?? controller.estimateMealPhoto,
                    onRequirePro: onRequirePro,
                    hasPaidAccess: hasPaidAccess,
                    foodImageEnabled: foodImageEnabled,
                    photoUsage: photoUsage,
                    onRefreshPhotoUsage: onRefreshPhotoUsage,
                    onRefreshFoodImageAccess: onRefreshFoodImageAccess,
                  ),
                ),
                if (day.hasFood) ...[
                  const SizedBox(height: 10),
                  FormaSecondaryButton(
                    label: 'Reset today',
                    onTap: () => _confirmReset(context),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          FormaPanel(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Water'.tr,
                        style: formaText(
                          20,
                          FontWeight.w800,
                          AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n('${_fmt(day.waterL)} of ${_fmt(goal.waterL)} L', '${_fmt(day.waterL)} من ${_fmt(goal.waterL)} لتر'),
                        style: formaText(
                          14,
                          FontWeight.w400,
                          AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Material(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () =>
                        _run(context, () => controller.addWater(_glassMl)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      child: Text(
                        'Add glass'.tr,
                        style: formaText(
                          15,
                          FontWeight.w800,
                          AppColors.onPrimary,
                        ),
                      ),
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
                          Text(
                            'SHAFEQ'.tr,
                            style: formaText(
                              12,
                              FontWeight.w700,
                              AppColors.textMuted,
                              ls: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Suggest a high-protein dinner'.tr,
                            style: formaText(
                              17,
                              FontWeight.w800,
                              AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textPrimary,
                      size: 28,
                    ),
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
        Text(
          macro.label.tr,
          style: formaText(14, FontWeight.w500, AppColors.textMuted),
        ),
        const SizedBox(height: 2),
        Text(
          '$cur / $tgt ${'g'.tr}',
          style: formaText(18, FontWeight.w800, AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        FormaProgressBar(macro.target == 0 ? 0 : macro.current / macro.target),
      ],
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
