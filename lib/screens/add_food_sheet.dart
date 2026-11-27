import 'package:flutter/material.dart';
import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../models/nutrition_models.dart';

/// Opens the "Add food" sheet. The database keeps only the day's macro
/// totals, so the user enters grams of protein / carbs / fat and the sheet
/// shows the calories it adds (4 / 4 / 9 per gram).
///
/// [onSave] does the real work (API call); the sheet shows a spinner while it
/// runs, shows the server's error if it fails, and closes only on success.
/// Returns true if something was saved.
Future<bool> showAddFoodSheet(
  BuildContext context, {
  required Future<void> Function(NewFood food) onSave,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddFoodSheet(onSave: onSave),
  );
  return saved ?? false;
}

class _AddFoodSheet extends StatefulWidget {
  final Future<void> Function(NewFood) onSave;
  const _AddFoodSheet({required this.onSave});

  @override
  State<_AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends State<_AddFoodSheet> {
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    super.dispose();
  }

  double _num(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.')) ?? 0;

  NewFood get _food => NewFood(
      proteinG: _num(_protein), carbsG: _num(_carbs), fatG: _num(_fat));

  Future<void> _submit() async {
    if (_saving) return;
    final f = _food;
    final big = f.proteinG > 1000 || f.carbsG > 2000 || f.fatG > 1000;
    if (f.kcal <= 0) {
      setState(() => _error = 'Enter at least one of protein, carbs or fat');
      return;
    }
    if (big) {
      setState(() => _error = 'Those amounts look too large. Check the grams.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(f);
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
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SafeArea(
          top: false,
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
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 18),
                Text('Add food',
                    style:
                        formaText(24, FontWeight.w800, AppColors.textPrimary)),
                const SizedBox(height: 6),
                Text('Enter the grams. Calories are calculated for you.',
                    style: formaText(15, FontWeight.w400, AppColors.textMuted)),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                        child: _SheetField(
                            label: 'PROTEIN (G)',
                            hint: '40',
                            controller: _protein,
                            onChanged: () => setState(() {}))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _SheetField(
                            label: 'CARBS (G)',
                            hint: '60',
                            controller: _carbs,
                            onChanged: () => setState(() {}))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _SheetField(
                            label: 'FAT (G)',
                            hint: '15',
                            controller: _fat,
                            onChanged: () => setState(() {}))),
                  ],
                ),
                const SizedBox(height: 14),
                FormaPanel(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Adds',
                            style: formaText(
                                15, FontWeight.w500, AppColors.textMuted)),
                      ),
                      Text('${_food.kcal} kcal',
                          style: formaText(
                              22, FontWeight.w800, AppColors.primary)),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  FormaErrorBanner(_error!),
                ],
                const SizedBox(height: 18),
                FormaPrimaryButton(
                    label: 'Add food',
                    loading: _saving,
                    onTap: _saving ? null : _submit),
              ],
            ),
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
  final VoidCallback onChanged;
  const _SheetField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.onChanged,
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
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => onChanged(),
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