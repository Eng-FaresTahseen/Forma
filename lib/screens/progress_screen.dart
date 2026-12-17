import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/progress_insights.dart';
import '../core/widgets/forma_ui.dart';
import '../core/widgets/insight_row.dart';
import '../core/widgets/shafeq_avatar.dart';
import '../models/progress_models.dart';

/// Progress tab. Everything shown is calculated from [data]; the insight
/// cards are goal-aware (see ProgressInsights).
class ProgressScreen extends StatefulWidget {
  final ProgressData data;

  /// True during the very first load (nothing to show yet).
  final bool loading;

  /// Set when the first load failed.
  final String? error;
  final VoidCallback? onRetry;

  /// Saves a weigh-in (POST /api/progress/weight). Throws on failure.
  final Future<void> Function(double kg)? onLogWeight;
  final VoidCallback? onAskCoach;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const ProgressScreen({
    super.key,
    required this.data,
    this.loading = false,
    this.error,
    this.onRetry,
    this.onLogWeight,
    this.onAskCoach,
    this.onNavTap,
    this.navIndex = FormaBottomNav.progressIndex,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  static const _rangeDays = [7, 30, 90];
  static const _rangeLabels = ['7 days', '30 days', '90 days'];
  int _range = 1;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final now = DateTime.now();
    final days = _rangeDays[_range];

    final entries = ProgressInsights.inRange(d.weights, days, now);
    final slope = ProgressInsights.slopePerWeek(entries);
    final insights = ProgressInsights.generate(d, rangeDays: days, now: now);

    return FormaScaffold(
      bottom: widget.onNavTap == null
          ? null
          : FormaBottomNav(
              currentIndex: widget.navIndex,
              onTap: widget.onNavTap,
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        children: [
          Row(
            children: [
              const Expanded(child: FormaPageTitle('Progress')),
              if (widget.onLogWeight != null)
                Material(
                  color: AppColors.primary,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: _logWeight,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.add_rounded,
                            size: 20,
                            color: AppColors.onPrimary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Weight'.tr,
                            style: formaText(
                              15,
                              FontWeight.w800,
                              AppColors.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (widget.loading)
            const Padding(
              padding: EdgeInsets.only(top: 80),
              child: FormaLoading(label: 'Crunching your numbers'),
            )
          else if (widget.error != null)
            FormaRetryBanner(
              message: widget.error!,
              onRetry: widget.onRetry ?? () {},
            )
          else
            ..._sections(d, entries, slope, insights),
        ],
      ),
    );
  }

  Future<void> _logWeight() {
    final save = widget.onLogWeight;
    if (save == null) return Future.value();
    final last = widget.data.weights.isEmpty
        ? null
        : widget.data.weights.last.kg;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _WeightSheet(initial: last, onSave: save),
    );
  }

  List<Widget> _sections(
    ProgressData d,
    List<WeightEntry> entries,
    double? slope,
    List<Insight> insights,
  ) {
    return [
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var i = 0; i < _rangeLabels.length; i++)
            FormaPill(
              dense: true,
              label: _rangeLabels[i],
              selected: i == _range,
              onTap: () => setState(() => _range = i),
            ),
        ],
      ),
      const SizedBox(height: 16),

      _InsightsPanel(insights: insights, onAskCoach: widget.onAskCoach),
      const SizedBox(height: 14),

      _WeightPanel(entries: entries, slopePerWeek: slope),
      const SizedBox(height: 14),

      _ConsistencyPanel(data: d),
      const SizedBox(height: 14),

      for (final lift in d.lifts) ...[
        _LiftPanel(lift: lift),
        const SizedBox(height: 12),
      ],
      const SizedBox(height: 2),

      _AdherencePanel(data: d),
      const SizedBox(height: 8),
    ];
  }
}

// ───────────────────────── Insights ─────────────────────────

class _InsightsPanel extends StatelessWidget {
  final List<Insight> insights;
  final VoidCallback? onAskCoach;
  const _InsightsPanel({required this.insights, this.onAskCoach});

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      highlighted: true,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ShafeqAvatar(size: 26),
              const SizedBox(width: 8),
              Text(
                'Shafeq\'s insights'.tr,
                style: formaText(19, FontWeight.w800, AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (insights.isEmpty)
            Text(
              'Log a few workouts, meals and weigh-ins to unlock insights.'.tr,
              style: formaText(
                16,
                FontWeight.w400,
                AppColors.textMuted,
                h: 1.4,
              ),
            ),
          for (var i = 0; i < insights.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            InsightRow(insight: insights[i]),
          ],
          if (onAskCoach != null) ...[
            const SizedBox(height: 16),
            GestureDetector(
              onTap: onAskCoach,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Ask Shafeq about this'.tr,
                    style: formaText(15, FontWeight.w800, AppColors.primary),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ───────────────────────── Body weight ─────────────────────────

class _WeightPanel extends StatelessWidget {
  final List<WeightEntry> entries;
  final double? slopePerWeek;
  const _WeightPanel({required this.entries, required this.slopePerWeek});

  @override
  Widget build(BuildContext context) {
    final has = entries.isNotEmpty;
    final change = entries.length >= 2
        ? entries.last.kg - entries.first.kg
        : 0.0;
    final sign = change > 0 ? '+' : '';

    return FormaPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Body weight'.tr,
                  style: formaText(20, FontWeight.w800, AppColors.textPrimary),
                ),
              ),
              if (entries.length >= 2)
                Text(
                  l10n(
                  '$sign${change.toStringAsFixed(1)} kg',
                  '$sign${change.toStringAsFixed(1)} كجم',
                ),
                  style: formaText(18, FontWeight.w800, AppColors.primary),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (entries.length >= 2)
            SizedBox(
              height: 110,
              width: double.infinity,
              child: CustomPaint(
                painter: _TrendPainter(
                  raw: entries.map((e) => e.kg).toList(),
                  smoothed: ProgressInsights.smooth(
                    entries.map((e) => e.kg).toList(),
                  ),
                ),
              ),
            )
          else
            Text(
              'Add a few weigh-ins to see your trend.'.tr,
              style: formaText(16, FontWeight.w400, AppColors.textMuted),
            ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                has ? l10n('${fmt1(entries.last.kg)} kg', '${fmt1(entries.last.kg)} كجم') : '-',
                style: formaText(34, FontWeight.w800, AppColors.textPrimary),
              ),
              const Spacer(),
              if (slopePerWeek != null)
                Text(
                  '${slopePerWeek! >= 0 ? '+' : ''}'
                  '${slopePerWeek!.toStringAsFixed(2)} ${'kg / week'.tr}',
                  style: formaText(15, FontWeight.w600, AppColors.textMuted),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<double> raw;
  final List<double> smoothed;
  _TrendPainter({required this.raw, required this.smoothed});

  @override
  void paint(Canvas canvas, Size size) {
    if (raw.length < 2) return;
    final lo = raw.reduce(math.min);
    final hi = raw.reduce(math.max);
    final span = (hi - lo) == 0 ? 1.0 : (hi - lo);
    const pad = 8.0;
    final stepX = size.width / (raw.length - 1);

    Offset pt(int i, double v) => Offset(
      i * stepX,
      pad + (size.height - pad * 2) * (1 - (v - lo) / span),
    );

    // area under the smoothed line
    final line = Path()..moveTo(pt(0, smoothed[0]).dx, pt(0, smoothed[0]).dy);
    for (var i = 1; i < smoothed.length; i++) {
      final p = pt(i, smoothed[i]);
      line.lineTo(p.dx, p.dy);
    }
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.primaryGlow, Color(0x00000000)],
        ).createShader(Offset.zero & size),
    );

    // raw weigh-ins as faint dots
    final dot = Paint()..color = AppColors.textMuted.withValues(alpha: 0.6);
    for (var i = 0; i < raw.length; i++) {
      canvas.drawCircle(pt(i, raw[i]), 2.5, dot);
    }

    // smoothed trend
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.primary
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // latest point
    final last = pt(smoothed.length - 1, smoothed.last);
    canvas.drawCircle(last, 9, Paint()..color = AppColors.primaryGlow);
    canvas.drawCircle(last, 5, Paint()..color = AppColors.primary);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.raw != raw || old.smoothed != smoothed;
}

// ───────────────────────── Consistency + volume ─────────────────────────

class _ConsistencyPanel extends StatelessWidget {
  final ProgressData data;
  const _ConsistencyPanel({required this.data});

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _maxBar = 96.0;

  @override
  Widget build(BuildContext context) {
    final planned = data.plannedSessions;
    final done = data.completedSessions;
    final frac = planned == 0 ? 0.0 : done / planned;

    final vNow = ProgressInsights.sum(data.volumeThisWeek);
    final vPrev = ProgressInsights.sum(data.volumePrevWeek);
    final change = vPrev > 0 ? (vNow - vPrev) / vPrev * 100 : null;

    final peak = [
      ...data.volumeThisWeek,
      ...data.volumePrevWeek,
    ].fold<double>(1, math.max);
    final today = DateTime.now().weekday - 1; // Mon = 0

    return FormaPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 84,
                height: 84,
                child: CustomPaint(
                  painter: _RingPainter(frac),
                  child: Center(
                    child: Text(
                      '$done/$planned',
                      style: formaText(
                        20,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FormaSectionLabel('This week'),
                    const SizedBox(height: 4),
                    Text(
                      'Sessions done'.tr,
                      style: formaText(
                        20,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                    if (change != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${'Volume'.tr} ${change >= 0 ? '+' : ''}'
                        '${change.round()}% ${'vs last week'.tr}',
                        style: formaText(
                          15,
                          FontWeight.w700,
                          change >= 0 ? AppColors.primary : AppColors.warning,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: _maxBar + 28,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: math.max(
                              4,
                              _maxBar *
                                  (data.volumeThisWeek[i] / peak).clamp(
                                    0.0,
                                    1.0,
                                  ),
                            ),
                            decoration: BoxDecoration(
                              color: i == today
                                  ? AppColors.primary
                                  : AppColors.surfaceHigh,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _letters[i],
                            style: formaText(
                              14,
                              FontWeight.w400,
                              AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final c = size.center(Offset.zero);
    final r = (size.shortestSide - stroke) / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = AppColors.track,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = AppColors.primary,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}

// ───────────────────────── Lifts ─────────────────────────

class _LiftPanel extends StatelessWidget {
  final LiftHistory lift;
  const _LiftPanel({required this.lift});

  @override
  Widget build(BuildContext context) {
    final s = lift.sessions;
    if (s.isEmpty) return const SizedBox.shrink();
    final values = s.map((e) => e.e1rm).toList();
    final best = values.reduce(math.max);
    final isPr =
        s.length >= 2 && values.last >= best && values.last > values.first;
    final delta = values.last - values.first;

    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: FormaSectionLabel(lift.name)),
                    if (isPr) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGlow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'PR',
                          style: formaText(
                            12,
                            FontWeight.w800,
                            AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  l10n('${fmt1(values.last)} kg', '${fmt1(values.last)} كجم'),
                  style: formaText(30, FontWeight.w800, AppColors.primary),
                ),
                const SizedBox(height: 2),
                Text(
                  '${'Est. 1RM'.tr} · ${delta >= 0 ? '+' : ''}${fmt1(delta)} ${'kg'.tr}',
                  style: formaText(14, FontWeight.w400, AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 110,
            height: 56,
            child: CustomPaint(painter: _SparkPainter(values)),
          ),
        ],
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> values;
  _SparkPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final span = (hi - lo) == 0 ? 1.0 : (hi - lo);
    final step = size.width / (values.length - 1);
    Offset pt(int i) => Offset(
      i * step,
      6 + (size.height - 12) * (1 - (values[i] - lo) / span),
    );

    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(pt(i).dx, pt(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(
      pt(values.length - 1),
      4.5,
      Paint()..color = AppColors.primary,
    );
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) => old.values != values;
}

// ───────────────────────── Nutrition adherence ─────────────────────────

class _AdherencePanel extends StatelessWidget {
  final ProgressData data;
  const _AdherencePanel({required this.data});

  @override
  Widget build(BuildContext context) {
    final cal = ProgressInsights.avg(data.caloriesLast7);
    final pro = ProgressInsights.avg(data.proteinLast7);
    final wat = ProgressInsights.avg(data.waterLast7);

    double ratio(double a, double t) => t == 0 ? 0 : a / t;

    return FormaPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FormaSectionLabel('7-day average vs target'),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _TargetColumn(
                  label: 'Calories'.tr,
                  value: '${cal.round()}',
                  fill: ratio(cal, data.caloriesTarget),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _TargetColumn(
                  label: 'Protein'.tr,
                  value: l10n('${pro.round()} g', '${pro.round()} جم'),
                  fill: ratio(pro, data.proteinTarget),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _TargetColumn(
                  label: 'Water'.tr,
                  value: l10n('${fmt1(wat)} L', '${fmt1(wat)} لتر'),
                  fill: ratio(wat, data.waterGoalL),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TargetColumn extends StatelessWidget {
  final String label;
  final String value;
  final double fill;
  const _TargetColumn({
    required this.label,
    required this.value,
    required this.fill,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: formaText(15, FontWeight.w400, AppColors.textMuted)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: formaText(20, FontWeight.w800, AppColors.textPrimary),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${(fill * 100).round()}%',
          style: formaText(14, FontWeight.w800, AppColors.primary),
        ),
        const SizedBox(height: 6),
        FormaProgressBar(fill),
      ],
    );
  }
}

// ───────────────────────── Log weight sheet ─────────────────────────

class _WeightSheet extends StatefulWidget {
  final double? initial;
  final Future<void> Function(double kg) onSave;
  const _WeightSheet({required this.initial, required this.onSave});

  @override
  State<_WeightSheet> createState() => _WeightSheetState();
}

class _WeightSheetState extends State<_WeightSheet> {
  late final _c = TextEditingController(
    text: widget.initial == null ? '' : formatKgText(widget.initial!),
  );
  String? _error;
  bool _busy = false;

  static String formatKgText(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final kg = double.tryParse(_c.text.trim().replaceAll(',', '.'));
    if (kg == null || kg < 20 || kg > 400) {
      return setState(() => _error = 'Enter a weight between 20 and 400 kg'.tr);
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(kg);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.track,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Log your weight'.tr,
                style: formaText(24, FontWeight.w800, AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                'Weigh yourself in the morning for the cleanest trend.'.tr,
                style: formaText(15, FontWeight.w400, AppColors.textMuted),
              ),
              const SizedBox(height: 18),
              const FormaSectionLabel('WEIGHT (KG)'),
              const SizedBox(height: 8),
              Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                alignment: Alignment.center,
                child: TextField(
                  controller: _c,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onSubmitted: (_) => _submit(),
                  style: formaText(16, FontWeight.w500, AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: '78.5',
                    hintStyle: formaText(
                      16,
                      FontWeight.w400,
                      AppColors.textMuted,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                FormaErrorBanner(_error!),
              ],
              const SizedBox(height: 20),
              FormaPrimaryButton(
                label: 'Save',
                loading: _busy,
                onTap: _busy ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
