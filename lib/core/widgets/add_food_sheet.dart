import 'package:flutter/material.dart';
import '../../models/food_entry.dart';
import '../theme/app_colors.dart';
import 'forma_ui.dart';

/// Opens the "Add food" bottom sheet. Returns null if the user closes it.
/// [initialMeal] pre-selects the meal chip ("Dinner", "Snacks"...).
Future<FoodEntry?> showAddFoodSheet(BuildContext context, {String? initialMeal}) {
  return showModalBottomSheet<FoodEntry>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AddFoodSheet(initialMeal: initialMeal),
  );
}

// ───────────────────────── Add food bottom sheet ─────────────────────────

class AddFoodSheet extends StatefulWidget {
  final String? initialMeal;
  const AddFoodSheet({super.key, this.initialMeal});

  @override
  State<AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends State<AddFoodSheet> {
  static const _meals = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];

  final _name = TextEditingController();
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();

  late int _meal = _initialIndex();

  int _initialIndex() {
    final m = widget.initialMeal;
    if (m == null) return 1;
    final i = _meals.indexWhere((e) => m.startsWith(e));
    return i == -1 ? 1 : i;
  }
  String? _error;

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

  void _submit() {
    final name = _name.text.trim();
    final kcal = int.tryParse(_kcal.text.trim()) ?? 0;
    if (name.isEmpty) {
      setState(() => _error = 'Enter the food name');
      return;
    }
    if (kcal <= 0) {
      setState(() => _error = 'Enter the calories');
      return;
    }
    Navigator.of(context).pop(FoodEntry(
      name: name,
      meal: _meals[_meal],
      kcal: kcal,
      protein: _num(_protein),
      carbs: _num(_carbs),
      fat: _num(_fat),
    ));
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
                          child: Text(_meals[i],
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
                Text(_error!,
                    style: formaText(13, FontWeight.w600,
                        Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 20),
              FormaPrimaryButton(label: 'Add food', onTap: _submit),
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