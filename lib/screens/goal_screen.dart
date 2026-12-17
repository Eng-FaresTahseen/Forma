import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../models/progress_models.dart';

class GoalData {
  final String title;
  final String subtitle;
  final String letter;
  final GoalType type;
  const GoalData(this.title, this.subtitle, this.letter, this.type);
}

class GoalScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final ValueChanged<GoalData>? onContinue;

  const GoalScreen({super.key, this.onBack, this.onContinue});

  @override
  State<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> {
  int _selected = 0;

  List<GoalData> get _goals => [
    GoalData(
      'Build muscle'.tr,
      'Hypertrophy focused plan'.tr,
      'B',
      GoalType.buildMuscle,
    ),
    GoalData('Lose fat'.tr, 'Calorie deficit and cardio'.tr, 'L', GoalType.loseFat),
    GoalData('Get stronger'.tr, 'Heavy compound lifts'.tr, 'G', GoalType.getStronger),
    GoalData('Stay active'.tr, 'Balanced routine'.tr, 'S', GoalType.stayActive),
  ];

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: FormaStepHeader(step: 1, onBack: widget.onBack),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What is your main goal?'.tr,
                    style: formaText(
                      36,
                      FontWeight.w800,
                      AppColors.textPrimary,
                      ls: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'We will tailor your plan and calories to it.'.tr,
                    style: formaText(16, FontWeight.w400, AppColors.textMuted),
                  ),
                  const SizedBox(height: 24),
                  for (var i = 0; i < _goals.length; i++) ...[
                    _GoalCard(
                      goal: _goals[i],
                      selected: i == _selected,
                      onTap: () => setState(() => _selected = i),
                    ),
                    if (i != _goals.length - 1) const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: FormaPrimaryButton(
              label: 'Continue',
              onTap: () => widget.onContinue?.call(_goals[_selected]),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final GoalData goal;
  final bool selected;
  final VoidCallback onTap;

  const _GoalCard({
    required this.goal,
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.surfaceHigh,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  goal.letter,
                  style: formaText(
                    20,
                    FontWeight.w800,
                    selected ? AppColors.onPrimary : AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: formaText(
                        20,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      goal.subtitle,
                      style: formaText(
                        15,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
