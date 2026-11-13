import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

class ExerciseAlternative {
  final String name;
  final String equipment;
  final String note;
  final String match;
  const ExerciseAlternative(this.name, this.equipment, this.note, this.match);
}

/// swap the current exercise for an alternative.
class SwapExerciseScreen extends StatefulWidget {
  final String replacing;
  final List<String> reasons;
  final List<ExerciseAlternative> alternatives;
  final VoidCallback? onBack;
  final ValueChanged<ExerciseAlternative>? onConfirm;
  final ValueChanged<String>? onReasonChanged;

  const SwapExerciseScreen({
    super.key,
    this.replacing = 'Bench Press',
    this.reasons = const ['Bench is taken', 'No barbell', 'Injury'],
    this.alternatives = const [
      ExerciseAlternative('Dumbbell Press', 'Dumbbells',
          'Closest movement. Try 3 x 10.', '94% match'),
      ExerciseAlternative('Machine Chest Press', 'Machine',
          'Stable and easy to load.', '88% match'),
      ExerciseAlternative('Push-ups', 'Bodyweight',
          'Add a pause for more difficulty.', '75% match'),
    ],
    this.onBack,
    this.onConfirm,
    this.onReasonChanged,
  });

  @override
  State<SwapExerciseScreen> createState() => _SwapExerciseScreenState();
}

class _SwapExerciseScreenState extends State<SwapExerciseScreen> {
  int _reason = 0;
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final chosen = widget.alternatives[_selected];

    return FormaScaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                FormaSquareIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: widget.onBack ?? () => Navigator.maybePop(context),
                ),
                Text('Swap exercise',
                    style: formaText(16, FontWeight.w400, AppColors.textMuted)),
              ],
            ),
            const SizedBox(height: 26),
            Text('Replace ${widget.replacing}',
                style: formaText(34, FontWeight.w800, AppColors.textPrimary,
                    ls: -0.5)),
            const SizedBox(height: 6),
            Text('Same muscle group, different equipment.',
                style: formaText(17, FontWeight.w400, AppColors.textMuted)),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < widget.reasons.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    _Pill(
                      label: widget.reasons[i],
                      selected: i == _reason,
                      onTap: () {
                        setState(() => _reason = i);
                        widget.onReasonChanged?.call(widget.reasons[i]);
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: widget.alternatives.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (_, i) => _AlternativeCard(
                  alt: widget.alternatives[i],
                  selected: i == _selected,
                  onTap: () => setState(() => _selected = i),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FormaPrimaryButton(
              label: 'Use ${chosen.name}',
              onTap: () => widget.onConfirm?.call(chosen),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Pill(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceHigh,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 17),
          child: Text(label,
              style: formaText(
                  16,
                  FontWeight.w800,
                  selected ? AppColors.onPrimary : AppColors.textPrimary)),
        ),
      ),
    );
  }
}

class _AlternativeCard extends StatelessWidget {
  final ExerciseAlternative alt;
  final bool selected;
  final VoidCallback onTap;
  const _AlternativeCard(
      {required this.alt, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: FormaPanel(
          highlighted: selected,
          padding: const EdgeInsets.fromLTRB(20, 18, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(alt.name,
                            style: formaText(
                                20, FontWeight.w800, AppColors.textPrimary)),
                        const SizedBox(height: 2),
                        Text(alt.equipment,
                            style: formaText(
                                16, FontWeight.w400, AppColors.textMuted)),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color:
                          selected ? AppColors.primary : AppColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(alt.match,
                        style: formaText(
                            15,
                            FontWeight.w800,
                            selected
                                ? AppColors.onPrimary
                                : AppColors.textPrimary)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(alt.note,
                  style: formaText(16, FontWeight.w400, AppColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}
