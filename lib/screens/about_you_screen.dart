import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/validators.dart';
import '../core/widgets/forma_ui.dart';
import '../models/about_you_data.dart';

export '../models/about_you_data.dart';

/// Onboarding step 2 of 3.
class AboutYouScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final ValueChanged<AboutYouData>? onBuildPlan;
  final bool isLoading;
  final String? errorMessage;
  const AboutYouScreen({
    super.key,
    this.onBack,
    this.onBuildPlan,
    this.isLoading = false,
    this.errorMessage,
  });

  @override
  State<AboutYouScreen> createState() => _AboutYouScreenState();
}

class _AboutYouScreenState extends State<AboutYouScreen> {
  final _dob = TextEditingController();
  DateTime? _birth;
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _days = TextEditingController();

  Gender _gender = Gender.male;
  ExperienceLevel _exp = ExperienceLevel.intermediate;
  EquipmentAccess _equip = EquipmentAccess.fullGym;

  String? _dobErr, _heightErr, _weightErr, _daysErr;

  @override
  void dispose() {
    _dob.dispose();
    _height.dispose();
    _weight.dispose();
    _days.dispose();
    super.dispose();
  }

  Future<void> _pickBirth() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(now.year - 24, 1, 1),
      firstDate: DateTime(now.year - 100, 1, 1),
      lastDate: DateTime(now.year - 14, now.month, now.day),
      helpText: 'Date of birth'.tr,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _birth = DateTime(picked.year, picked.month, picked.day);
      _dob.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      _dobErr = null;
    });
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() {
      final a = _birth == null ? null : ageOn(_birth!);
      _dobErr = a == null
          ? 'Choose your date of birth'.tr
          : (a < 14 || a > 100 ? 'Age must be between 14 and 100'.tr : null);
      _heightErr = Validators.numInRange(_height.text, 'height', 100, 250);
      _weightErr = Validators.numInRange(_weight.text, 'weight', 30, 300);
      _daysErr = Validators.intInRange(_days.text, 'days', 1, 7);
    });
    if ([_dobErr, _heightErr, _weightErr, _daysErr].any((e) => e != null)) {
      return;
    }

    double d(TextEditingController c) =>
        double.parse(c.text.trim().replaceAll(',', '.'));

    widget.onBuildPlan?.call(
      AboutYouData(
        gender: _gender,
        birthDate: _birth!,
        heightCm: d(_height),
        weightKg: d(_weight),
        daysPerWeek: int.parse(_days.text.trim()),
        experience: _exp,
        equipment: _equip,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.allow(RegExp(r'[0-9]'))];
    final decimals = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];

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
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'About you'.tr,
                    style: formaText(
                      36,
                      FontWeight.w800,
                      AppColors.textPrimary,
                      ls: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Used to estimate your calories and macros.'.tr,
                    style: formaText(16, FontWeight.w400, AppColors.textMuted),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: FormaPill(
                          label: 'Male',
                          selected: _gender == Gender.male,
                          unselected: AppColors.surfaceHigh,
                          height: 52,
                          onTap: () => setState(() => _gender = Gender.male),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FormaPill(
                          label: 'Female',
                          selected: _gender == Gender.female,
                          unselected: AppColors.surfaceHigh,
                          height: 52,
                          onTap: () => setState(() => _gender = Gender.female),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: _pickBirth,
                          child: AbsorbPointer(
                            child: FormaTextField(
                              label: 'DATE OF BIRTH',
                              hint: '2002-05-14',
                              controller: _dob,
                              errorText: _dobErr,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FormaTextField(
                          label: 'HEIGHT (CM)',
                          hint: '178',
                          controller: _height,
                          errorText: _heightErr,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: decimals,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() => _heightErr = null),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: FormaTextField(
                          label: 'WEIGHT (KG)',
                          hint: '78',
                          controller: _weight,
                          errorText: _weightErr,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: decimals,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() => _weightErr = null),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FormaTextField(
                          label: 'DAYS PER WEEK',
                          hint: '4',
                          controller: _days,
                          errorText: _daysErr,
                          keyboardType: TextInputType.number,
                          inputFormatters: digits,
                          textInputAction: TextInputAction.done,
                          onChanged: (_) => setState(() => _daysErr = null),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const _Label('EXPERIENCE'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final e in ExperienceLevel.values)
                        FormaPill(
                          label: e.label,
                          selected: e == _exp,
                          onTap: () => setState(() => _exp = e),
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
                      for (final e in EquipmentAccess.values)
                        FormaPill(
                          label: e.label,
                          selected: e == _equip,
                          onTap: () => setState(() => _equip = e),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (widget.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: FormaErrorBanner(widget.errorMessage!),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: FormaPrimaryButton(
              label: 'Build my plan',
              loading: widget.isLoading,
              onTap: _submit,
            ),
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
  Widget build(BuildContext context) => Text(
    text,
    style: formaText(13, FontWeight.w700, AppColors.textMuted, ls: 1.2),
  );
}
