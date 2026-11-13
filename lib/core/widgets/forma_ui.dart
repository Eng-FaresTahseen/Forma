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
      child: Icon(Icons.fitness_center, color: AppColors.onPrimary, size: size * 0.55),
    );
  }
}

class FormaTextField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType keyboardType;

  const FormaTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: formaText(13, FontWeight.w700, AppColors.textMuted, ls: 1.2)),
        const SizedBox(height: 10),
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            gradient: AppTheme.panelGradient,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscureText,
            style: formaText(17, FontWeight.w500, AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: formaText(17, FontWeight.w400, AppColors.textMuted),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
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
