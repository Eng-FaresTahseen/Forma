import 'dart:async';

import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';import 'package:flutter/services.dart';

import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../models/workout_models.dart';

class _SetWork {
  int reps;
  double kg;
  bool done = false;
  _SetWork(this.reps, this.kg);
}

class _Work {
  ExerciseDef def;
  final List<_SetWork> sets;
  _Work(this.def, this.sets);

  bool get complete => sets.isNotEmpty && sets.every((s) => s.done);
  int get nowIndex => sets.indexWhere((s) => !s.done);
}

/// The live workout: one exercise at a time, log each set with the real reps
/// and weight, rest timer between sets. Starts from today's plan.
///
/// When the user finishes, [onFinish] gets only the sets that were actually
/// completed. It should save them (POST /api/workout/logs) and throw an
/// [ApiException] on failure, so this screen can show the error and let the
/// user retry without losing the session.
class WorkoutScreen extends StatefulWidget {
  final List<PlannedExercise> plan;
  final VoidCallback? onBack;
  final Future<void> Function(List<LoggedExercise> logged, int seconds)?
  onFinish;

  /// Ask the server for a replacement; returns the chosen exercise or null.
  final Future<ExerciseDef?> Function(ExerciseDef current)? onSwap;

  const WorkoutScreen({
    super.key,
    required this.plan,
    this.onBack,
    this.onFinish,
    this.onSwap,
  });

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  late final List<_Work> _work = [
    for (final p in widget.plan)
      _Work(p.exercise, [for (final s in p.sets) _SetWork(s.reps, s.weightKg)]),
  ];
  final _started = DateTime.now();
  Timer? _timer;
  int _i = 0;
  int _rest = 0;
  int _restTotal = 0;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_rest > 0) {
          _rest--;
          if (_rest == 0) HapticFeedback.mediumImpact(); // rest is over
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  _Work get _cur => _work[_i];
  int get _doneSets =>
      _work.fold(0, (n, w) => n + w.sets.where((s) => s.done).length);
  int get _elapsed => DateTime.now().difference(_started).inSeconds;

  String _clock(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _logSet() {
    final k = _cur.nowIndex;
    if (k == -1) return;
    setState(() {
      _cur.sets[k].done = true;
      _restTotal = _cur.def.compound ? 120 : 75;
      _rest = _cur.complete ? 0 : _restTotal;
      // carry the weight forward to the next set of this exercise
      final next = _cur.nowIndex;
      if (next != -1 && _cur.sets[next].kg == 0) {
        _cur.sets[next].kg = _cur.sets[k].kg;
      }
    });
  }

  void _addSet() {
    setState(() {
      final last = _cur.sets.isEmpty ? null : _cur.sets.last;
      _cur.sets.add(_SetWork(last?.reps ?? 10, last?.kg ?? 0));
    });
  }

  void _adjust({int reps = 0, double kg = 0}) {
    final k = _cur.nowIndex;
    if (k == -1) return;
    setState(() {
      final s = _cur.sets[k];
      s.reps = (s.reps + reps).clamp(1, 100).toInt();
      s.kg = (s.kg + kg).clamp(0, 999).toDouble();
    });
  }

  Future<void> _swap() async {
    final cb = widget.onSwap;
    if (cb == null) return;
    final picked = await cb(_cur.def);
    if (picked != null && mounted) setState(() => _cur.def = picked);
  }

  Future<void> _finish() async {
    if (_saving) return;
    final logged = <LoggedExercise>[
      for (final w in _work)
        if (w.sets.any((s) => s.done))
          LoggedExercise(w.def, [
            for (final s in w.sets)
              if (s.done) PlannedSet(s.reps, s.kg),
          ]),
    ];
    if (logged.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('Nothing logged yet'.tr),
          content: Text('Log at least one set to finish the workout.'.tr),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text('OK'.tr),
            ),
          ],
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onFinish?.call(logged, _elapsed);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmLeave() async {
    if (_doneSets == 0) return widget.onBack?.call();
    final leave = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Leave this workout?'.tr),
        content: Text(l10n(
          'You logged $_doneSets sets. They will be lost.',
          'سجلت $_doneSets من المجموعات، وستفقدها.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Keep going'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Leave'.tr),
          ),
        ],
      ),
    );
    if (leave == true) widget.onBack?.call();
  }

  void _primary() {
    if (_cur.nowIndex != -1) return _logSet();
    final next = _work.indexWhere((w) => !w.complete);
    if (next != -1) {
      setState(() {
        _i = next;
        _rest = 0;
      });
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_work.isEmpty) {
      return FormaScaffold(
        body: Center(
          child: Text(
            'No exercises today'.tr,
            style: formaText(18, FontWeight.w600, AppColors.textMuted),
          ),
        ),
      );
    }

    final k = _cur.nowIndex;
    final now = k == -1 ? null : _cur.sets[k];
    final allDone = _work.every((w) => w.complete);
    final label = now != null
        ? l10n('Log set ${k + 1}', 'سجّل المجموعة ${k + 1}')
        : (allDone ? 'Finish workout'.tr : 'Next exercise'.tr);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: FormaScaffold(
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Row(
              children: [
                FormaSquareIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: _confirmLeave,
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      l10n(
                        'Exercise ${_i + 1} of ${_work.length} · ${_clock(_elapsed)}',
                        'التمرين ${_i + 1} من ${_work.length} · ${_clock(_elapsed)}',
                      ),
                      style: formaText(
                        15,
                        FontWeight.w500,
                        AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
                Material(
                  color: AppColors.surfaceHigh,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: _finish,
                    child: SizedBox(
                      height: 48,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Center(
                          child: Text(
                            'Finish'.tr,
                            style: formaText(
                              16,
                              FontWeight.w800,
                              AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (var n = 0; n < _work.length; n++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _i = n;
                        _rest = 0;
                      }),
                      child: Container(
                        height: 10,
                        margin: EdgeInsets.only(left: n == 0 ? 0 : 6),
                        color: Colors.transparent,
                        alignment: Alignment.center,
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: (_work[n].complete || n == _i)
                                ? AppColors.primary
                                : AppColors.track,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              _cur.def.name,
              style: formaText(
                32,
                FontWeight.w800,
                AppColors.textPrimary,
                ls: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${_cur.def.primary.label} · ${_cur.def.equipment.label}',
              style: formaText(16, FontWeight.w400, AppColors.textMuted),
            ),
            const SizedBox(height: 18),

            if (_rest > 0) ...[
              FormaPanel(
                highlighted: true,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                child: Column(
                  children: [
                    Text(
                      'REST'.tr,
                      style: formaText(
                        13,
                        FontWeight.w700,
                        AppColors.textMuted,
                        ls: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _clock(_rest),
                      style: formaText(64, FontWeight.w900, AppColors.primary),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _restTotal == 0
                            ? 0
                            : (_rest / _restTotal).clamp(0.0, 1.0).toDouble(),
                        minHeight: 8,
                        backgroundColor: AppColors.track,
                        valueColor: const AlwaysStoppedAnimation(
                          AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FormaSecondaryButton(
                      label: 'Skip rest',
                      onTap: () => setState(() => _rest = 0),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            if (now != null)
              FormaPanel(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: FormaStepper(
                        label: 'WEIGHT (KG)',
                        value: formatKg(now.kg),
                        onMinus: now.kg <= 0 ? null : () => _adjust(kg: -2.5),
                        onPlus: () => _adjust(kg: 2.5),
                      ),
                    ),
                    Expanded(
                      child: FormaStepper(
                        label: 'REPS'.tr,
                        value: '${now.reps}',
                        onMinus: now.reps <= 1 ? null : () => _adjust(reps: -1),
                        onPlus: () => _adjust(reps: 1),
                      ),
                    ),
                  ],
                ),
              ),
            if (now != null) const SizedBox(height: 14),

            FormaPanel(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Column(
                children: [
                  const _SetRow.header(),
                  const SizedBox(height: 14),
                  for (var n = 0; n < _cur.sets.length; n++) ...[
                    _SetRow(number: n + 1, work: _cur.sets[n], isNow: n == k),
                    const SizedBox(height: 14),
                  ],
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _addSet,
                      icon: const Icon(
                        Icons.add_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      label: Text(
                        'Add set'.tr,
                        style: formaText(
                          15,
                          FontWeight.w700,
                          AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              FormaErrorBanner(_error!),
              const SizedBox(height: 12),
            ],
            FormaPrimaryButton(
              label: label,
              loading: _saving,
              onTap: _saving ? null : _primary,
            ),
            if (widget.onSwap != null) ...[
              const SizedBox(height: 14),
              FormaSecondaryButton(label: 'Swap exercise', onTap: _swap),
            ],
          ],
        ),
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  final int number;
  final _SetWork? work;
  final bool isNow;
  final bool isHeader;
  const _SetRow({
    required this.number,
    required _SetWork this.work,
    required this.isNow,
  }) : isHeader = false;
  const _SetRow.header()
    : number = 0,
      work = null,
      isNow = false,
      isHeader = true;

  @override
  Widget build(BuildContext context) {
    if (isHeader) {
      final s = formaText(12, FontWeight.w700, AppColors.textMuted, ls: 1.2);
      return Row(
        children: [
          Expanded(flex: 2, child: Text('SET'.tr, style: s)),
          Expanded(
            flex: 4,
            child: Text('WEIGHT'.tr, textAlign: TextAlign.center, style: s),
          ),
          Expanded(
            flex: 3,
            child: Text('REPS'.tr, textAlign: TextAlign.center, style: s),
          ),
          Expanded(
            flex: 3,
            child: Text('STATUS'.tr, textAlign: TextAlign.end, style: s),
          ),
        ],
      );
    }
    final e = work!;
    final muted = !e.done && !isNow;
    final style = formaText(
      20,
      FontWeight.w700,
      muted ? AppColors.textMuted : AppColors.textPrimary,
    );
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            '$number',
            style: isNow
                ? formaText(20, FontWeight.w800, AppColors.primary)
                : style,
          ),
        ),
        Expanded(
          flex: 4,
          child: Text(
            l10n('${formatKg(e.kg)} kg', '${formatKg(e.kg)} كجم'),
            textAlign: TextAlign.center,
            style: style,
          ),
        ),
        Expanded(
          flex: 3,
          child: Text('${e.reps}', textAlign: TextAlign.center, style: style),
        ),
        Expanded(
          flex: 3,
          child: Text(
            e.done ? 'Done'.tr : (isNow ? 'Now'.tr : 'Next'.tr),
            textAlign: TextAlign.end,
            style: e.done
                ? formaText(17, FontWeight.w600, AppColors.primary)
                : formaText(16, FontWeight.w400, AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}
