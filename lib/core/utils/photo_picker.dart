import '../l10n/app_locale.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'meal_photo_limits.dart';
import '../theme/app_colors.dart';
import '../widgets/forma_ui.dart';

/// A meal photo the user picked. It is already shrunk (see [pickMealPhoto]).
class MealPhoto {
  final Uint8List bytes;
  const MealPhoto(this.bytes);
}

/// Asks "Take a photo" or "Choose from gallery", then opens that picker.
/// Returns null when the user cancels or the picker fails (a message is shown
/// for a failure). The photo is shrunk to at most 1280 px and JPEG quality 80.
/// The actual resulting bytes are checked against the server's 3,000,000-byte cap.
Future<MealPhoto?> pickMealPhoto(BuildContext context) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => const _SourceSheet(),
  );
  if (source == null) return null;
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 80,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.length > mealPhotoMaxBytes) {
      messenger?.showSnackBar(
        const SnackBar(
          content: Text(
            'This photo is still too large after compression. Choose a smaller photo and try again.',
          ),
        ),
      );
      return null;
    }
    return MealPhoto(bytes);
  } catch (_) {
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          'Could not open the camera or gallery. '
          'Check that Forma may use it in your phone settings.'.tr,
        ),
      ),
    );
    return null;
  }
}

class _SourceSheet extends StatelessWidget {
  const _SourceSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: SafeArea(
        top: false,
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
              'Add a photo of your meal'.tr,
              style: formaText(20, FontWeight.w800, AppColors.textPrimary),
            ),
            const SizedBox(height: 14),
            FormaPrimaryButton(
              label: 'Take a photo',
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            const SizedBox(height: 10),
            FormaSecondaryButton(
              label: 'Choose from gallery',
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }
}
