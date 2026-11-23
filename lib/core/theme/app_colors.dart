import 'dart:ui' show Color;

/// Every color in the app lives here. No other file should contain a hex value.
class AppColors {
  AppColors._();

  // ── Team palette ──────────────────────────────────────────────
  static const Color primary = Color(0xFFBEF64A);
  static const Color onPrimary = Color(0xFF111014);

  static const Color background = Color(0xFF111014);
  static const Color surface = Color(0xFF1B1920);

  static const Color textPrimary = Color(0xFFF4F2F7);

  // ── Text ──────────────────────────────────────────────────────
  static const Color textMuted = Color(0xFF9A9EA3);

  // ── Lines and tracks ──────────────────────────────────────────
  static const Color border = Color(0x1FFFFFFF);
  static const Color track = Color(0x1FFFFFFF);
  static const Color primaryBorder = Color(0x59BEF64A);

  // ── Surfaces ──────────────────────────────────────────────────
  static const Color surfaceHigh = Color(0xFF222529);

  // ── Glows and gradient stops ──────────────────────────────────
  static const Color primaryGlow = Color(0x40BEF64A);
  static const Color primaryGlowStrong = Color(0x66BEF64A);
  static const Color backgroundGlow = Color(0xFF2A3318);
  static const Color panelTop = Color(0xFF1C1E21);
  static const Color panelBottom = Color(0xFF131416);
  static const Color highlightTop = Color(0xFF2B3416);
  static const Color highlightBottom = Color(0xFF14170F);

  static const Color water = Color(0xFF4FC3F7);

  // ── Status ────────────────────────────────────────────────────
  static const Color warning = Color(0xFFFFB74D);
  static const Color danger = Color(0xFFFF8A80);
}
