import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../models/app_update_models.dart';
import '../state/app_update_controller.dart';

/// Shows the update dialog for [controller]'s current result.
///  * optional  -> "Later" and "Update"; tapping outside or Back also means Later
///  * mandatory -> only "Update now"; Back and outside taps do nothing
Future<void> showAppUpdateDialog(
  BuildContext context,
  AppUpdateController controller,
) async {
  final info = controller.info;
  if (info == null || controller.status == UpdateStatus.upToDate) return;
  final mandatory = controller.status == UpdateStatus.mandatory;
  await showDialog<void>(
    context: context,
    barrierDismissible: !mandatory,
    builder: (_) => PopScope(
      canPop: !mandatory,
      child: _UpdateDialog(controller: controller, mandatory: mandatory),
    ),
  );
  // Closed without updating: remember "Later" for this version (optional only).
  if (!mandatory) await controller.dismiss();
}

class _UpdateDialog extends StatefulWidget {
  final AppUpdateController controller;
  final bool mandatory;
  const _UpdateDialog({required this.controller, required this.mandatory});

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _working = false;
  String? _error;
  String? _installed;

  @override
  void initState() {
    super.initState();
    widget.controller
        .currentVersion()
        .then((v) {
          if (mounted) setState(() => _installed = v);
        })
        .catchError((_) {});
  }

  Future<void> _download() async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
    });
    final problem = await widget.controller.download();
    if (!mounted) return;
    setState(() {
      _working = false;
      _error = problem;
    });
    // A required update stays on screen; an optional one closes once started.
    if (problem == null && !widget.mandatory) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.controller.info!;
    return AlertDialog(
      title: Text(widget.mandatory ? 'Update required' : 'Update available'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.mandatory
                  ? 'This version of Forma is no longer supported. Please update to keep syncing your workouts and meals.'
                  : 'A newer version of Forma is ready.',
              style: formaText(
                15,
                FontWeight.w400,
                AppColors.textPrimary,
                h: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _installed == null
                  ? 'New version: ${info.latestVersion}'
                  : 'You have $_installed · New version: ${info.latestVersion}',
              style: formaText(13, FontWeight.w600, AppColors.textMuted),
            ),
            if (info.notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'What is new',
                style: formaText(13, FontWeight.w800, AppColors.primary),
              ),
              const SizedBox(height: 4),
              Text(
                info.notes,
                style: formaText(
                  14,
                  FontWeight.w400,
                  AppColors.textMuted,
                  h: 1.4,
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              FormaErrorBanner(_error!),
            ],
          ],
        ),
      ),
      actions: [
        if (!widget.mandatory)
          TextButton(
            onPressed: _working ? null : () => Navigator.of(context).pop(),
            child: const Text('Later'),
          ),
        TextButton(
          onPressed: _working ? null : _download,
          child: _working
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                )
              : Text(
                  widget.mandatory ? 'Update now' : 'Update',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      ],
    );
  }
}
