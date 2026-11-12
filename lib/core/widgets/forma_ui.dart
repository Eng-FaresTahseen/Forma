import 'package:flutter/material.dart';
import '../theme/app_colors.dart';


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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.9, -1.0),
            radius: 1.3,
            colors: [Color(0xFF2A3318), AppColors.background],
            stops: [0.0, 0.7],
          ),
        ),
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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: highlighted
              ? const [Color(0xFF2B3416), Color(0xFF14170F)]
              : const [Color(0xFF1C1E21), Color(0xFF131416)],
        ),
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
      color: const Color(0xFF222529),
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
              color: Color(0x40BEF84F), blurRadius: 24, offset: Offset(0, 8)),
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
      color: const Color(0xFF1B1D20),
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
        color: const Color(0xFF17191C),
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
