import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../core/widgets/plan_widgets.dart';
import '../models/about_you_data.dart';
import '../models/nutrition_models.dart';
import '../models/profile_models.dart';
import '../models/progress_models.dart';
import '../models/subscription_models.dart';

/// More > Goals and plan.
///
///  * shows the daily targets the app calculated for the user,
///  * lets them set a target body weight,
///  * lets them change goal / days per week / level / equipment and
///    recalculate (this replaces the workout plan, so it asks first).
///
/// The screen never calls the server itself: [onSaveTarget] and
/// [onRecalculate] do the work and throw [ApiException] on failure.
class GoalsPlanScreen extends StatefulWidget {
  final UserProfile? profile;
  final NutritionGoal goal;
  final Future<void> Function(double? kg) onSaveTarget;
  final Future<void> Function(
    GoalType goal,
    int daysPerWeek,
    ExperienceLevel experience,
    EquipmentAccess equipment,
  )
  onRecalculate;
  final VoidCallback? onBack;

  /// The user's plan and the actions on it. [onUpgrade] opens the Premium
  /// popup (Free plan), [onCancelPremium] goes back to Free (Premium plan).
  final SubscriptionInfo subscription;
  final VoidCallback? onUpgrade;
  final VoidCallback? onCancelPremium;

  const GoalsPlanScreen({
    super.key,
    required this.profile,
    required this.goal,
    required this.onSaveTarget,
    required this.onRecalculate,
    this.onBack,
    this.subscription = const SubscriptionInfo(),
    this.onUpgrade,
    this.onCancelPremium,
  });

  @override
  State<GoalsPlanScreen> createState() => _GoalsPlanScreenState();
}

class _GoalsPlanScreenState extends State<GoalsPlanScreen> {
  late GoalType _goalType;
  late int _days;
  late ExperienceLevel _experience;
  late EquipmentAccess _equipment;
  late final TextEditingController _target;

