import '../l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../../models/ai_structured_models.dart';
import '../theme/app_colors.dart';
import 'forma_ui.dart';

/// Renders any structured AI answer with its own dedicated widget.
class AiStructuredView extends StatelessWidget {
  final AiStructuredReply reply;

  /// Food analysis only: shows an "Add to today" button when given.
  final VoidCallback? onAddFood;
  final ValueChanged<String>? onApplyWorkoutAction;
  final ValueChanged<String>? onRejectWorkoutAction;
  final String? busyActionId;
  final String? workoutActionError;

  const AiStructuredView({
    super.key,
    required this.reply,
    this.onAddFood,
    this.onApplyWorkoutAction,
    this.onRejectWorkoutAction,
    this.busyActionId,
    this.workoutActionError,
  });

  @override
  Widget build(BuildContext context) => switch (reply) {
    final AiWorkoutPlanReply r => WorkoutPlanCard(
      plan: r,
      onApplyAction: onApplyWorkoutAction,
      onRejectAction: onRejectWorkoutAction,
      busyActionId: busyActionId,
      actionError: workoutActionError,
    ),
    final AiNutritionPlanReply r => NutritionPlanCard(plan: r),
    final AiFoodAnalysisReply r => FoodAnalysisCard(
      analysis: r,
      onAdd: onAddFood,
    ),
  };
}

/// A weekly workout plan: one block per training day.
class WorkoutPlanCard extends StatelessWidget {
  final AiWorkoutPlanReply plan;
  final ValueChanged<String>? onApplyAction;
  final ValueChanged<String>? onRejectAction;
  final String? busyActionId;
  final String? actionError;

  const WorkoutPlanCard({
    super.key,
    required this.plan,
    this.onApplyAction,
    this.onRejectAction,
    this.busyActionId,
    this.actionError,
  });

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.fitness_center,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  plan.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: formaText(18, FontWeight.w800, AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            plan.isEmpty
                ? 'No exercises yet'.tr
                : l10n('${plan.days.length} training days · ${plan.exerciseCount} exercises', '${plan.days.length} أيام تدريب · ${plan.exerciseCount} تمرينًا'),
            style: formaText(13, FontWeight.w500, AppColors.textMuted),
          ),
          for (final d in plan.days) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  d.label,
                  style: formaText(15, FontWeight.w800, AppColors.primary),
                ),
                if (d.focus.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      d.focus,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: formaText(
                        13,
                        FontWeight.w500,
                        AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            for (final e in d.exercises)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        e.name,
                        style: formaText(
                          15,
                          FontWeight.w600,
                          AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        e.weightLabel.isEmpty
                            ? e.setsLabel
                            : '${e.setsLabel} · ${e.weightLabel}',
                        textAlign: TextAlign.right,
                        style: formaText(
                          14,
                          FontWeight.w500,
                          AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (plan.action != null) ...[
            const SizedBox(height: 16),
            _WorkoutActionControls(
              action: plan.action!,
              onApply: onApplyAction,
              onReject: onRejectAction,
              busy: busyActionId == plan.action!.id,
              error: actionError,
            ),
          ],
        ],
      ),
    );
  }
}

class _WorkoutActionControls extends StatelessWidget {
  final AiWorkoutAction action;
  final ValueChanged<String>? onApply;
  final ValueChanged<String>? onReject;
  final bool busy;
  final String? error;

  const _WorkoutActionControls({
    required this.action,
    required this.onApply,
    required this.onReject,
    required this.busy,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    final status = action.status.toUpperCase();
    if (status == 'APPLIED') {
      return _statusRow(
        Icons.check_circle_rounded,
        'Added to your workout plan'.tr,
        AppColors.primary,
      );
    }
    if (status == 'REJECTED') {
      return _statusRow(
        Icons.cancel_outlined,
        'Proposal dismissed'.tr,
        AppColors.textMuted,
      );
    }
    if (status == 'EXPIRED') {
      return _statusRow(
        Icons.schedule_rounded,
        'This proposal has expired'.tr,
        AppColors.warning,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: busy || onApply == null
                    ? null
                    : () => onApply!(action.id),
                icon: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded, size: 18),
                label: Text(
                  busy ? 'Applying...'.tr : 'Apply to My Workout Plan'.tr,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Dismiss proposal'.tr,
              onPressed: busy || onReject == null
                  ? null
                  : () => onReject!(action.id),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        if (error != null && error!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            error!,
            style: formaText(12, FontWeight.w600, AppColors.warning, h: 1.3),
          ),
        ],
      ],
    );
  }

  Widget _statusRow(IconData icon, String label, Color color) => Row(
    children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(width: 8),
      Expanded(
        child: Text(label, style: formaText(13, FontWeight.w700, color)),
      ),
    ],
  );
}

/// Daily calorie and macro targets, with each macro's share of the calories.
class NutritionPlanCard extends StatelessWidget {
  final AiNutritionPlanReply plan;
  const NutritionPlanCard({super.key, required this.plan});

