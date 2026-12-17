
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'background_motion.dart';
import 'forma_ribbon_background.dart';
import 'shafeq_avatar.dart';

TextStyle formaText(
  double size,
  FontWeight w,
  Color c, {
  double? ls,
  double? h,
}) => TextStyle(
  fontSize: size,
  fontWeight: w,
  color: c,
  letterSpacing: ls,
  height: h,
);

class FormaScaffold extends StatelessWidget {
  final Widget body;
  final Widget? bottom;

  /// Strength of the animated ribbons (0 to 1).
  /// Null uses [defaultRibbons].
  final double? ribbons;

  /// Used by pages that do not choose their own strength.
  static const defaultRibbons = 0.5;

  const FormaScaffold({
    super.key,
    required this.body,
    this.bottom,
    this.ribbons,
  });

  @override
  Widget build(BuildContext context) {
    final content = SafeArea(
      child: Column(
        children: [
          Expanded(child: body),
          if (bottom != null) bottom!,
        ],
      ),
    );

    return Scaffold(
      body: ValueListenableBuilder<bool>(
        valueListenable: BackgroundMotion.enabled,
        builder: (context, animated, _) => FormaRibbonBackground(
          intensity: ribbons ?? defaultRibbons,
          animated: animated,
          child: content,
        ),
      ),
    );
  }
}

class FormaPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final bool highlighted;
  final double radius;

  const FormaPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.highlighted = false,
  }) : radius = 24;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: highlighted
              ? AppColors.primaryBorder
              : AppColors.border,
        ),
        gradient: highlighted
            ? AppTheme.panelHighlightGradient
            : AppTheme.panelGradient,
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class FormaSquareIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const FormaSquareIconButton({
    super.key,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceHigh,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(
            icon,
            color: AppColors.textPrimary,
            size: 20,
          ),
        ),
      ),
    );
  }
}

class FormaPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  /// Shows a spinner and ignores taps while loading.
  final bool loading;

  const FormaPrimaryButton({
    super.key,
    required this.label,
    this.onTap,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null && !loading;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          if (!disabled)
            const BoxShadow(
              color: AppColors.primaryGlow,
              blurRadius: 20,
              offset: Offset(0, 6),
            ),
        ],
      ),
      child: Material(
        color: disabled
            ? AppColors.primary.withValues(alpha: 0.45)
            : AppColors.primary,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: loading ? null : onTap,
          child: SizedBox(
            height: 58,
            width: double.infinity,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppColors.onPrimary,
                      ),
                    )
                  : Text(
                      label.tr,
                      style: formaText(
                        17,
                        FontWeight.w800,
                        AppColors.onPrimary,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class FormaSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const FormaSecondaryButton({
    super.key,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: SizedBox(
          height: 52,
          width: double.infinity,
          child: Center(
            child: Text(
              label.tr,
              style: formaText(
                15,
                FontWeight.w700,
                AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FormaProgressBar extends StatelessWidget {
  final double value;

  const FormaProgressBar(this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: 6,
        backgroundColor: AppColors.track,
        valueColor: const AlwaysStoppedAnimation(
          AppColors.primary,
        ),
      ),
    );
  }
}

/// Bottom navigation: Home, Workouts, Shafeq, Progress, More.
class FormaBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const FormaBottomNav({
    super.key,
    required this.currentIndex,
    this.onTap,
  });

  static const homeIndex = 0;
  static const workoutsIndex = 1;
  static const coachIndex = 2;
  static const progressIndex = 3;
  static const moreIndex = 4;

  static const _items = [
    (Icons.home_rounded, 'Home'),
    (Icons.fitness_center, 'Workouts'),
    (Icons.auto_awesome_rounded, 'Shafeq'),
    (Icons.bar_chart_rounded, 'Progress'),
    (Icons.more_horiz_rounded, 'More'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(
          top: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: List.generate(_items.length, (i) {
          final selected = i == currentIndex;
          final color = selected
              ? AppColors.primary
              : AppColors.textMuted;

          return Expanded(
            child: InkWell(
              onTap: () => onTap?.call(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (i == coachIndex)
                      Container(
                        decoration: selected
                            ? const BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primaryGlow,
                                    blurRadius: 8,
                                  ),
                                ],
                              )
                            : null,
                        child: ShafeqAvatar(
                          size: 28,
                          borderWidth: selected ? 2 : 1,
                          borderColor: selected
                              ? AppColors.primary
                              : AppColors.textMuted,
                        ),
                      )
                    else
                      Icon(
                        _items[i].$1,
                        color: color,
                        size: 28,
                      ),
                    const SizedBox(height: 4),
                    Text(
                      _items[i].$2.tr,
                      style: formaText(
                        12,
                        selected
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 52,
                      height: 3,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class FormaLogo extends StatelessWidget {
  final double size;

  const FormaLogo({
    super.key,
    this.size = 80,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.3);
    return ClipRRect(
      borderRadius: radius,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: radius,
        ),
        child: Image.asset(
          'assets/icons/icon.png',
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Circular avatar: photo if given, otherwise initials.
class FormaAvatar extends StatelessWidget {
  final String initials;
  final ImageProvider? image;
  final double size;
  final bool ring;
  final VoidCallback? onTap;

  const FormaAvatar({
    super.key,
    required this.initials,
    this.image,
    this.size = 56,
    this.ring = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final inner = CircleAvatar(
      radius: size / 2,
      backgroundColor: ring
          ? AppColors.surfaceHigh
          : AppColors.primary,
      backgroundImage: image,
      child: image == null
          ? Text(
              initials,
              style: formaText(
                size * 0.3,
                FontWeight.w800,
                ring
                    ? AppColors.textPrimary
                    : AppColors.onPrimary,
              ),
            )
          : null,
    );

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size + 2,
        height: size + 2,
        child: Stack(
          children: [
            Container(
              width: size,
              height: size,
              padding: ring
                  ? const EdgeInsets.all(3)
                  : EdgeInsets.zero,
              decoration: ring
                  ? BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    )
                  : null,
              child: inner,
            ),
            if (ring)
              Positioned(
                right: 0,
                bottom: 2,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.background,
                      width: 2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Labelled input with error text, password visibility,
/// numeric filtering and keyboard actions.
class FormaTextField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? errorText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;

  const FormaTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.errorText,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.enabled = true,
  });

  @override
  State<FormaTextField> createState() => _FormaTextFieldState();
}

class _FormaTextFieldState extends State<FormaTextField> {
  late bool _hidden = widget.obscureText;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label.tr,
          style: formaText(
            13,
            FontWeight.w700,
            AppColors.textMuted,
            ls: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (focused) {
            if (_focused != focused) {
              setState(() => _focused = focused);
            }
          },
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            height: 56,
            padding: const EdgeInsetsDirectional.only(
              start: 20,
              end: 8,
            ),
            decoration: BoxDecoration(
              gradient: AppTheme.panelGradient,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: hasError
                    ? AppColors.danger
                    : _focused
                        ? AppColors.primary
                        : AppColors.border,
              ),
            ),
            alignment: Alignment.center,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    enabled: widget.enabled,
                    keyboardType: widget.keyboardType,
                    obscureText: _hidden,

                    // Emails and passwords are always typed LTR.
                    textDirection:
                        widget.obscureText ||
                            widget.keyboardType ==
                                TextInputType.emailAddress
                        ? TextDirection.ltr
                        : null,

                    textInputAction: widget.textInputAction,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    autofillHints: widget.autofillHints,
                    textCapitalization: widget.textCapitalization,
                    inputFormatters: widget.inputFormatters,
                    enableSuggestions: !widget.obscureText,
                    autocorrect: !widget.obscureText,
                    style: formaText(
                      17,
                      FontWeight.w500,
                      AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: widget.hint.tr,
                      hintStyle: formaText(
                        17,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                if (widget.obscureText)
                  IconButton(
                    onPressed: () {
                      setState(() => _hidden = !_hidden);
                    },
                    icon: Icon(
                      _hidden
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.textMuted,
                      size: 22,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 6),
            child: Text(
              widget.errorText!.tr,
              style: formaText(
                13,
                FontWeight.w600,
                AppColors.danger,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Inline banner for server/form errors.
class FormaErrorBanner extends StatelessWidget {
  final String message;

  const FormaErrorBanner(
    this.message, {
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger),
      ),
      child: Text(
        message.tr,
        style: formaText(
          14,
          FontWeight.w600,
          AppColors.danger,
        ),
      ),
    );
  }
}

class FormaStepHeader extends StatelessWidget {
  final int step;
  final int totalSteps;
  final VoidCallback? onBack;

  const FormaStepHeader({
    super.key,
    required this.step,
    this.totalSteps = 3,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            FormaSquareIconButton(
              icon: Icons.arrow_back_ios_new_rounded,
              onTap: onBack ?? () => Navigator.maybePop(context),
            ),
            const Spacer(),
            Text(
              AppLocale.isArabic
                  ? 'الخطوة $step من $totalSteps'
                  : 'Step $step of $totalSteps',
              style: formaText(
                16,
                FontWeight.w400,
                AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: List.generate(totalSteps, (i) {
            return Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsetsDirectional.only(
                  start: i == 0 ? 0 : 10,
                ),
                decoration: BoxDecoration(
                  color: i < step
                      ? AppColors.primary
                      : AppColors.track,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

// ───────────────────── Shared building blocks ─────────────────────

/// Big page title used on tab pages.
class FormaPageTitle extends StatelessWidget {
  final String text;
  final String? subtitle;

  const FormaPageTitle(
    this.text, {
    super.key,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        text.tr,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: formaText(
          34,
          FontWeight.w800,
          AppColors.textPrimary,
          ls: -0.6,
          h: 1.15,
        ),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 4),
        Text(
          subtitle!.tr,
          style: formaText(
            16,
            FontWeight.w400,
            AppColors.textMuted,
          ),
        ),
      ],
    ],
  );
}

/// Small uppercase label above a group.
class FormaSectionLabel extends StatelessWidget {
  final String text;
  final Color color;

  const FormaSectionLabel(
    this.text, {
    super.key,
    this.color = AppColors.textMuted,
  });

  @override
  Widget build(BuildContext context) => Text(
    text.tr.toUpperCase(),
    style: formaText(
      13,
      FontWeight.w700,
      color,
      ls: 1.2,
    ),
  );
}

/// Selectable stadium pill.
class FormaPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color unselected;
  final double? height;
  final bool dense;

  const FormaPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.unselected = AppColors.surface,
    this.height,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label.tr,
      style: formaText(
        dense ? 15 : 16,
        FontWeight.w800,
        selected
            ? AppColors.onPrimary
            : AppColors.textPrimary,
      ),
    );

    return Material(
      color: selected
          ? AppColors.primary
          : unselected,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: height != null
            ? SizedBox(
                height: height,
                child: Center(child: text),
              )
            : Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: dense ? 20 : 22,
                  vertical: dense ? 13 : 17,
                ),
                child: text,
              ),
      ),
    );
  }
}

/// Label + big value card.
class FormaStatTile extends StatelessWidget {
  final String label;
  final String value;
  final String? caption;
  final Color valueColor;

  const FormaStatTile({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.valueColor = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FormaSectionLabel(label),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value.tr,
              style: formaText(
                30,
                FontWeight.w800,
                valueColor,
              ),
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(
              caption!.tr,
              style: formaText(
                15,
                FontWeight.w400,
                AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tappable menu row with an icon chip.
class FormaMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  const FormaMenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        FormaPanel(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.tr,
                      style: formaText(
                        18,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: formaText(
                          14,
                          FontWeight.w400,
                          AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onTap,
            ),
          ),
        ),
      ],
    );
  }
}

/// Centered spinner used while a screen is loading.
class FormaLoading extends StatelessWidget {
  final String? label;

  const FormaLoading({
    super.key,
    this.label,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: AppColors.primary,
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: 14),
          Text(
            label!.tr,
            style: formaText(
              15,
              FontWeight.w400,
              AppColors.textMuted,
            ),
          ),
        ],
      ],
    ),
  );
}

/// "Could not load" card with a Retry button.
class FormaRetryBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const FormaRetryBanner({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) => FormaPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.warning,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message.tr,
                style: formaText(
                  15,
                  FontWeight.w500,
                  AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        FormaSecondaryButton(
          label: 'Try again',
          onTap: onRetry,
        ),
      ],
    ),
  );
}

/// Value + controls for sets, reps and weight.
class FormaStepper extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  const FormaStepper({
    super.key,
    required this.label,
    required this.value,
    this.onMinus,
    this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, VoidCallback? onPressed) {
      return Material(
        color: AppColors.surfaceHigh,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: onPressed == null
                  ? AppColors.textMuted
                  : AppColors.textPrimary,
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Text(
          label.tr,
          style: formaText(
            12,
            FontWeight.w700,
            AppColors.textMuted,
            ls: 1,
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              btn(Icons.remove_rounded, onMinus),
              SizedBox(
                width: 72,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value.tr,
                    style: formaText(
                      26,
                      FontWeight.w800,
                      AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              btn(Icons.add_rounded, onPlus),
            ],
          ),
        ),
      ],
    );
  }
}