  bool _savingTarget = false;
  bool _recalculating = false;
  String? _targetError;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _goalType = p?.goal ?? GoalType.buildMuscle;
    _days = p?.daysPerWeek ?? 3;
    _experience = p?.experience ?? ExperienceLevel.beginner;
    _equipment = p?.equipment ?? EquipmentAccess.fullGym;
    final t = p?.targetWeightKg;
    _target = TextEditingController(text: t == null ? '' : _kg(t));
  }

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  String _kg(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  bool get _changed {
    final p = widget.profile;
    if (p == null) return false;
    return _goalType != p.goal ||
        _days != p.daysPerWeek ||
        _experience != p.experience ||
        _equipment != p.equipment;
  }

  Future<void> _saveTarget() async {
    final text = _target.text.trim().replaceAll(',', '.');
    double? kg;
    if (text.isNotEmpty) {
      kg = double.tryParse(text);
      if (kg == null || kg < 20 || kg > 500) {
        setState(() => _targetError = 'Enter a weight between 20 and 500 kg'.tr);
        return;
      }
    }
    setState(() {
      _savingTarget = true;
      _targetError = null;
      _notice = null;
    });
    try {
      await widget.onSaveTarget(kg);
      if (!mounted) return;
      setState(() {
        _savingTarget = false;
        _notice = kg == null
            ? 'Target weight cleared.'.tr
            : 'Target weight saved.'.tr;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _savingTarget = false;
          _targetError = e.message;
        });
      }
    }
  }

  Future<void> _recalculate() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Recalculate your plan?'.tr),
        content: Text(
          'Your daily targets and your weekly workout plan will be rebuilt '
          'from these answers. Exercises you added or changed yourself will '
          'be replaced. Your workout history and meals are kept.'.tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Recalculate'.tr),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() {
      _recalculating = true;
      _error = null;
      _notice = null;
    });
    try {
      await widget.onRecalculate(_goalType, _days, _experience, _equipment);
      if (!mounted) return;
      setState(() {
        _recalculating = false;
        _notice = 'Your plan and daily targets were updated.'.tr;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _recalculating = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final g = widget.goal;

    return FormaScaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Row(
            children: [
              FormaSquareIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: widget.onBack ?? () => Navigator.maybePop(context),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    'Goals and plan'.tr,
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
          const SizedBox(height: 20),

          if (_notice != null) ...[
            _Notice(_notice!),
            const SizedBox(height: 14),
          ],

          // ── Plan ──
          const FormaSectionLabel('Your plan'),
          const SizedBox(height: 10),
          PlanPanel(
            info: widget.subscription,
            onUpgrade: widget.onUpgrade,
            onCancel: widget.onCancelPremium,
          ),
          const SizedBox(height: 22),

          // ── Daily targets ──
          const FormaSectionLabel('Your daily targets'),
          const SizedBox(height: 10),
          FormaPanel(
            child: g.calories == 0
                ? Text(
                    'Targets appear once your profile has loaded.'.tr,
                    style: formaText(15, FontWeight.w400, AppColors.textMuted),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n('${g.calories} kcal', '${g.calories} سعرة'),
                        style: formaText(
                          30,
                          FontWeight.w800,
                          AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n('Protein ${g.proteinG.round()} g · Carbs ${g.carbsG.round()} g · '
                        'Fat ${g.fatG.round()} g · Water ${g.waterL.toStringAsFixed(1)} L', 'بروتين ${g.proteinG.round()} جم · كربوهيدرات ${g.carbsG.round()} جم · دهون ${g.fatG.round()} جم · ماء ${g.waterL.toStringAsFixed(1)} لتر'),
                        style: formaText(
                          14,
                          FontWeight.w500,
                          AppColors.textMuted,
                          h: 1.35,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Calculated from your age, height, weight, activity and goal.'.tr,
                        style: formaText(
                          13,
                          FontWeight.w400,
                          AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 22),

          if (p == null) ...[
            const FormaErrorBanner(
              'Your profile has not loaded yet. Go back and open this page again.',
            ),
          ] else ...[
            // ── Target weight ──
            const FormaSectionLabel('Target weight'),
            const SizedBox(height: 10),
            FormaPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n('Current weight: ${_kg(p.weightKg)} kg', 'الوزن الحالي: ${_kg(p.weightKg)} كجم'),
                    style: formaText(15, FontWeight.w500, AppColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  FormaTextField(
                    label: 'TARGET (KG)',
                    hint: 'Leave empty for no target',
                    controller: _target,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    errorText: _targetError,
                    onChanged: (_) => setState(() => _targetError = null),
                    enabled: !_savingTarget,
                  ),
                  const SizedBox(height: 14),
                  FormaSecondaryButton(
                    label: _savingTarget ? 'Saving...' : 'Save target weight',
                    onTap: _savingTarget ? null : _saveTarget,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // ── Plan settings ──
            const FormaSectionLabel('Training plan'),
            const SizedBox(height: 10),
            FormaPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Label('GOAL'),
                  _Choices<GoalType>(
                    values: GoalType.values,
                    selected: _goalType,
                    label: (v) => v.label,
                    onPick: (v) => setState(() => _goalType = v),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: FormaStepper(
                      label: 'DAYS PER WEEK',
                      value: '$_days',
                      onMinus: _days > 1 ? () => setState(() => _days--) : null,
                      onPlus: _days < 7 ? () => setState(() => _days++) : null,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _Label('EXPERIENCE'),
                  _Choices<ExperienceLevel>(
                    values: ExperienceLevel.values,
                    selected: _experience,
                    label: (v) => v.label,
                    onPick: (v) => setState(() => _experience = v),
                  ),
                  const SizedBox(height: 18),
                  _Label('EQUIPMENT'),
                  _Choices<EquipmentAccess>(
                    values: EquipmentAccess.values,
                    selected: _equipment,
                    label: (v) => v.label,
                    onPick: (v) => setState(() => _equipment = v),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              FormaErrorBanner(_error!),
            ],
            const SizedBox(height: 16),
            FormaPrimaryButton(
              label: 'Recalculate my plan',
              loading: _recalculating,
              onTap: _changed && !_recalculating ? _recalculate : null,
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                _changed
                    ? 'This replaces your current workout plan.'.tr
                    : 'Change something above to recalculate.'.tr,
                style: formaText(13, FontWeight.w400, AppColors.textMuted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: formaText(12, FontWeight.w700, AppColors.textMuted, ls: 1.2),
    ),
  );
}

class _Choices<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onPick;
  const _Choices({
    required this.values,
    required this.selected,
    required this.label,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final v in values)
        FormaPill(
          label: label(v),
          selected: v == selected,
          dense: true,
          unselected: AppColors.surfaceHigh,
          onTap: () => onPick(v),
        ),
    ],
  );
}

class _Notice extends StatelessWidget {
  final String message;
  const _Notice(this.message);

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.primaryGlow,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.primaryBorder),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: AppColors.primary,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: formaText(14, FontWeight.w600, AppColors.textPrimary),
          ),
        ),
      ],
    ),
  );
}
