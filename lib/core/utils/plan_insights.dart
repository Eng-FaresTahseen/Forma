import '../l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../../models/progress_models.dart';
import '../../models/workout_models.dart';
import 'progress_insights.dart';

/// An insight about the plan, optionally with a one-tap fix.
class PlanInsight {
  final Insight insight;

  /// Exercise that fixes the problem, added to [day] when applied.
  final ExerciseDef? suggested;
  final int? day;
  const PlanInsight(this.insight, {this.suggested, this.day});
}

/// Reads the plan and points out gaps, imbalances and overload.
/// Runs on the device. The thresholds are common training rules of thumb,
/// not medical advice.
class PlanInsights {
  PlanInsights._();

  static const _major = [
    MuscleGroup.chest,
    MuscleGroup.back,
    MuscleGroup.shoulders,
    MuscleGroup.quads,
    MuscleGroup.hamstrings,
  ];

  static List<PlanInsight> generate(
    WorkoutPlan plan, {
    GoalType goal = GoalType.buildMuscle,
    bool Function(ExerciseDef)? available,
    int max = 4,
  }) {
    if (plan.exercises.isEmpty) {
      return [
        PlanInsight(
          Insight(
            Icons.playlist_add_rounded,
            'Your plan is empty'.tr,
            'Tap Edit plan and add exercises to the days you train.'.tr,
            InsightTone.watch,
          ),
        ),
      ];
    }

    final out = <PlanInsight>[];
    final sets = plan.setsPerMuscle;
    final taken = plan.exercises.map((e) => e.exercise.id).toSet();
    final days = plan.trainingDays;

    // Light day = best place to add something.
    int lightestDay() {
      if (days.isEmpty) return 1;
      var best = days.first;
      for (final d in days) {
        if (plan.setsOn(d) < plan.setsOn(best)) best = d;
      }
      return best;
    }

    // 1. Muscles with no work at all.
    for (final m in _major) {
      if ((sets[m] ?? 0) == 0) {
        final s = ExerciseLibrary.suggestFor(
          m,
          taken: taken,
          available: available,
        );
        out.add(
          PlanInsight(
            Insight(
              Icons.report_gmailerrorred_rounded,
              l10n('No ${m.label.toLowerCase()} work', 'لا يوجد تمرين ${m.label}'),
              s == null
                  ? l10n('Nothing in your plan trains ${m.label.toLowerCase()}.', 'لا يوجد في خطتك ما يدرّب ${m.label}.')
                  : l10n('Nothing in your plan trains ${m.label.toLowerCase()}. '
                        '${s.name} would cover it.', 'لا يوجد في خطتك ما يدرّب ${m.label}. ${s.name} سيغطيه.'),
              InsightTone.watch,
            ),
            suggested: s,
            day: lightestDay(),
          ),
        );
      }
    }

    // 2. Push / pull balance.
    final push = plan.patternSets[MovementPattern.push] ?? 0;
    final pull = plan.patternSets[MovementPattern.pull] ?? 0;
    if (pull > 0 && push / pull > 1.4) {
      final s = ExerciseLibrary.suggestFor(
        MuscleGroup.back,
        taken: taken,
        available: available,
      );
      out.add(
        PlanInsight(
          Insight(
            Icons.balance_rounded,
            'More pushing than pulling'.tr,
            l10n('$push push sets vs $pull pull sets a week. More back work keeps '
                'shoulders healthy.', '$push مجموعة دفع مقابل $pull مجموعة سحب أسبوعيًا. زيادة تمارين الظهر تحافظ على صحة الكتفين.'),
            InsightTone.watch,
          ),
          suggested: s,
          day: lightestDay(),
        ),
      );
    } else if (push > 0 && pull / push > 1.4) {
      final s = ExerciseLibrary.suggestFor(
        MuscleGroup.chest,
        taken: taken,
        available: available,
      );
      out.add(
        PlanInsight(
          Insight(
            Icons.balance_rounded,
            'More pulling than pushing'.tr,
            l10n('$pull pull sets vs $push push sets a week.', '$pull مجموعة سحب مقابل $push مجموعة دفع أسبوعيًا.'),
            InsightTone.watch,
          ),
          suggested: s,
          day: lightestDay(),
        ),
      );
    }

    // 3. Low weekly volume for muscles that are trained.
    if (goal != GoalType.stayActive) {
      for (final m in MuscleGroup.values) {
        final n = sets[m] ?? 0;
        if (m == MuscleGroup.core || m == MuscleGroup.calves) continue;
        if (n > 0 && n < 6) {
          final s = ExerciseLibrary.suggestFor(
            m,
            taken: taken,
            available: available,
          );
          out.add(
            PlanInsight(
              Insight(
                Icons.signal_cellular_alt_1_bar_rounded,
                l10n('Low ${m.label.toLowerCase()} volume', 'حجم تدريب ${m.label} منخفض'),
                l10n('Only $n sets a week. Most programs use 8-12 for muscles you '
                    'want to grow.', 'فقط $n مجموعات أسبوعيًا. معظم البرامج تستخدم من 8 إلى 12 للعضلات التي تريد تنميتها.'),
                InsightTone.info,
              ),
              suggested: s,
              day: lightestDay(),
            ),
          );
        }
      }
    }

    // 4. Long sessions.
    for (final d in days) {
      if (plan.minutesOn(d) > 90) {
        out.add(
          PlanInsight(
            Insight(
              Icons.timer_outlined,
              l10n('${kDayFull[d - 1]} is long', 'يوم ${kDayFull[d - 1].tr} طويل'),
              l10n('${plan.setsOn(d)} sets is about ${plan.minutesOn(d)} min. '
                  'Consider moving an exercise to a lighter day.', '${plan.setsOn(d)} مجموعة تستغرق حوالي ${plan.minutesOn(d)} دقيقة. فكّر في نقل تمرين إلى يوم أخف.'),
              InsightTone.watch,
            ),
          ),
        );
      }
    }

    // 5. Same muscle two days in a row.
    for (final d in days) {
      final next = d == 7 ? 1 : d + 1;
      if (!days.contains(next) || days.length < 2) continue;
      final a = _muscleSets(plan, d);
      final b = _muscleSets(plan, next);
      for (final m in a.keys) {
        if ((a[m] ?? 0) >= 5 && (b[m] ?? 0) >= 5) {
          out.add(
            PlanInsight(
              Insight(
                Icons.bedtime_outlined,
                l10n('${m.label} two days in a row', '${m.label} يومين متتاليين'),
                l10n('Hard ${m.label.toLowerCase()} work on ${kDayShort[d - 1]} and '
                    '${kDayShort[next - 1]}. Muscles usually need about 48 hours.', 'تمرين ${m.label} شاق يوم ${kDayShort[d - 1].tr} و${kDayShort[next - 1].tr}. العضلات تحتاج عادة نحو 48 ساعة.'),
                InsightTone.watch,
              ),
            ),
          );
          break;
        }
      }
    }

    // 6. Frequency.
    if (days.length >= 7) {
      out.add(
        PlanInsight(
          Insight(
            Icons.hotel_rounded,
            'No rest day'.tr,
            'You train every day. Keeping at least one rest day helps recovery.'.tr,
            InsightTone.watch,
          ),
        ),
      );
    } else if (days.length == 1) {
      out.add(
        PlanInsight(
          Insight(
            Icons.event_repeat_rounded,
            'Only one training day'.tr,
            'Training each muscle twice a week usually works better.'.tr,
            InsightTone.info,
          ),
        ),
      );
    }

    if (out.isEmpty) {
      out.add(
        PlanInsight(
          Insight(
            Icons.check_circle_outline_rounded,
            'Plan looks balanced'.tr,
            l10n('${days.length} days, ${plan.totalSets} sets a week, all major '
                'muscles covered.', '${days.length} أيام، ${plan.totalSets} مجموعة أسبوعيًا، وكل العضلات الرئيسية مغطاة.'),
            InsightTone.good,
          ),
        ),
      );
    }

    out.sort((a, b) => a.insight.tone.index.compareTo(b.insight.tone.index));
    return out.take(max).toList();
  }

  static Map<MuscleGroup, int> _muscleSets(WorkoutPlan plan, int day) {
    final m = <MuscleGroup, int>{};
    for (final e in plan.exercisesOn(day)) {
      m[e.exercise.primary] = (m[e.exercise.primary] ?? 0) + e.sets.length;
    }
    return m;
  }
}
