import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Shafeq, Forma's personal fitness coach. THE one place that draws his
/// picture, so the coach looks the same on Home, in the chat, in the bottom
/// bar and everywhere else.
///
/// Round by default, never stretched ([BoxFit.cover] inside a square box),
/// with a thin lime border and an optional soft lime glow.
class ShafeqAvatar extends StatelessWidget {
  static const asset = 'assets/icons/shafeq.png';
  static const name = 'Shafeq';

  /// Width and height in logical pixels.
  final double size;

  /// Circular clip (default). Pass false for a rounded square.
  final bool circular;

  /// Lime border around the picture. [borderWidth] is its thickness.
  final bool showBorder;
  final double borderWidth;

  /// Soft lime glow behind the picture (for hero spots such as Home).
  final bool glow;

  /// Border colour. Defaults to Forma's primary lime (#BEF64A).
  final Color? borderColor;

  const ShafeqAvatar({
    super.key,
    this.size = 40,
    this.circular = true,
    this.showBorder = true,
    this.borderWidth = 1.5,
    this.glow = false,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final lime = borderColor ?? AppColors.primary;
    final radius = BorderRadius.circular(size * 0.28);
    final inset = showBorder ? borderWidth : 0.0;

    final picture = Image.asset(
      asset,
      width: size - inset * 2,
      height: size - inset * 2,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      semanticLabel: name,
      errorBuilder: (_, _, _) => Container(
        width: size - inset * 2,
        height: size - inset * 2,
        color: AppColors.primaryGlow,
        alignment: Alignment.center,
        child: Icon(
          Icons.person_rounded,
          color: AppColors.primary,
          size: size * 0.55,
        ),
      ),
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: circular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circular ? null : radius,
        border: showBorder ? Border.all(color: lime, width: borderWidth) : null,
        boxShadow: glow
            ? [
                BoxShadow(
                  color: AppColors.primaryGlowStrong,
                  blurRadius: size * 0.35,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: circular
            ? BorderRadius.circular(size)
            : BorderRadius.circular(radius.topLeft.x - inset),
        child: picture,
      ),
    );
  }
}
