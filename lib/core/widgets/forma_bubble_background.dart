import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Ambient backdrop: soft accent bubbles drifting behind [child].
///
/// The bubbles never take part in hit testing, repaint on their own layer
/// without rebuilding [child], and hold still when the system asks to reduce
/// motion. Tickers also pause while a [TickerMode] above is disabled.
class FormaBubbleBackground extends StatefulWidget {
  final Widget child;
  const FormaBubbleBackground({super.key, required this.child});

  @override
  State<FormaBubbleBackground> createState() => _FormaBubbleBackgroundState();
}

class _FormaBubbleBackgroundState extends State<FormaBubbleBackground>
    with SingleTickerProviderStateMixin {
  // Shared by every instance, so bubbles keep their place across screens.
  static final Stopwatch _clock = Stopwatch()..start();

  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) {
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
      decoration: const BoxDecoration(gradient: AppTheme.screenGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _BubblePainter(
                  repaint: _ticker,
                  clock: _clock,
                  still: _still,
                ),
              ),
            ),
          ),
          RepaintBoundary(child: widget.child),
        ],
      ),
    );
  }
}

class _Bubble {
  /// Resting centre, as a fraction of the screen.
  final double x, y;

  /// Radius in logical pixels.
  final double radius;

  /// Peak opacity of the accent color.
  final double opacity;

  /// How far it wanders. Larger (nearer) bubbles travel further.
  final double dx, dy;

  /// Seconds per loop. A negative value reverses the direction.
  final double period;

  const _Bubble(
    this.x,
    this.y,
    this.radius,
    this.opacity,
    this.dx,
    this.dy,
    this.period,
  );
}

const _bubbles = <_Bubble>[
  _Bubble(0.92, 0.10, 150, 0.13, 34, 46, 44),
  _Bubble(0.04, 0.38, 110, 0.09, 40, 30, -36),
  _Bubble(0.78, 0.70, 130, 0.08, 30, 40, -52),
  _Bubble(0.18, 0.90, 90, 0.11, 34, 24, 32),
  _Bubble(0.55, 0.26, 42, 0.14, 18, 26, -26),
  _Bubble(0.30, 0.62, 28, 0.16, 16, 20, 22),
  _Bubble(0.88, 0.46, 18, 0.18, 12, 18, -19),
];

class _BubblePainter extends CustomPainter {
  final Stopwatch clock;
  final bool still;

  _BubblePainter({
    required Listenable repaint,
    required this.clock,
    required this.still,
  }) : super(repaint: repaint);

  // Soft radial falloff instead of a blur filter: the same glow at a fraction
  // of the GPU cost. Built once on a unit circle, then moved and scaled.
  static final List<Paint> _paints = [
    for (final b in _bubbles)
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.primary.withValues(alpha: b.opacity),
            AppColors.primary.withValues(alpha: b.opacity * 0.55),
            AppColors.primary.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.6, 1.0],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final seconds = still ? 0.0 : clock.elapsedMicroseconds / 1e6;
    for (var i = 0; i < _bubbles.length; i++) {
      final b = _bubbles[i];
      final angle = seconds / b.period * 2 * math.pi + i;
      canvas
        ..save()
        ..translate(
          b.x * size.width + math.cos(angle) * b.dx,
          b.y * size.height + math.sin(angle) * b.dy,
        )
        ..scale(b.radius)
        ..drawCircle(Offset.zero, 1, _paints[i])
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BubblePainter old) => old.still != still;
}
