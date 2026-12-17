import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../models/workout_models.dart';
import '../state/workout_plan_controller.dart';
import 'exercise_picker_screen.dart';

/// Edit the plan: choose a day, reorder / open / add exercises.
/// Every change goes through [WorkoutPlanController].
class PlanEditorScreen extends StatefulWidget {
  final WorkoutPlanController controller;
  final int initialDay; // 1..7
  final bool openPickerOnStart;
  final bool Function(ExerciseDef)? available;
  final VoidCallback? onBack;

  const PlanEditorScreen({
    super.key,
    required this.controller,
    this.initialDay = 1,
    this.openPickerOnStart = false,
    this.available,
    this.onBack,
  });

  @override
  State<PlanEditorScreen> createState() => _PlanEditorScreenState();
}

class _PlanEditorScreenState extends State<PlanEditorScreen> {
  late int _day = widget.initialDay;

  WorkoutPlanController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    if (widget.openPickerOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _addExercises();
      });
    }
  }

  Future<void> _addExercises() async {
    final picked = await Navigator.of(context).push<List<ExerciseDef>>(
      MaterialPageRoute(
        builder: (_) => ExercisePickerScreen(
          dayLabel: kDayFull[_day - 1].tr,
          alreadyIn: _c.plan
              .exercisesOn(_day)
              .map((e) => e.exercise.id)
              .toSet(),
          available: widget.available,
        ),
      ),
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    _c.addExercises(picked, _day);
  }

  void _openEditor(PlannedExercise e) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ExerciseEditorSheet(
        controller: _c,
        entryId: e.id,
        onMoved: (day) => setState(() => _day = day),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final plan = _c.plan;
        final items = plan.exercisesOn(_day);

        return FormaScaffold(
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    FormaSquareIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: widget.onBack ?? () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          'Edit plan'.tr,
                          style: formaText(
                            20,
                            FontWeight.w800,
                            AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Day selector
              SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (var d = 1; d <= 7; d++) ...[
                      if (d > 1) const SizedBox(width: 8),
                      FormaPill(
                        dense: true,
                        label: plan.isTrainingDay(d)
                            ? '${kDayShort[d - 1].tr} · ${plan.exercisesOn(d).length}'
                            : kDayShort[d - 1].tr,
                        selected: d == _day,
                        onTap: () => setState(() => _day = d),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FormaSectionLabel(kDayFull[_day - 1].tr),
                          const SizedBox(height: 2),
                          Text(
                            plan.dayTitle(_day),
                            style: formaText(
                              28,
                              FontWeight.w800,
                              AppColors.textPrimary,
                              ls: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (items.isNotEmpty)
                      Text(
                        l10n('${plan.setsOn(_day)} sets · ~${plan.minutesOn(_day)} min', 'المجموعات: ${plan.setsOn(_day)} · ~${plan.minutesOn(_day)} دقيقة'),
                        style: formaText(
                          15,
                          FontWeight.w500,
                          AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Expanded(
                child: items.isEmpty
                    ? _RestDay(dayName: kDayFull[_day - 1].tr)
                    : ReorderableListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        buildDefaultDragHandles: false,
                        itemCount: items.length,
                        // onReorderItem already gives the index after removal.
                        onReorderItem: (oldI, newI) =>
                            _c.reorder(_day, oldI, newI),
                        proxyDecorator: (child, _, _) =>
                            Material(color: Colors.transparent, child: child),
                        itemBuilder: (_, i) {
                          final e = items[i];
                          return Padding(
                            key: ValueKey(e.id),
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _EditorTile(
                              entry: e,
                              index: i,
                              onTap: () => _openEditor(e),
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: FormaPrimaryButton(
                  label: 'Add exercise',
                  onTap: _addExercises,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RestDay extends StatelessWidget {
  final String dayName;
  const _RestDay({required this.dayName});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Align(
        alignment: Alignment.topCenter,
        child: FormaPanel(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              const Icon(
                Icons.hotel_rounded,
                color: AppColors.primary,
                size: 34,
              ),
              const SizedBox(height: 10),
              Text(
                'Rest day'.tr,
                style: formaText(22, FontWeight.w800, AppColors.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                l10n('Nothing planned on $dayName. Add an exercise to turn it '
                'into a training day.', 'لا شيء مخطط يوم ${dayName.tr}. أضف تمرينًا ليصبح يوم تمرين.'),
                textAlign: TextAlign.center,
                style: formaText(
                  15,
                  FontWeight.w400,
                  AppColors.textMuted,
                  h: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorTile extends StatelessWidget {
  final PlannedExercise entry;
  final int index;
  final VoidCallback onTap;
  const _EditorTile({
    required this.entry,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ex = entry.exercise;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: FormaPanel(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '${index + 1}',
                  style: formaText(18, FontWeight.w800, AppColors.primary),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ex.name,
                      style: formaText(
                        17,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${ex.primary.label} · ${ex.equipment.label}',
                      style: formaText(
                        14,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    entry.setsLabel,
                    style: formaText(
                      16,
                      FontWeight.w800,
                      AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.weightLabel,
                    style: formaText(13, FontWeight.w500, AppColors.textMuted),
                  ),
                ],
              ),
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(
                    Icons.drag_handle_rounded,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Set editor sheet ─────────────────────────

/// Edit the sets (reps and weight) of one plan exercise, move it to another
/// day, or remove it. Changes are saved instantly.
class ExerciseEditorSheet extends StatelessWidget {
  final WorkoutPlanController controller;
  final String entryId;
  final ValueChanged<int>? onMoved;
  const ExerciseEditorSheet({
    super.key,
    required this.controller,
    required this.entryId,
    this.onMoved,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final e = controller.find(entryId);
        if (e == null) {
          // removed: close the sheet after this frame
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          });
          return const SizedBox.shrink();
        }
        final bw = e.exercise.equipment == Equipment.bodyweight;

        void setAt(int i, PlannedSet s) {
          final list = [...e.sets]..[i] = s;
          controller.updateSets(e.id, list);
        }

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: AppColors.border),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            20 + MediaQuery.of(context).padding.bottom,
          ),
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
                Text(
                  e.exercise.name,
                  style: formaText(24, FontWeight.w800, AppColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  '${e.exercise.primary.label} · ${e.exercise.equipment.label}',
                  style: formaText(15, FontWeight.w400, AppColors.textMuted),
                ),
                const SizedBox(height: 18),

                // header
                Row(
                  children: [
                    SizedBox(width: 36, child: FormaSectionLabel('Set')),
                    const Expanded(child: FormaSectionLabel('Reps')),
                    const Expanded(child: FormaSectionLabel('Weight (kg)')),
                    const SizedBox(width: 36),
                  ],
                ),
                const SizedBox(height: 10),

                for (var i = 0; i < e.sets.length; i++) ...[
                  Row(
                    children: [
                      SizedBox(
                        width: 36,
                        child: Text(
                          '${i + 1}',
                          style: formaText(
                            18,
                            FontWeight.w800,
                            AppColors.primary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _Stepper(
                          label: '${e.sets[i].reps}',
                          onMinus: () => setAt(
                            i,
                            e.sets[i].copyWith(
                              reps: (e.sets[i].reps - 1).clamp(1, 50).toInt(),
                            ),
                          ),
                          onPlus: () => setAt(
                            i,
                            e.sets[i].copyWith(
                              reps: (e.sets[i].reps + 1).clamp(1, 50).toInt(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stepper(
                          label: e.sets[i].weightKg == 0
                              ? (bw ? 'BW' : '0')
                              : formatKg(e.sets[i].weightKg),
                          onMinus: () => setAt(
                            i,
                            e.sets[i].copyWith(
                              weightKg: (e.sets[i].weightKg - 2.5)
                                  .clamp(0.0, 500.0)
                                  .toDouble(),
                            ),
                          ),
                          onPlus: () => setAt(
                            i,
                            e.sets[i].copyWith(
                              weightKg: (e.sets[i].weightKg + 2.5)
                                  .clamp(0.0, 500.0)
                                  .toDouble(),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 36,
                        child: e.sets.length > 1
                            ? IconButton(
                                padding: EdgeInsets.zero,
                                onPressed: () => controller.updateSets(
                                  e.id,
                                  [...e.sets]..removeAt(i),
                                ),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: AppColors.textMuted,
                                  size: 20,
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],

                const SizedBox(height: 4),
                FormaSecondaryButton(
                  label: 'Add set',
                  onTap: () => controller.updateSets(e.id, [
                    ...e.sets,
                    e.sets.isEmpty ? const PlannedSet(10, 0) : e.sets.last,
                  ]),
                ),
                const SizedBox(height: 20),

                const FormaSectionLabel('Move to'),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var d = 1; d <= 7; d++) ...[
                        if (d > 1) const SizedBox(width: 8),
                        FormaPill(
                          dense: true,
                          unselected: AppColors.surfaceHigh,
                          label: kDayShort[d - 1].tr,
                          selected: d == e.day,
                          onTap: () {
                            controller.moveToDay(e.id, d);
                            onMoved?.call(d);
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                Center(
                  child: TextButton(
                    onPressed: () => controller.remove(e.id),
                    child: Text(
                      'Remove from plan'.tr,
                      style: formaText(16, FontWeight.w800, AppColors.danger),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Stepper extends StatelessWidget {
  final String label;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  const _Stepper({
    required this.label,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _Btn(icon: Icons.remove_rounded, onTap: onMinus),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: formaText(17, FontWeight.w800, AppColors.textPrimary),
                ),
              ),
            ),
          ),
          _Btn(icon: Icons.add_rounded, onTap: onPlus),
        ],
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _Btn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 48,
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
    );
  }
}
