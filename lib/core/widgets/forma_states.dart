import '../l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../../state/load_state.dart';
import '../config/feature_flags.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'forma_ui.dart';

// Shared "what does this screen look like when ..." pieces, in the same style
// as forma_ui.dart: empty, error with Retry, not-available-yet, preview banner,
// sub-page header, responsive width and a multi-line text field.

/// Header of a pushed page: back button, centred title, optional trailing
/// widget. Same layout as the Gym Crew page.
class FormaSubHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;
  const FormaSubHeader({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          FormaSquareIconButton(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: onBack ?? () => Navigator.maybePop(context),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                title.tr,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: formaText(20, FontWeight.w800, AppColors.textPrimary),
              ),
            ),
          ),
          SizedBox(width: 48, child: trailing),
        ],
      ),
    );
  }
}

/// Centres page content and stops it stretching across a tablet or a phone in
/// landscape: on a phone it changes nothing.
class FormaMaxWidth extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const FormaMaxWidth({super.key, required this.child, this.maxWidth = 640});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// "Nothing here yet" with an optional action. Scrolls, so it never overflows
/// on a small screen, with a large font or with the keyboard open.
class FormaEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  const FormaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceHigh,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primary, size: 30),
              ),
              const SizedBox(height: 18),
              Text(
                title.tr,
                textAlign: TextAlign.center,
                style: formaText(20, FontWeight.w800, AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                message.tr,
                textAlign: TextAlign.center,
                style: formaText(
                  15,
                  FontWeight.w400,
                  AppColors.textMuted,
                  h: 1.4,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 22),
                FormaPrimaryButton(label: actionLabel!.tr, onTap: onAction),
              ],
              if (secondaryLabel != null && onSecondary != null) ...[
                const SizedBox(height: 10),
                FormaSecondaryButton(
                  label: secondaryLabel!.tr,
                  onTap: onSecondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A full-area "could not load" with Retry (for a page with nothing to show yet).
class FormaErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const FormaErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) => FormaEmptyState(
    icon: Icons.cloud_off_rounded,
    title: 'Could not load this'.tr,
    message: message,
    actionLabel: 'Try again'.tr,
    onAction: onRetry,
  );
}

/// Shown above data that comes from a MOCK repository (debug / demo builds
/// only). Never visible in a release build.
class FormaPreviewBanner extends StatelessWidget {
  final bool visible;
  const FormaPreviewBanner({super.key, required this.visible});

  @override
  Widget build(BuildContext context) {
    if (!visible || !FeatureFlags.useMockBackend) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.science_outlined,
            size: 18,
            color: AppColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Preview data. This feature is not connected to the server yet.'.tr,
              style: formaText(13, FontWeight.w600, AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small coloured status tag ("Open", "Pending"...).
class FormaStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  const FormaStatusPill({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withValues(alpha: 0.5)),
    ),
    child: Text(
      label.tr.toUpperCase(),
      style: formaText(11, FontWeight.w800, color, ls: 0.8),
    ),
  );
}

/// Small paid-plan tag for a feature only the paid plan has. Use it next to a
/// control a Free user can see but cannot use, so the difference is obvious.
class FormaLockedTag extends StatelessWidget {
  final String label;
  const FormaLockedTag({super.key, required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.primaryGlow,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.primaryBorder),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.lock_rounded, size: 11, color: AppColors.primary),
        const SizedBox(width: 4),
        Text(
          label.tr.toUpperCase(),
          style: formaText(10, FontWeight.w800, AppColors.primary, ls: 0.8),
        ),
      ],
    ),
  );
}

/// The standard way to draw a [LoadState]: spinner on the first load, a full
/// error with Retry when there is nothing to show, "coming soon" when the
/// server has no endpoint yet, an empty state, and otherwise the content. A
/// failed RELOAD keeps the old content and adds a retry banner above it.
/// Place it inside an Expanded (it fills the space it is given).
class FormaLoadStateView<T> extends StatelessWidget {
  final LoadState<T> state;
  final Widget Function(BuildContext context, T data) builder;
  final VoidCallback onRetry;

  /// Name of the feature for the "not available yet" text ("Support chat").
  final String featureName;
  final bool Function(T data)? isEmpty;
  final Widget Function()? emptyBuilder;
  const FormaLoadStateView({
    super.key,
    required this.state,
    required this.builder,
    required this.onRetry,
    required this.featureName,
    this.isEmpty,
    this.emptyBuilder,
  });

  @override
  Widget build(BuildContext context) {
    if (state.unavailable) {
      return FormaEmptyState(
        icon: Icons.construction_rounded,
        title: l10n('$featureName is coming soon', '${featureName.tr} قادم قريبًا'),
        message:
            'This part of Forma is not ready on the server yet. '
            'Please check again after the next update.'.tr,
      );
    }
    final data = state.data;
    if (data == null) {
      if (state.hasError) {
        return FormaErrorState(
          message: state.error ?? 'Something went wrong. Please try again.'.tr,
          onRetry: onRetry,
        );
      }
      return const FormaLoading(label: 'Loading...');
    }
    if (isEmpty != null && isEmpty!(data) && !state.hasError) {
      return emptyBuilder?.call() ??
          FormaEmptyState(
            icon: Icons.inbox_rounded,
            title: 'Nothing here yet'.tr,
            message: 'When there is something to show, it will appear here.'.tr,
          );
    }
    return Column(
      children: [
        if (state.hasError)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: FormaRetryBanner(
              message: state.error ?? 'Could not refresh.',
              onRetry: onRetry,
            ),
          ),
        if (state.loading)
          const LinearProgressIndicator(
            minHeight: 2,
            color: AppColors.primary,
            backgroundColor: Colors.transparent,
          ),
        Expanded(child: builder(context, data)),
      ],
    );
  }
}

/// A multi-line input in the Forma style (FormaTextField is single-line).
class FormaMultilineField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final String? errorText;
  final int maxLength;
  final int minLines;
  final int maxLines;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  const FormaMultilineField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.errorText,
    this.maxLength = 2000,
    this.minLines = 4,
    this.maxLines = 8,
    this.enabled = true,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.tr,
          style: formaText(13, FontWeight.w700, AppColors.textMuted, ls: 1.2),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
          decoration: BoxDecoration(
            gradient: AppTheme.panelGradient,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: hasError ? AppColors.danger : AppColors.border,
            ),
          ),
          child: TextField(
            controller: controller,
            enabled: enabled,
            minLines: minLines,
            maxLines: maxLines,
            maxLength: maxLength,
            onChanged: onChanged,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: formaText(
              16,
              FontWeight.w500,
              AppColors.textPrimary,
              h: 1.35,
            ),
            decoration: InputDecoration(
              hintText: hint.tr,
              hintStyle: formaText(16, FontWeight.w400, AppColors.textMuted),
              border: InputBorder.none,
              counterStyle: formaText(12, FontWeight.w400, AppColors.textMuted),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Text(
              errorText!.tr,
              style: formaText(13, FontWeight.w600, AppColors.danger),
            ),
          ),
        ],
      ],
    );
  }
}

/// Bottom-sheet frame used by the new sheets (same look as the Pro access sheet):
/// rounded top, handle, keyboard-aware padding, scrolls when it does not fit.
class FormaSheet extends StatelessWidget {
  final Widget child;
  const FormaSheet({super.key, required this.child});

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
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
