import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/network/api_exception.dart';
import '../core/utils/photo_picker.dart';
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
///
/// [onEstimate] (optional) turns on "Describe your meal": the AI estimates
/// the grams and fills the three fields. The user can still edit them, and
/// nothing is saved until they tap "Add food".
///
/// Premium: the image icon next to the description adds a photo of the meal.
/// [onRequirePremium] is called when the icon is tapped; it returns true when
/// the user is Premium (or just became Premium) and false after showing the
/// subscription popup to a Free user who said no. [onEstimatePhoto] does the
/// photo request. Both null = no photo button.
Future<bool> showAddFoodSheet(
  BuildContext context, {
  required Future<void> Function(NewFood food) onSave,
  Future<MealEstimate> Function(String description)? onEstimate,
  Future<MealEstimate> Function(String imageBase64, String description)?
  onEstimatePhoto,
  Future<bool> Function()? onRequirePremium,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddFoodSheet(
      onSave: onSave,
      onEstimate: onEstimate,
      onEstimatePhoto: onEstimatePhoto,
      onRequirePremium: onRequirePremium,
    ),
  );
  return saved ?? false;
}

class _AddFoodSheet extends StatefulWidget {
  final Future<void> Function(NewFood) onSave;
  final Future<MealEstimate> Function(String)? onEstimate;
  final Future<MealEstimate> Function(String, String)? onEstimatePhoto;
  final Future<bool> Function()? onRequirePremium;
  const _AddFoodSheet({
    required this.onSave,
    this.onEstimate,
    this.onEstimatePhoto,
    this.onRequirePremium,
  });

  @override
  State<_AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends State<_AddFoodSheet> {
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  final _describe = TextEditingController();
  String? _error;
  bool _saving = false;
  bool _estimating = false;
  MealEstimate? _estimate;
  MealPhoto? _photo;

  bool get _canPhoto =>
      widget.onEstimatePhoto != null && widget.onRequirePremium != null;

  @override
  void dispose() {
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    _describe.dispose();
    super.dispose();
  }

  /// 40 -> "40", 12.5 -> "12.5"
  String _g(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  /// The image icon. A Free user sees the subscription popup first; once
  /// Premium, the camera / gallery opens and the photo is shown in the sheet.
  Future<void> _pickPhoto() async {
    final gate = widget.onRequirePremium;
    if (gate == null || _estimating || _saving) return;
    if (!await gate() || !mounted) return;
    final photo = await pickMealPhoto(context);
    if (photo == null || !mounted) return;
    setState(() {
      _photo = photo;
      _error = null;
    });
  }

  Future<void> _runEstimate() async {
    final text = _describe.text.trim();
    final photo = _photo;
    final askText = widget.onEstimate;
    final askPhoto = widget.onEstimatePhoto;
    if (_estimating || _saving) return;
    if (photo == null && (askText == null || text.length < 3)) {
      setState(
        () =>
            _error = 'Describe the meal first, for example "2 eggs and toast".'.tr,
      );
      return;
    }
    setState(() {
      _estimating = true;
      _error = null;
    });
    try {
      final MealEstimate e;
      if (photo != null && askPhoto != null) {
        e = await askPhoto(photo.base64, text);
      } else {
        e = await askText!(text);
      }
      if (!mounted) return;
      setState(() {
        _estimating = false;
        _estimate = e;
        _protein.text = _g(e.proteinG);
        _carbs.text = _g(e.carbsG);
        _fat.text = _g(e.fatG);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _estimating = false;
        _error = e.message;
      });
      // The server says this account is not Premium (plan changed elsewhere):
      // drop the photo and show the subscription popup.
      if (e.statusCode == 402 || e.statusCode == 403) {
        setState(() => _photo = null);
        await widget.onRequirePremium?.call();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _estimating = false;
          _error = 'Could not estimate that meal. Enter the grams yourself.'.tr;
        });
      }
    }
  }

