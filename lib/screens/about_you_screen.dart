import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/forma_ui.dart';

class AboutYouData {
  final bool isMale;
  final String age;
  final String heightCm;
  final String weightKg;
  final String daysPerWeek;
  final String experience;
  final String equipment;
  const AboutYouData({
    required this.isMale,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.daysPerWeek,
    required this.experience,
    required this.equipment,
  });
}

/// Design page 6: onboarding step 2 of 3.
class AboutYouScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final ValueChanged<AboutYouData>? onBuildPlan;
  const AboutYouScreen({super.key, this.onBack, this.onBuildPlan});

  @override
  State<AboutYouScreen> createState() => _AboutYouScreenState();
}

class _AboutYouScreenState extends State<AboutYouScreen> {
  static const _experience = ['Beginner', 'Intermediate', 'Advanced'];
  static const _equipment = ['Full gym', 'Dumbbells', 'Bodyweight'];

  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _days = TextEditingController();

  bool _male = true;
  int _exp = 1;
  int _equip = 0;

  @override
  void dispose() {
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _days.dispose();
    super.dispose();
  }

  void _submit() {
    widget.onBuildPlan?.call(AboutYouData(
      isMale: _male,
      age: _age.text.trim(),
      heightCm: _height.text.trim(),
      weightKg: _weight.text.trim(),
      daysPerWeek: _days.text.trim(),
      experience: _experience[_exp],
      equipment: _equipment[_equip],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: FormaStepHeader(step: 2, onBack: widget.onBack),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About you',
                      style: formaText(36, FontWeight.w800, AppColors.textPrimary,
                          ls: -0.5)),
                  const SizedBox(height: 6),
                  Text('Used to estimate your calories and macros.',
                      style: formaText(16, FontWeight.w400, AppColors.textMuted)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: FormaChip(
                          label: 'Male',
                          selected: _male,
                          unselectedColor: AppColors.surfaceHigh,
                          height: 52,
                          onTap: () => setState(() => _male = true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FormaChip(
                          label: 'Female',
                          selected: !_male,
                          unselectedColor: AppColors.surfaceHigh,
                          height: 52,
                          onTap: () => setState(() => _male = false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                          child: _Field(label: 'AGE', hint: '24', controller: _age)),
                      const SizedBox(width: 16),
                      Expanded(
                          child: _Field(
                              label: 'HEIGHT (CM)', hint: '178', controller: _height)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                          child: _Field(
                              label: 'WEIGHT (KG)', hint: '78', controller: _weight)),
                      const SizedBox(width: 16),
                      Expanded(
                          child: _Field(
                              label: 'DAYS PER WEEK', hint: '4', controller: _days)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const _Label('EXPERIENCE'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (var i = 0; i < _experience.length; i++)
                        FormaChip(
                          label: _experience[i],
                          selected: i == _exp,
                          onTap: () => setState(() => _exp = i),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const _Label('EQUIPMENT'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (var i = 0; i < _equipment.length; i++)
                        FormaChip(
                          label: _equipment[i],
                          selected: i == _equip,
                          onTap: () => setState(() => _equip = i),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: FormaPrimaryButton(label: 'Build my plan', onTap: _submit),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
      style: formaText(13, FontWeight.w700, AppColors.textMuted, ls: 1.2));
}

class _Field extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  const _Field({required this.label, required this.hint, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Label(label),
        const SizedBox(height: 10),
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            gradient: AppTheme.panelGradient,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: formaText(17, FontWeight.w500, AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: formaText(17, FontWeight.w400, AppColors.textMuted),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }
}
