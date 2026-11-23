import 'package:flutter/material.dart';
import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../models/nutrition_models.dart';

/// Opens the "Add food" sheet. [onSave] does the real work (API call); the
/// sheet shows a spinner while it runs, shows the server's error if it fails,
/// and only closes when it succeeded. Returns true if a food was saved.
Future<bool> showAddFoodSheet(
  BuildContext context, {
  required Future<void> Function(NewFood food) onSave,
  MealType initialMeal = MealType.lunch,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddFoodSheet(onSave: onSave, initialMeal: initialMeal),
  );
  return saved ?? false;
}


class _AddFoodSheet extends StatefulWidget {
  final Future<void> Function(NewFood) onSave;
  final MealType initialMeal;
  const _AddFoodSheet({required this.onSave, required this.initialMeal});

  @override
  State<_AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends State<_AddFoodSheet> {
  static const _meals = MealType.values;

  final _name = TextEditingController();
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();

  late int _meal = MealType.values.indexOf(widget.initialMeal);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _kcal.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    super.dispose();
  }

  double _num(TextEditingController c) =>
      double.tryParse(c.text.trim()) ?? 0;

  Future<void> _submit() async {
    if (_saving) return;
    final name = _name.text.trim();
    final kcal = int.tryParse(_kcal.text.trim()) ?? 0;
    if (name.isEmpty) {
      setState(() => _error = 'Enter the food name');
      return;
    }
    if (kcal <= 0 || kcal > 10000) {
      setState(() => _error = 'Enter the calories (1 - 10000)');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(NewFood(
        name: name,
        meal: _meals[_meal],
        kcal: kcal,
        proteinG: _num(_protein),
        carbsG: _num(_carbs),
        fatG: _num(_fat),
      ));
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
              Text('Add food',
                  style: formaText(24, FontWeight.w800, AppColors.textPrimary)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _meals.length; i++)
                    Material(
                      color: i == _meal
                          ? AppColors.primary
                          : AppColors.surfaceHigh,
                      shape: const StadiumBorder(),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => setState(() => _meal = i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          child: Text(_meals[i].label,
                              style: formaText(
                                  14,
                                  FontWeight.w800,
                                  i == _meal
                                      ? AppColors.onPrimary
                                      : AppColors.textPrimary)),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              _SheetField(
                  label: 'FOOD NAME',
                  hint: 'e.g. Chicken and rice',
                  controller: _name,
                  numeric: false),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                      child: _SheetField(
                          label: 'CALORIES (KCAL)',
                          hint: '450',
                          controller: _kcal)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _SheetField(
                          label: 'PROTEIN (G)',
                          hint: '35',
                          controller: _protein)),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                      child: _SheetField(
                          label: 'CARBS (G)', hint: '50', controller: _carbs)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _SheetField(
                          label: 'FAT (G)', hint: '12', controller: _fat)),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                FormaErrorBanner(_error!),
              ],
              const SizedBox(height: 20),
              FormaPrimaryButton(label: 'Add food', loading: _saving, onTap: _saving ? null : _submit),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool numeric;
  const _SheetField({
    required this.label,
    required this.hint,
    required this.controller,
    this.numeric = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: formaText(12, FontWeight.w700, AppColors.textMuted, ls: 1.2)),
        const SizedBox(height: 8),
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: TextField(
            controller: controller,
            keyboardType: numeric
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.text,
            textCapitalization:
                numeric ? TextCapitalization.none : TextCapitalization.sentences,
            style: formaText(16, FontWeight.w500, AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: formaText(16, FontWeight.w400, AppColors.textMuted),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }
}