  double _num(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.')) ?? 0;

  NewFood get _food =>
      NewFood(proteinG: _num(_protein), carbsG: _num(_carbs), fatG: _num(_fat));

  Future<void> _submit() async {
    if (_saving) return;
    final f = _food;
    final big = f.proteinG > 1000 || f.carbsG > 2000 || f.fatG > 1000;
    if (f.kcal <= 0) {
      setState(() => _error = 'Enter at least one of protein, carbs or fat'.tr);
      return;
    }
    if (big) {
      setState(() => _error = 'Those amounts look too large. Check the grams.'.tr);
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
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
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
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Add food'.tr,
                  style: formaText(24, FontWeight.w800, AppColors.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter the grams. Calories are calculated for you.'.tr,
                  style: formaText(15, FontWeight.w400, AppColors.textMuted),
                ),
                const SizedBox(height: 18),
                if (widget.onEstimate != null) ...[
                  Text(
                    'DESCRIBE YOUR MEAL (OPTIONAL)'.tr,
                    style: formaText(
                      12,
                      FontWeight.w700,
                      AppColors.textMuted,
                      ls: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: EdgeInsets.only(
                      left: 16,
                      right: _canPhoto ? 6 : 16,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _describe,
                            maxLength: 300,
                            minLines: 1,
                            maxLines: 3,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _runEstimate(),
                            style: formaText(
                              16,
                              FontWeight.w500,
                              AppColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: '2 eggs, 2 slices of toast, a banana'.tr,
                              hintStyle: formaText(
                                16,
                                FontWeight.w400,
                                AppColors.textMuted,
                              ),
                              border: InputBorder.none,
                              counterText: '',
                            ),
                          ),
                        ),
                        if (_canPhoto)
                          IconButton(
                            tooltip: 'Add a photo of your meal'.tr,
                            onPressed: _estimating || _saving
                                ? null
                                : _pickPhoto,
                            icon: const Icon(
                              Icons.add_photo_alternate_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_photo != null) ...[
                    const SizedBox(height: 10),
                    _PhotoPreview(
                      photo: _photo!,
                      onRemove: _estimating
                          ? null
                          : () => setState(() => _photo = null),
                    ),
                  ],
                  const SizedBox(height: 10),
                  FormaSecondaryButton(
                    label: _estimating
                        ? 'Estimating...'
                        : (_photo != null
                              ? 'Estimate from photo'.tr
                              : 'Estimate with AI'.tr),
                    onTap: _estimating || _saving ? null : _runEstimate,
                  ),
                  if (_estimate != null) ...[
                    const SizedBox(height: 12),
                    _EstimateNote(estimate: _estimate!),
                  ],
                  const SizedBox(height: 18),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _SheetField(
                        label: 'PROTEIN (G)'.tr,
                        hint: '40',
                        controller: _protein,
                        onChanged: () => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SheetField(
                        label: 'CARBS (G)'.tr,
                        hint: '60',
                        controller: _carbs,
                        onChanged: () => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SheetField(
                        label: 'FAT (G)'.tr,
                        hint: '15',
                        controller: _fat,
                        onChanged: () => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FormaPanel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Adds'.tr,
                          style: formaText(
                            15,
                            FontWeight.w500,
                            AppColors.textMuted,
                          ),
                        ),
                      ),
                      Text(
                        l10n('${_food.kcal} kcal', '${_food.kcal} سعرة'),
                        style: formaText(
                          22,
                          FontWeight.w800,
                          AppColors.primary,
                        ),
                      ),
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
                  onTap: _saving ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The chosen meal photo with a button to remove it.
class _PhotoPreview extends StatelessWidget {
  final MealPhoto photo;
  final VoidCallback? onRemove;
  const _PhotoPreview({required this.photo, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(
            photo.bytes,
            width: double.infinity,
            height: 150,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Material(
            color: Colors.black54,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(Icons.close_rounded, size: 18, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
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
        Text(
          label,
          style: formaText(12, FontWeight.w700, AppColors.textMuted, ls: 1.2),
        ),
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

/// "AI estimate" reminder under the description: what it assumed and how sure it is.
class _EstimateNote extends StatelessWidget {
  final MealEstimate estimate;
  const _EstimateNote({required this.estimate});

  @override
  Widget build(BuildContext context) {
    final color = estimate.isLowConfidence
        ? AppColors.warning
        : AppColors.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 16, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n('${estimate.name} · about ${estimate.kcal} kcal · '
                  '${estimate.confidence} confidence', '${estimate.name} · حوالي ${estimate.kcal} سعرة · ثقة ${estimate.confidence.tr}'),
                  style: formaText(14, FontWeight.w700, AppColors.textPrimary),
                ),
              ),
            ],
          ),
          if (estimate.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              estimate.note,
              style: formaText(13, FontWeight.w400, AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'This is an estimate. Check the grams below, then tap Add food.'.tr,
            style: formaText(13, FontWeight.w500, color),
          ),
        ],
      ),
    );
  }
}
