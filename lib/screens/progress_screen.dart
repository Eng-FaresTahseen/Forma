import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

/// Design page: Progress (opened from Me > Progress and stats).
class ProgressScreen extends StatelessWidget {
  final String rangeLabel;
  final List<double> weights; // oldest -> newest, in kg
  final List<double> weeklyVolume; // 0..1, Mon..Sun
  final int highlightedDay;
  final String volumeChange;
  final String benchValue;
  final String benchChange;
  final String squatValue;
  final String squatChange;
  final String caloriesTarget;
  final String proteinTarget;
  final String waterTarget;
  final double caloriesFill;
  final double proteinFill;
  final double waterFill;
  final VoidCallback? onBack;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const ProgressScreen({
    super.key,
    this.rangeLabel = '30 days',
    this.weights = const [79.6, 79.4, 79.45, 78.9, 78.7, 78.5, 78.4],
    this.weeklyVolume = const [0.45, 0.62, 0.03, 0.75, 0.55, 0.9, 0.03],
    this.highlightedDay = 5,
    this.volumeChange = '+12%',
    this.benchValue = '62.5 kg',
    this.benchChange = '+5 kg',
    this.squatValue = '90 kg',
    this.squatChange = '+10 kg',
    this.caloriesTarget = '2,200',
    this.proteinTarget = '150 g',
    this.waterTarget = '3 L',
    this.caloriesFill = 0.75,
    this.proteinFill = 0.75,
    this.waterFill = 0.5,
    this.onBack,
    this.onNavTap,
    this.navIndex = 4,
  });

  String get _current => weights.isEmpty ? '-' : '${weights.last} kg';

  String get _delta {
    if (weights.length < 2) return '0 kg';
    final d = weights.last - weights.first;
    final sign = d > 0 ? '+' : '';
    return '$sign${d.toStringAsFixed(1)} kg';
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      // Show the bottom bar only when a handler is given (Me stays highlighted).
      bottom: onNavTap == null
          ? null
          : FormaBottomNav(currentIndex: navIndex, onTap: onNavTap),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        children: [
          // Header
          Row(
            children: [
              FormaSquareIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: onBack ?? () => Navigator.maybePop(context),
              ),
              Expanded(
                child: Center(
                  child: Text('Progress',
                      style: formaText(
                          22, FontWeight.w800, AppColors.textPrimary)),
                ),
              ),
              Text(rangeLabel,
                  style: formaText(16, FontWeight.w400, AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 18),

          // Body weight
          FormaPanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Body weight',
                          style: formaText(
                              20, FontWeight.w800, AppColors.textPrimary)),
                    ),
                    Text(_delta,
                        style: formaText(18, FontWeight.w800, AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 90,
                  width: double.infinity,
                  child: CustomPaint(painter: _LinePainter(weights)),
                ),
                const SizedBox(height: 16),
                Text(_current,
                    style:
                        formaText(34, FontWeight.w800, AppColors.textPrimary)),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Weekly volume
          FormaPanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Weekly volume',
                          style: formaText(
                              20, FontWeight.w800, AppColors.textPrimary)),
                    ),
                    Text(volumeChange,
                        style: formaText(18, FontWeight.w800, AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 20),
                _BarChart(values: weeklyVolume, highlighted: highlightedDay),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Bench and squat
          Row(
            children: [
              Expanded(
                  child: _LiftTile(
                      label: 'BENCH PRESS',
                      value: benchValue,
                      change: benchChange)),
              const SizedBox(width: 12),
              Expanded(
                  child: _LiftTile(
                      label: 'SQUAT', value: squatValue, change: squatChange)),
            ],
          ),
          const SizedBox(height: 14),

          // Daily targets
          FormaPanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DAILY TARGETS',
                    style: formaText(13, FontWeight.w700, AppColors.textMuted,
                        ls: 1.2)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                        child: _TargetColumn(
                            label: 'Calories',
                            value: caloriesTarget,
                            fill: caloriesFill)),
                    const SizedBox(width: 16),
                    Expanded(
                        child: _TargetColumn(
                            label: 'Protein',
                            value: proteinTarget,
                            fill: proteinFill)),
                    const SizedBox(width: 16),
                    Expanded(
                        child: _TargetColumn(
                            label: 'Water',
                            value: waterTarget,
                            fill: waterFill)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _LiftTile extends StatelessWidget {
  final String label;
  final String value;
  final String change;
  const _LiftTile(
      {required this.label, required this.value, required this.change});

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  formaText(12, FontWeight.w700, AppColors.textMuted, ls: 1.2)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: formaText(30, FontWeight.w800, AppColors.primary)),
          ),
          const SizedBox(height: 2),
          Text(change,
              style: formaText(15, FontWeight.w400, AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _TargetColumn extends StatelessWidget {
  final String label;
  final String value;
  final double fill;
  const _TargetColumn(
      {required this.label, required this.value, required this.fill});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: formaText(15, FontWeight.w400, AppColors.textMuted)),
        const SizedBox(height: 4),
        Text(value,
            style: formaText(20, FontWeight.w800, AppColors.textPrimary)),
        const SizedBox(height: 8),
        FormaProgressBar(fill),
      ],
    );
  }
}

class _BarChart extends StatelessWidget {
  final List<double> values; // each 0..1
  final int highlighted;
  const _BarChart({required this.values, required this.highlighted});

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _maxBar = 130.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _maxBar + 40,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: (_maxBar * values[i].clamp(0.0, 1.0)).toDouble(),
                      decoration: BoxDecoration(
                        color: i == highlighted
                            ? AppColors.primary
                            : AppColors.surfaceHigh,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(_letters[i % _letters.length],
                        style: formaText(15, FontWeight.w400, AppColors.textMuted)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<double> values;
  _LinePainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final range = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    final stepX = size.width / (values.length - 1);

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i * stepX;
      final y = size.height - ((values[i] - minV) / range) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final paint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => old.values != values;
}