  @override
  Widget build(BuildContext context) {
    final total = plan.calories <= 0 ? 1 : plan.calories;
    return FormaPanel(
      highlighted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.restaurant_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  plan.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: formaText(18, FontWeight.w800, AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${plan.calories}',
                style: formaText(34, FontWeight.w800, AppColors.primary),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'kcal / day'.tr,
                  style: formaText(14, FontWeight.w500, AppColors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MacroBar(
            label: 'Protein'.tr,
            grams: plan.proteinG,
            share: plan.proteinG * 4 / total,
          ),
          _MacroBar(
            label: 'Carbs'.tr,
            grams: plan.carbsG,
            share: plan.carbsG * 4 / total,
          ),
          _MacroBar(
            label: 'Fat'.tr,
            grams: plan.fatG,
            share: plan.fatG * 9 / total,
          ),
          if (plan.waterMl > 0) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.water_drop_rounded,
                  size: 16,
                  color: AppColors.water,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n('${(plan.waterMl / 1000).toStringAsFixed(1)} L water', '${(plan.waterMl / 1000).toStringAsFixed(1)} لتر ماء'),
                  style: formaText(14, FontWeight.w600, AppColors.textPrimary),
                ),
              ],
            ),
          ],
          if (plan.meals.isNotEmpty) ...[
            const SizedBox(height: 14),
            const FormaSectionLabel('Meal ideas'),
            const SizedBox(height: 6),
            for (final m in plan.meals)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        m.detail.isEmpty ? m.name : '${m.name} · ${m.detail}',
                        style: formaText(
                          14,
                          FontWeight.w600,
                          AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (m.kcal != null) ...[
                      const SizedBox(width: 10),
                      Text(
                        l10n('${m.kcal} kcal', '${m.kcal} سعرة'),
                        style: formaText(
                          13,
                          FontWeight.w500,
                          AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
          if (plan.note.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              plan.note,
              style: formaText(
                13,
                FontWeight.w400,
                AppColors.textMuted,
                h: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MacroBar extends StatelessWidget {
  final String label;
  final double grams;
  final double share;
  const _MacroBar({
    required this.label,
    required this.grams,
    required this.share,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: formaText(14, FontWeight.w600, AppColors.textPrimary),
              ),
            ),
            Text(
              l10n('${grams.round()} g', '${grams.round()} جم'),
              style: formaText(14, FontWeight.w800, AppColors.textPrimary),
            ),
          ],
        ),
        const SizedBox(height: 6),
        FormaProgressBar(share),
      ],
    ),
  );
}

/// The result of analysing a meal (from a photo or a description).
class FoodAnalysisCard extends StatelessWidget {
  final AiFoodAnalysisReply analysis;

  /// Adds the meal to today's log. Hidden when null.
  final VoidCallback? onAdd;
  const FoodAnalysisCard({super.key, required this.analysis, this.onAdd});

  @override
  Widget build(BuildContext context) {
    final low = analysis.isLowConfidence;
    final conf = switch (analysis.confidence) {
      'high' => 'High confidence'.tr,
      'low' => 'Low confidence'.tr,
      _ => 'Medium confidence'.tr,
    };
    return FormaPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  analysis.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: formaText(18, FontWeight.w800, AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (low ? AppColors.warning : AppColors.primary)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  conf,
                  style: formaText(
                    11,
                    FontWeight.w800,
                    low ? AppColors.warning : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
if (analysis.hasFood) ...[
  const SizedBox(height: 10),
  Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(
        '${analysis.kcal}',
        style: formaText(34, FontWeight.w800, AppColors.primary),
      ),
      const SizedBox(width: 6),
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          'kcal'.tr,
          style: formaText(14, FontWeight.w500, AppColors.textMuted),
        ),
      ),
    ],
  ),
  const SizedBox(height: 12),
  Row(
    children: [
      Expanded(
        child: _MacroTile(label: 'PROTEIN', grams: analysis.proteinG),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _MacroTile(label: 'CARBS', grams: analysis.carbsG),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _MacroTile(label: 'FAT', grams: analysis.fatG),
      ),
    ],
  ),
] else ...[
  const SizedBox(height: 10),
  Text(
    'No nutrition values were estimated because no food was identified in this image.'.tr,
    style: formaText(
      13,
      FontWeight.w600,
      AppColors.textMuted,
      h: 1.35,
    ),
  ),
],
if (analysis.hasFood && low) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'This is a rough guess. Check the amounts before adding.'.tr,
                    style: formaText(
                      13,
                      FontWeight.w600,
                      AppColors.warning,
                      h: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (analysis.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              analysis.note,
              style: formaText(
                13,
                FontWeight.w400,
                AppColors.textMuted,
                h: 1.35,
              ),
            ),
          ],
          if (analysis.hasFood && onAdd != null) ...[
            const SizedBox(height: 14),
            FormaSecondaryButton(label: 'Add to today', onTap: onAdd),
          ],
        ],
      ),
    );
  }
}

class _MacroTile extends StatelessWidget {
  final String label;
  final double grams;
  const _MacroTile({required this.label, required this.grams});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.surfaceHigh,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      children: [
        Text(
          label,
          style: formaText(10, FontWeight.w700, AppColors.textMuted, ls: 1),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            l10n('${grams.round()} g', '${grams.round()} جم'),
            style: formaText(18, FontWeight.w800, AppColors.textPrimary),
          ),
        ),
      ],
    ),
  );
}
