import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../core/widgets/shafeq_avatar.dart';

/// First screen for signed-out users: dark, cinematic, lime-lit.
///
/// Scrolls on small phones / large fonts instead of overflowing, and spreads
/// its content over the full height on tall ones. Only the visuals live here;
/// the callbacks are wired to the existing sign-up / login flows.
class WelcomeScreen extends StatefulWidget {
  final VoidCallback? onGetStarted;
  final VoidCallback? onLogin;

  const WelcomeScreen({super.key, this.onGetStarted, this.onLogin});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  /// Slow loop for the hero curves and floating badges.
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  /// One-off entrance of the content.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _loop.stop();
      _intro.value = 1;
    } else if (!_started) {
      _started = true;
      _loop.repeat();
      _intro.forward();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.9, -0.95),
            radius: 1.15,
            colors: [
              AppColors.primary.withValues(alpha: 0.12),
              AppColors.primary.withValues(alpha: 0),
            ],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-1.0, 1.0),
              radius: 0.9,
              colors: [
                AppColors.primary.withValues(alpha: 0.08),
                AppColors.primary.withValues(alpha: 0),
              ],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final compact = box.maxHeight < 700;
                // Wrapped badge text is taller at large text sizes, so the hero
                // grows with it (no change at normal text size).
                final textScale = MediaQuery.textScalerOf(context).scale(1);
                final heroH =
                    (box.maxHeight * 0.36).clamp(210.0, 340.0) +
                    ((textScale - 1).clamp(0.0, 2.0) * 180);
                final headline = compact || box.maxWidth < 340 ? 32.0 : 40.0;
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(24, compact ? 12 : 20, 24, 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: box.maxHeight - (compact ? 28 : 36),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _Reveal(
                          animation: _intro,
                          from: 0.0,
                          to: 0.45,
                          child: const _Wordmark(),
                        ),
                        _Reveal(
                          animation: _intro,
                          from: 0.1,
                          to: 0.6,
                          child: SizedBox(
                            height: heroH,
                            width: double.infinity,
                            child: _Hero(loop: _loop),
                          ),
                        ),
                        _Reveal(
                          animation: _intro,
                          from: 0.3,
                          to: 0.8,
                          child: Column(
                            children: [
                              Text.rich(
                                TextSpan(
                                  style: formaText(
                                    headline,
                                    FontWeight.w800,
                                    AppColors.textPrimary,
                                    h: 1.1,
                                    ls: -1.2,
                                  ),
                                  children: const [
                                    TextSpan(text: 'Build your\n'),
                                    TextSpan(
                                      text: 'strongest self.',
                                      style: TextStyle(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Personalized workouts, smart nutrition and '
                                'AI coaching, built around you.',
                                textAlign: TextAlign.center,
                                style: formaText(
                                  compact ? 15 : 16,
                                  FontWeight.w400,
                                  AppColors.textMuted,
                                  h: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _Reveal(
                          animation: _intro,
                          from: 0.5,
                          to: 1.0,
                          child: Column(
                            children: [
                              SizedBox(height: compact ? 20 : 28),
                              FormaPrimaryButton(
                                label: 'Get Started',
                                onTap: widget.onGetStarted,
                              ),
                              const SizedBox(height: 6),
                              _LoginLink(onTap: widget.onLogin),
                              const SizedBox(height: 4),
                              Text(
                                'FORMA  ·  AI FITNESS COACH',
                                style: formaText(
                                  11,
                                  FontWeight.w600,
                                  AppColors.textMuted.withValues(alpha: 0.6),
                                  ls: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Fade + small upward slide, played over a slice of the intro animation.
class _Reveal extends StatelessWidget {
  final Animation<double> animation;
  final double from, to;
  final Widget child;
  const _Reveal({
    required this.animation,
    required this.from,
    required this.to,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final eased = CurveTween(
      curve: Interval(from, to, curve: Curves.easeOutCubic),
    ).animate(animation);
    return FadeTransition(
      opacity: eased,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(eased),
        child: child,
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: AppColors.primaryGlowStrong, blurRadius: 10),
          ],
        ),
      ),
      const SizedBox(width: 10),
      Text(
        'FORMA',
        style: formaText(20, FontWeight.w800, AppColors.textPrimary, ls: 6),
      ),
    ],
  );
}

/// Logo in the middle of animated liquid curves, with two floating badges.
class _Hero extends StatelessWidget {
  final Animation<double> loop;
  const _Hero({required this.loop});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _LiquidPainter(loop)),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(96 * 0.28),
            boxShadow: const [
              BoxShadow(color: AppColors.primaryGlow, blurRadius: 50),
            ],
          ),
          child: const FormaLogo(size: 96),
        ),
        _Floating(
          loop: loop,
          alignment: const Alignment(-1.0, -0.85),
          phase: 0,
          child: const _Badge(
            title: 'AI Coach',
            caption: 'Shafeq, always on',
            leading: ShafeqAvatar(size: 30, borderWidth: 1),
          ),
        ),
        _Floating(
          loop: loop,
          alignment: const Alignment(1.0, 0.85),
          phase: math.pi,
          child: const _Badge(
            title: 'Fitness Goals',
            caption: 'Plans that adapt',
            leading: _IconDot(Icons.bolt_rounded),
          ),
        ),
      ],
    );
  }
}

/// Gentle vertical drift. [phase] keeps the two badges out of step.
class _Floating extends StatelessWidget {
  final Animation<double> loop;
  final Alignment alignment;
  final double phase;
  final Widget child;
  const _Floating({
    required this.loop,
    required this.alignment,
    required this.phase,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: AnimatedBuilder(
      animation: loop,
      child: child,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, math.sin(loop.value * 2 * math.pi + phase) * 5),
        child: child,
      ),
    ),
  );
}

class _IconDot extends StatelessWidget {
  final IconData icon;
  const _IconDot(this.icon);

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: 0.16),
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.primaryBorder),
    ),
    child: Icon(icon, size: 18, color: AppColors.primary),
  );
}

class _Badge extends StatelessWidget {
  final String title, caption;
  final Widget leading;
  const _Badge({
    required this.title,
    required this.caption,
    required this.leading,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
    decoration: BoxDecoration(
      color: AppColors.surface.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: AppColors.border),
      boxShadow: const [
        BoxShadow(
          color: AppColors.shadow,
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        leading,
        const SizedBox(width: 10),
        // Flexible: on narrow screens / large text the words wrap instead of
        // pushing the badge past the hero's width.
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: formaText(13, FontWeight.w800, AppColors.textPrimary),
              ),
              Text(
                caption,
                style: formaText(11, FontWeight.w500, AppColors.textMuted),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// "Already have an account? Log in", with a comfortable tap target.
class _LoginLink extends StatelessWidget {
  final VoidCallback? onTap;
  const _LoginLink({this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Center(
        child: Text.rich(
          TextSpan(
            style: formaText(14, FontWeight.w500, AppColors.textMuted),
            children: [
              const TextSpan(text: 'Already have an account?  '),
              TextSpan(
                text: 'Log in',
                style: formaText(14, FontWeight.w800, AppColors.primary),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}

/// Soft lime glow, a liquid band made of flowing waves, a faint orbit ring
/// and a small light travelling on it. Every term of the motion is a whole
/// multiple of the loop phase, so the animation repeats without a jump.
class _LiquidPainter extends CustomPainter {
  final Animation<double> t;
  _LiquidPainter(this.t) : super(repaint: t);

  static const _waves = 4;

  List<Offset> _wave(Size s, int i, double phase) {
    final dir = i.isEven ? 1.0 : -1.0;
    final base = s.height * 0.5 + (i - (_waves - 1) / 2) * s.height * 0.1;
    final amp = s.height * (0.07 + 0.02 * i);
    final steps = math.max(24, (s.width / 8).round());
    return [
      for (var k = 0; k <= steps; k++)
        () {
          final u = k / steps;
          final taper = math.sin(math.pi * u);
          final y =
              base +
              taper *
                  (amp * math.sin(u * 2 * math.pi * 1.2 + phase * dir + i) +
                      amp *
                          0.4 *
                          math.sin(u * 2 * math.pi * 2.1 - phase * 2 + i));
          return Offset(u * s.width, y);
        }(),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final phase = t.value * 2 * math.pi;
    final full = Rect.fromLTWH(0, 0, size.width, size.height);

    // Glow behind the logo.
    final r = math.min(size.width, size.height) * 0.62;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.26),
            AppColors.primary.withValues(alpha: 0.06),
            AppColors.primary.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    final waves = [for (var i = 0; i < _waves; i++) _wave(size, i, phase)];

    // Liquid band between the first and last wave.
    final band = Path()..moveTo(waves.first.first.dx, waves.first.first.dy);
    for (final p in waves.first.skip(1)) {
      band.lineTo(p.dx, p.dy);
    }
    for (final p in waves.last.reversed) {
      band.lineTo(p.dx, p.dy);
    }
    band.close();
    canvas.drawPath(
      band,
      Paint()
        ..shader = LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0),
            AppColors.primary.withValues(alpha: 0.09),
            AppColors.primary.withValues(alpha: 0),
          ],
        ).createShader(full),
    );

    // The wave lines themselves.
    for (var i = 0; i < _waves; i++) {
      final path = Path()..moveTo(waves[i].first.dx, waves[i].first.dy);
      for (final p in waves[i].skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = (i == 1 || i == 2) ? 2.2 : 1.2
          ..shader = LinearGradient(
            colors: [
              AppColors.primary.withValues(alpha: 0),
              AppColors.primary.withValues(alpha: 0.6 - 0.12 * i),
              AppColors.primary.withValues(alpha: 0),
            ],
          ).createShader(full),
      );
    }

    // Orbit ring with a small travelling light.
    final ring = Rect.fromCenter(
      center: Offset.zero,
      width: size.width * 0.92,
      height: size.height * 0.62,
    );
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.35);
    canvas.drawOval(
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.textPrimary.withValues(alpha: 0.07),
    );
    final dot = Offset(
      ring.width / 2 * math.cos(phase),
      ring.height / 2 * math.sin(phase),
    );
    canvas.drawCircle(
      dot,
      7,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(dot, 2.5, Paint()..color = AppColors.primary);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LiquidPainter old) => old.t != t;
}
