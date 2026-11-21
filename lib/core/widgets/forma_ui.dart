import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

TextStyle formaText(double size, FontWeight w, Color c,
        {double? ls, double? h}) =>
    TextStyle(
        fontSize: size, fontWeight: w, color: c, letterSpacing: ls, height: h);

class FormaScaffold extends StatelessWidget {
  final Widget body;
  final Widget? bottom;
  const FormaScaffold({super.key, required this.body, this.bottom});

  @override
  Widget build(BuildContext context) {
    // Background color comes from AppTheme (scaffoldBackgroundColor).
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.screenGradient),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(child: body),
              ?bottom,
            ],
          ),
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
            color: highlighted ? AppColors.primaryBorder : AppColors.border),
        gradient: highlighted
            ? AppTheme.panelHighlightGradient
            : AppTheme.panelGradient,
      ),
      child: child,
    );
  }
}

class FormaSquareIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const FormaSquareIconButton({super.key, required this.icon, this.onTap});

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
          child: Icon(icon, color: AppColors.textPrimary, size: 20),
        ),
      ),
    );
  }
}

class FormaPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const FormaPrimaryButton({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
              color: AppColors.primaryGlow, blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: SizedBox(
            height: 58,
            width: double.infinity,
            child: Center(
                child: Text(label,
                    style: formaText(17, FontWeight.w800, AppColors.onPrimary))),
          ),
        ),
      ),
    );
  }
}

class FormaSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const FormaSecondaryButton({super.key, required this.label, this.onTap});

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
              child: Text(label,
                  style: formaText(15, FontWeight.w700, AppColors.textPrimary))),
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
        valueColor: const AlwaysStoppedAnimation(AppColors.primary),
      ),
    );
  }
}

class FormaBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;
  const FormaBottomNav({super.key, required this.currentIndex, this.onTap});

  static const _items = [
    (Icons.home_outlined, 'Home'),
    (Icons.fitness_center, 'Train'),
    (Icons.chat_bubble_outline, 'Coach'),
    (Icons.group_outlined, 'Groups'),
    (Icons.person_outline, 'Me'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: List.generate(_items.length, (i) {
          final selected = i == currentIndex;
          final color = selected ? AppColors.primary : AppColors.textMuted;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onTap?.call(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_items[i].$1, color: color, size: 26),
                    const SizedBox(height: 4),
                    Text(
                      _items[i].$2,
                      style: formaText(
                          12, selected ? FontWeight.w800 : FontWeight.w600, color),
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
  const FormaLogo({super.key, this.size = 80});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Image.asset('assets/icons/icon.png', fit: BoxFit.contain),
    );
  }
}

class FormaTextField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? errorText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  const FormaTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.errorText,
    this.textInputAction,
    this.onSubmitted,
  });

  @override
  State<FormaTextField> createState() => _FormaTextFieldState();
}

class _FormaTextFieldState extends State<FormaTextField> {
  late bool _hidden = widget.obscureText;

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label,
            style: formaText(13, FontWeight.w700, AppColors.textMuted, ls: 1.2)),
        const SizedBox(height: 10),
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            gradient: AppTheme.panelGradient,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: hasError ? AppColors.danger : AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  keyboardType: widget.keyboardType,
                  obscureText: _hidden,
                  textInputAction: widget.textInputAction,
                  onSubmitted: widget.onSubmitted,
                  style: formaText(17, FontWeight.w500, AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    hintStyle:
                        formaText(17, FontWeight.w400, AppColors.textMuted),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              if (widget.obscureText)
                GestureDetector(
                  onTap: () => setState(() => _hidden = !_hidden),
                  child: Icon(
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
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(widget.errorText!,
              style: formaText(13, FontWeight.w600, AppColors.danger)),
        ],
      ],
    );
  }
}

class FormaStepHeader extends StatelessWidget {
  final int step;
  final int totalSteps;
  final VoidCallback? onBack;

  const FormaStepHeader({super.key, required this.step, this.totalSteps = 3, this.onBack});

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
            Text('Step $step of $totalSteps', style: formaText(16, FontWeight.w400, AppColors.textMuted)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: List.generate(totalSteps, (i) {
            return Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsets.only(left: i == 0 ? 0 : 10),
                decoration: BoxDecoration(
                  color: i < step ? AppColors.primary : AppColors.track,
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

// ───────────────────────── Shared building blocks ─────────────────────────
// Use these instead of private copies inside screens.

/// Selectable pill (goals, ranges, categories, reasons, gender...).
class FormaChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color unselectedColor;
  final double? height;

  const FormaChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.unselectedColor = AppColors.surface,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final text = Text(label,
        style: formaText(16, FontWeight.w800,
            selected ? AppColors.onPrimary : AppColors.textPrimary));
    return Material(
      color: selected ? AppColors.primary : unselectedColor,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: height != null
            ? SizedBox(height: height, child: Center(child: text))
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 17),
                child: text,
              ),
      ),
    );
  }
}

/// Small green status pill with a dot ("Upcoming", "Online"...).
class FormaStatusPill extends StatelessWidget {
  final String label;
  final bool dot;
  const FormaStatusPill({super.key, required this.label, this.dot = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryGlow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                  color: AppColors.primary, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(label,
              style: formaText(13, FontWeight.w700, AppColors.primary)),
        ],
      ),
    );
  }
}

/// Section title with an optional widget on the right.
class FormaSectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const FormaSectionHeader(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title,
              style: formaText(22, FontWeight.w800, AppColors.textPrimary)),
        ),
        ?trailing,
      ],
    );
  }
}

/// Label + big value card (stats on Me, Progress, Workout complete...).
class FormaStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final IconData? icon;
  final Color valueColor;

  const FormaStatCard({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    this.icon,
    this.valueColor = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    style: formaText(12, FontWeight.w700, AppColors.textMuted,
                        ls: 1.2)),
              ),
              if (icon != null) Icon(icon, color: AppColors.primary, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: formaText(30, FontWeight.w800, valueColor)),
          ),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub!, style: formaText(15, FontWeight.w400, AppColors.textMuted)),
          ],
        ],
      ),
    );
  }
}

/// Row with an icon box, title, subtitle and trailing text
/// (exercise rows, plan days, menu items...).
class FormaListTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailing;
  final VoidCallback? onTap;

  const FormaListTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: FormaPanel(
          padding: const EdgeInsets.fromLTRB(16, 16, 18, 16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: formaText(
                            18, FontWeight.w800, AppColors.textPrimary)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!,
                          style: formaText(
                              15, FontWeight.w400, AppColors.textMuted)),
                    ],
                  ],
                ),
              ),
              if (trailing != null)
                Text(trailing!,
                    style: formaText(16, FontWeight.w600, AppColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// ─────── or ───────
class FormaOrDivider extends StatelessWidget {
  const FormaOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text('or',
              style: formaText(14, FontWeight.w400, AppColors.textMuted)),
        ),
        const Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}
