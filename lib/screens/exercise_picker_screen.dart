import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../models/workout_models.dart';

/// Pick one or more exercises from the library. Pops with the chosen list.
class ExercisePickerScreen extends StatefulWidget {
  /// Exercise ids already on the target day (shown as "In plan").
  final Set<String> alreadyIn;
  final String dayLabel;

  /// When set, a "My equipment" switch filters the list with it.
  final bool Function(ExerciseDef)? available;

  const ExercisePickerScreen({
    super.key,
    required this.alreadyIn,
    required this.dayLabel,
    this.available,
  });

  @override
  State<ExercisePickerScreen> createState() => _ExercisePickerScreenState();
}

class _ExercisePickerScreenState extends State<ExercisePickerScreen> {
  final _search = TextEditingController();
  MuscleGroup? _muscle; // null = all
  bool _onlyMine = false;
  final _picked = <ExerciseDef>[];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<ExerciseDef> get _results {
    final q = _search.text.trim().toLowerCase();
    return ExerciseLibrary.all.where((e) {
      if (_muscle != null && e.primary != _muscle) return false;
      if (_onlyMine && widget.available != null && !widget.available!(e)) {
        return false;
      }
      if (q.isNotEmpty &&
          !e.name.toLowerCase().contains(q) &&
          !e.primary.label.toLowerCase().contains(q) &&
          !e.equipment.label.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  void _toggle(ExerciseDef e) {
    setState(() {
      _picked.contains(e) ? _picked.remove(e) : _picked.add(e);
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return FormaScaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(
              children: [
                FormaSquareIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        'Add exercises'.tr,
                        style: formaText(
                          20,
                          FontWeight.w800,
                          AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        l10n('to ${widget.dayLabel}', 'إلى ${widget.dayLabel.tr}'),
                        style: formaText(
                          14,
                          FontWeight.w400,
                          AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Search
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    color: AppColors.textMuted,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      style: formaText(
                        16,
                        FontWeight.w500,
                        AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search exercises'.tr,
                        hintStyle: formaText(
                          16,
                          FontWeight.w400,
                          AppColors.textMuted,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  if (_search.text.isNotEmpty)
                    GestureDetector(
                      onTap: () => setState(_search.clear),
                      child: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Muscle filter
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                FormaPill(
                  dense: true,
                  label: 'All',
                  selected: _muscle == null,
                  onTap: () => setState(() => _muscle = null),
                ),
                for (final m in MuscleGroup.values) ...[
                  const SizedBox(width: 8),
                  FormaPill(
                    dense: true,
                    label: m.label,
                    selected: _muscle == m,
                    onTap: () => setState(() => _muscle = m),
                  ),
                ],
              ],
            ),
          ),
          if (widget.available != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Only exercises for my equipment'.tr,
                      style: formaText(
                        15,
                        FontWeight.w500,
                        AppColors.textMuted,
                      ),
                    ),
                  ),
                  Switch(
                    value: _onlyMine,
                    activeThumbColor: AppColors.onPrimary,
                    activeTrackColor: AppColors.primary,
                    onChanged: (v) => setState(() => _onlyMine = v),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),

          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Text(
                      'No exercises found'.tr,
                      style: formaText(
                        16,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final e = results[i];
                      return _PickTile(
                        exercise: e,
                        inPlan: widget.alreadyIn.contains(e.id),
                        selected: _picked.contains(e),
                        onTap: () => _toggle(e),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: FormaPrimaryButton(
              label: _picked.isEmpty
                  ? 'Select exercises'
                  : l10n('Add ${_picked.length} '
                        '${_picked.length == 1 ? 'exercise' : 'exercises'}', 'أضف ${_picked.length} ${_picked.length == 1 ? 'تمرينًا' : 'تمارين'}'),
              onTap: _picked.isEmpty
                  ? null
                  : () => Navigator.of(context).pop(List.of(_picked)),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickTile extends StatelessWidget {
  final ExerciseDef exercise;
  final bool inPlan;
  final bool selected;
  final VoidCallback onTap;
  const _PickTile({
    required this.exercise,
    required this.inPlan,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: FormaPanel(
          highlighted: selected,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.fitness_center,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: formaText(
                        17,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${exercise.primary.label} · ${exercise.equipment.label}',
                      style: formaText(
                        14,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (inPlan && !selected)
                Text(
                  'In plan'.tr,
                  style: formaText(13, FontWeight.w700, AppColors.textMuted),
                )
              else
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.surfaceHigh,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    selected ? Icons.check_rounded : Icons.add_rounded,
                    size: 20,
                    color: selected
                        ? AppColors.onPrimary
                        : AppColors.textPrimary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
