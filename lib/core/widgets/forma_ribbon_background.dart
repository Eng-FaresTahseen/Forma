import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Glossy liquid ribbons flowing behind [child].
///
/// Only the ribbon layer repaints each frame. It ignores touches, holds still
/// under reduced motion, and pauses while a [TickerMode] above is disabled
/// (covered routes, hidden tabs).
class FormaRibbonBackground extends StatefulWidget {
  final Widget child;

  /// 0 to 1. Lower it on content-heavy screens.
  final double intensity;

  /// False = the quiet static gradient the app had before the ribbons. The
  /// [child] keeps its state when this flips, so the More switch is instant.
  final bool animated;
  const FormaRibbonBackground({
    super.key,
    required this.child,
    this.intensity = 1,
    this.animated = true,
  });

  @override
  State<FormaRibbonBackground> createState() => _FormaRibbonBackgroundState();
}

class _FormaRibbonBackgroundState extends State<FormaRibbonBackground>
    with SingleTickerProviderStateMixin {
  // Shared clock: ribbons keep their shape when moving between screens.
  static final Stopwatch _clock = Stopwatch()..start();

  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(FormaRibbonBackground old) {
    super.didUpdateWidget(old);
    _syncTicker();
  }

  void _syncTicker() {
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still || !widget.animated) {
      _ticker.stop();
    } else if (!_ticker.isAnimating) {
      _ticker.repeat();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: widget.animated
          ? const BoxDecoration(color: AppColors.background)
          : const BoxDecoration(gradient: AppTheme.screenGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.animated)
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _RibbonPainter(
                    repaint: _ticker,
                    clock: _clock,
                    still: _still,
                    intensity: widget.intensity,
                  ),
                ),
              ),
            )
          else
            const SizedBox.shrink(),
          RepaintBoundary(child: widget.child),
        ],
      ),
    );
  }
}

class _Ribbon {
  /// Height of the left and right ends, as fractions of the screen.
  final double from, to;

  /// Wave height (fraction of screen height) and waves across the screen.
  final double wave, frequency;

  /// Half thickness, as a fraction of the screen's short side.
  final double thickness;

  /// Nearer layers move faster and are more opaque.
  final double speed, opacity, phase;

  const _Ribbon({
    required this.from,
    required this.to,
    required this.wave,
    required this.frequency,
    required this.thickness,
    required this.speed,
    required this.opacity,
    required this.phase,
  });
}

// Back to front. The middle of the screen stays mostly dark for content.
const _ribbons = <_Ribbon>[
  _Ribbon(
    from: 0.62,
    to: 0.22,
    wave: 0.09,
    frequency: 1.1,
    thickness: 0.20,
    speed: 0.6,
    opacity: 0.30,
    phase: 4.1,
  ),
  _Ribbon(
    from: 0.24,
    to: 0.02,
    wave: 0.08,
    frequency: 1.5,
    thickness: 0.17,
    speed: 0.85,
    opacity: 0.62,
    phase: 1.3,
  ),
  _Ribbon(
    from: 0.98,
    to: 0.74,
    wave: 0.10,
    frequency: 1.3,
    thickness: 0.23,
    speed: 1.15,
    opacity: 0.72,
    phase: 2.6,
  ),
];

class _RibbonPainter extends CustomPainter {
  static const int _steps = 48;

  final Stopwatch clock;
  final bool still;
  final double intensity;

  _RibbonPainter({
    required Listenable repaint,
    required this.clock,
    required this.still,
    required this.intensity,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final time = still ? 7.0 : clock.elapsedMicroseconds / 1e6;
    canvas.clipRect(Offset.zero & size);
    for (final ribbon in _ribbons) {
      _paintRibbon(canvas, size, ribbon, time * ribbon.speed);
    }
  }

  void _paintRibbon(Canvas canvas, Size size, _Ribbon r, double t) {
    final spine = <Offset>[];
    final half = <double>[];
    for (var i = 0; i <= _steps; i++) {
      final u = i / _steps;
      final a = u * r.frequency * math.pi * 2 + r.phase;
      // Two waves at unrelated speeds, so the motion never visibly loops.
      final wave =
          math.sin(a + t * 0.31) + 0.5 * math.sin(a * 1.7 - t * 0.19);
      spine.add(
        Offset(
          (u * 1.4 - 0.2) * size.width,
          (ui.lerpDouble(r.from, r.to, u)! + wave / 1.5 * r.wave) *
              size.height,
        ),
      );
      // The changing thickness reads as the ribbon twisting.
      final twist = math.sin(u * 5.3 + r.phase - t * 0.23);
      half.add(size.shortestSide * r.thickness * (0.58 + 0.42 * twist));
    }

    // A line along the ribbon: -1 is its upper edge, 1 its lower edge.
    List<Offset> line(double at) => [
      for (var i = 0; i <= _steps; i++) spine[i].translate(0, half[i] * at),
    ];
    Path band(double top, double bottom) =>
        Path()
          ..addPolygon([...line(top), ...line(bottom).reversed], true);
    Path edge(double at) => Path()..addPolygon(line(at), false);

    final alpha = r.opacity * intensity;
    Color tint(Color c, double a) => c.withValues(alpha: a * alpha);

    final body = band(-1, 1);
    final mid = spine[_steps ~/ 2];
    final depth = half[_steps ~/ 2] * 2.2;

    // Body: dark emerald folding into emerald and lime.
    canvas.drawPath(
      body,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, mid.dy - depth),
          Offset(size.width, mid.dy + depth),
          [
            tint(AppColors.emeraldDeep, 0.9),
            tint(AppColors.emerald, 0.75),
            tint(AppColors.emeraldDeep, 0.85),
            tint(AppColors.primary, 0.55),
            tint(AppColors.emeraldDeep, 0.7),
          ],
          const [0, 0.28, 0.5, 0.76, 1],
        ),
    );

    // Light that slides back and forth along the ribbon.
    final glint = size.width * (0.5 + 0.7 * math.sin(t * 0.21 + r.phase));
    ui.Shader light(double strength) => ui.Gradient.linear(
      Offset(glint - size.width * 0.6, 0),
      Offset(glint + size.width * 0.6, 0),
      [
        tint(AppColors.primary, 0.06 * strength),
        tint(AppColors.limeLight, strength),
        tint(AppColors.primary, 0.06 * strength),
      ],
      const [0, 0.5, 1],
    );

    // Glossy sheen and an inner fold.
    canvas.drawPath(band(-0.82, -0.38), Paint()..shader = light(0.34));
    canvas.drawPath(band(0.30, 0.44), Paint()..shader = light(0.16));

    final stroke = Paint()..style = PaintingStyle.stroke;
    // Soft glow from stacked faint strokes, avoiding costly blur filters.
    for (final (width, strength) in const [(16.0, 0.07), (7.0, 0.14)]) {
      canvas.drawPath(
        edge(-1),
        stroke
          ..strokeWidth = width
          ..shader = light(strength),
      );
    }
    // Crisp specular rim, then a quieter lower reflection.
    canvas.drawPath(
      edge(-1),
      stroke
        ..strokeWidth = 1.4
        ..shader = light(0.95),
    );
    canvas.drawPath(
      edge(0.92),
      stroke
        ..strokeWidth = 1
        ..shader = light(0.4),
    );
  }

  @override
  bool shouldRepaint(_RibbonPainter old) =>
      old.still != still || old.intensity != intensity;
}
