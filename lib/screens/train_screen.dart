import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/plan_insights.dart';
import '../core/widgets/forma_ui.dart';
import '../core/widgets/insight_row.dart';
import '../models/progress_models.dart';
import '../models/workout_models.dart';
import '../state/load_status.dart';
import '../state/workout_plan_controller.dart';

enum DayStatus { done, today, planned, none }

/// Workouts tab. Everything shown comes from the plan in [controller]:
/// the week, today's session, a "Plan check" with one-tap fixes, the days,
/// and weekly sets per muscle.
class TrainScreen extends StatelessWidget {
  final WorkoutPlanController controller;

  /// Weekdays (1 = Mon) already trained this week.
  final GoalType goal;

  /// Filters suggestions by the user's equipment (null = no filter).
  final bool Function(ExerciseDef)? available;

  final VoidCallback? onOpenWorkout;

  /// Opens the plan editor on [day] (null = today). When [addExercise] is
  /// true the exercise picker opens straight away.
  final void Function(int? day, bool addExercise)? onEditPlan;

  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const TrainScreen({
    super.key,
    required this.controller,
    this.goal = GoalType.buildMuscle,
    this.available,
    this.onOpenWorkout,
    this.onEditPlan,
    this.onNavTap,
    this.navIndex = FormaBottomNav.workoutsIndex,
  });

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      bottom: FormaBottomNav(currentIndex: navIndex, onTap: onNavTap),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (controller.status == LoadStatus.loading &&
              controller.plan.exercises.isEmpty) {
            return const FormaLoading(label: 'Loading your plan');
          }
          if (controller.status == LoadStatus.error &&
              controller.plan.exercises.isEmpty) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              children: [
                const FormaPageTitle('Workouts'),
                const SizedBox(height: 16),
                FormaRetryBanner(
                  message: controller.error ?? 'Could not load your plan.'.tr,
                  onRetry: controller.load,
                ),
              ],
            );
          }
          final completedDays = controller.completedDays;
          final plan = controller.plan;
          final today = DateTime.now().weekday;
          final trainingToday = plan.isTrainingDay(today);
          final insights = PlanInsights.generate(
            plan,
            goal: goal,
            available: available,
          );

          DayStatus status(int d) {
            if (completedDays.contains(d)) return DayStatus.done;
            if (!plan.isTrainingDay(d)) return DayStatus.none;
            return d == today ? DayStatus.today : DayStatus.planned;
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            children: [
              Row(
                children: [
                  const Expanded(child: FormaPageTitle('Workouts')),
                  Material(
                    color: AppColors.primary,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => onEditPlan?.call(null, false),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 20, 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.edit_rounded,
                              size: 18,
                              color: AppColors.onPrimary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Edit plan'.tr,
                              style: formaText(
                                15,
                                FontWeight.w800,
                                AppColors.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Week tracker (tap a day to edit it)
              FormaPanel(
                padding: const EdgeInsets.fromLTRB(10, 18, 10, 16),
                child: Row(
                  children: [
                    for (var d = 1; d <= 7; d++)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onEditPlan?.call(d, false),
                          child: Column(
                            children: [
                              Text(
                                _letters[d - 1],
                                style: formaText(
                                  16,
                                  d == today
                                      ? FontWeight.w800
                                      : FontWeight.w400,
                                  d == today
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _DayDot(status: status(d)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Today
              if (trainingToday)
                FormaPanel(
                  highlighted: true,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FormaSectionLabel('${'Today'.tr} · ${kDayShort[today - 1].tr}'),
                      const SizedBox(height: 8),
                      Text(
                        plan.dayTitle(today),
                        style: formaText(
                          30,
                          FontWeight.w800,
                          AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n(
                          '${plan.exercisesOn(today).length} exercises · ${plan.setsOn(today)} sets · ~${plan.minutesOn(today)} min',
                          'التمارين: ${plan.exercisesOn(today).length} · المجموعات: ${plan.setsOn(today)} · ~${plan.minutesOn(today)} دقيقة',
                        ),
                        style: formaText(
                          16,
                          FontWeight.w400,
                          AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        plan.daySubtitle(today),
                        style: formaText(
                          15,
                          FontWeight.w600,
                          AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      FormaPrimaryButton(
                        label: completedDays.contains(today)
                            ? 'Train again'.tr
                            : 'Open workout'.tr,
                        onTap: onOpenWorkout,
                      ),
                    ],
                  ),
                )
              else
                _RestCard(plan: plan, today: today),
              const SizedBox(height: 14),

              // Plan check
              _PlanCheck(
                insights: insights,
                onApply: (p) {
                  if (p.suggested != null && p.day != null) {
                    controller.addExercises([p.suggested!], p.day!);
                  }
                },
              ),
              const SizedBox(height: 22),

              // My plan
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'My plan'.tr,
                      style: formaText(
                        22,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    l10n(
                      '${plan.trainingDays.length} days · ${plan.totalSets} sets',
                      'الأيام: ${plan.trainingDays.length} · المجموعات: ${plan.totalSets}',
                    ),
                    style: formaText(16, FontWeight.w400, AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (plan.trainingDays.isEmpty)
                FormaPanel(
                  child: Text(
                    'No exercises yet. Tap Edit plan to start.'.tr,
                    style: formaText(16, FontWeight.w400, AppColors.textMuted),
                  ),
                ),
              for (final d in plan.trainingDays) ...[
                _PlanTile(
                  day: d,
                  title: plan.dayTitle(d),
                  subtitle: plan.daySubtitle(d),
                  detail: l10n(
                    '${plan.setsOn(d)} sets · ~${plan.minutesOn(d)} min',
                    '${plan.setsOn(d)} مجموعة\n~${plan.minutesOn(d)} دقيقة',
                  ),
                  done: completedDays.contains(d),
                  onTap: () => onEditPlan?.call(d, false),
                ),
                const SizedBox(height: 12),
              ],
              FormaSecondaryButton(
                label: 'Add exercise',
                onTap: () => onEditPlan?.call(null, true),
              ),
              const SizedBox(height: 22),

              // Muscle balance
              _MuscleBalance(plan: plan),
              const SizedBox(height: 8),
            ],
          );
        },
      ),
    );
  }
}

class _RestCard extends StatelessWidget {
  final WorkoutPlan plan;
  final int today;
  const _RestCard({required this.plan, required this.today});

  @override
  Widget build(BuildContext context) {
    final next = plan.nextTrainingDay(today);
    return FormaPanel(
      highlighted: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FormaSectionLabel('${'Today'.tr} · ${kDayShort[today - 1].tr}'),
          const SizedBox(height: 8),
          Text(
            'Rest day'.tr,
            style: formaText(30, FontWeight.w800, AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            next == null
                ? 'Nothing is planned yet.'.tr
                : l10n(
                    'Next: ${plan.dayTitle(next)} on ${kDayFull[next - 1].tr}. Recovery is when muscles grow.',
                    'التالي: ${plan.dayTitle(next).tr} يوم ${kDayFull[next - 1].tr}. العضلات تنمو أثناء الراحة.',
                  ),
            style: formaText(16, FontWeight.w400, AppColors.textMuted, h: 1.35),
          ),
        ],
      ),
    );
  }
}

class _PlanCheck extends StatelessWidget {
  final List<PlanInsight> insights;
  final ValueChanged<PlanInsight> onApply;
  const _PlanCheck({required this.insights, required this.onApply});

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Plan check'.tr,
                style: formaText(19, FontWeight.w800, AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < insights.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            InsightRow(insight: insights[i].insight),
            if (insights[i].suggested != null && insights[i].day != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 52, top: 10),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Material(
                    color: AppColors.primaryGlow,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => onApply(insights[i]),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.add_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                l10n(
                                  'Add ${insights[i].suggested!.name} to ${kDayShort[insights[i].day! - 1].tr}',
                                  'أضف ${insights[i].suggested!.name} إلى ${kDayShort[insights[i].day! - 1].tr}',
                                ),
                                overflow: TextOverflow.ellipsis,
                                style: formaText(
                                  14,
                                  FontWeight.w800,
                                  AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _MuscleBalance extends StatelessWidget {
  final WorkoutPlan plan;
  const _MuscleBalance({required this.plan});

  @override
  Widget build(BuildContext context) {
    final sets = plan.setsPerMuscle;
    if (sets.isEmpty) return const SizedBox.shrink();
    final keys = sets.keys.toList()
      ..sort((a, b) => sets[b]!.compareTo(sets[a]!));
    final peak = sets.values.fold<int>(1, math.max);

    return FormaPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FormaSectionLabel('Weekly sets by muscle'),
          const SizedBox(height: 14),
          for (final m in keys) ...[
            Row(
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    m.label,
                    style: formaText(15, FontWeight.w500, AppColors.textMuted),
                  ),
                ),
                Expanded(child: FormaProgressBar(sets[m]! / peak)),
                SizedBox(
                  width: 34,
                  child: Text(
                    '${sets[m]}',
                    textAlign: TextAlign.right,
                    style: formaText(
                      16,
                      FontWeight.w800,
                      AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  final DayStatus status;
  const _DayDot({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case DayStatus.done:
        return Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            color: AppColors.onPrimary,
            size: 21,
          ),
        );
      case DayStatus.today:
        return Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 2),
          ),
        );
      case DayStatus.planned:
        return Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: AppColors.surfaceHigh,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.fitness_center,
            color: AppColors.textMuted,
            size: 16,
          ),
        );
      case DayStatus.none:
        return Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
        );
    }
  }
}

class _PlanTile extends StatelessWidget {
  final int day;
  final String title;
  final String subtitle;
  final String detail;
  final bool done;
  final VoidCallback? onTap;
  const _PlanTile({
    required this.day,
    required this.title,
    required this.subtitle,
    required this.detail,
    required this.done,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: FormaPanel(
          padding: const EdgeInsets.fromLTRB(16, 16, 18, 16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done ? AppColors.primary : AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: done
                    ? const Icon(
                        Icons.check_rounded,
                        color: AppColors.onPrimary,
                        size: 26,
                      )
                    : Text(
                        kDayShort[day - 1].tr,
                        style: formaText(
                          15,
                          FontWeight.w800,
                          AppColors.primary,
                        ),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: formaText(
                        20,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: formaText(
                        15,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                detail,
                textAlign: TextAlign.end,
                style: formaText(14, FontWeight.w500, AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
