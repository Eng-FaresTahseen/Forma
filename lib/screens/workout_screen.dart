import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

enum SetStatus { done, now, next }

class SetEntry {
  final int number;
  final String weight;
  final int reps;
  final SetStatus status;
  const SetEntry(this.number, this.weight, this.reps, this.status);

  SetEntry withStatus(SetStatus s) => SetEntry(number, weight, reps, s);
}

/// Design page 11: active workout (Barbell Bench Press) with rest timer.
class WorkoutScreen extends StatefulWidget {
  final String exercise;
  final String muscles;
  final int exerciseIndex;
  final int exerciseCount;
  final int progressSegments;
  final int progressDone;
  final int restTotalSeconds;
  final int restRemainingSeconds;
  final List<SetEntry> sets;
  final VoidCallback? onBack;
  final VoidCallback? onFinish;
  final VoidCallback? onExerciseDone;
  final VoidCallback? onLogSet;
  final VoidCallback? onSwap;

  const WorkoutScreen({
    super.key,
    this.exercise = 'Barbell Bench Press',
    this.muscles = 'Chest · Triceps · Barbell',
    this.exerciseIndex = 2,
    this.exerciseCount = 6,
    this.progressSegments = 3,
    this.progressDone = 1,
    this.restTotalSeconds = 120,
    this.restRemainingSeconds = 72,
    this.sets = const [
      SetEntry(1, '60 kg', 10, SetStatus.done),
      SetEntry(2, '60 kg', 10, SetStatus.done),
      SetEntry(3, '62.5 kg', 8, SetStatus.now),
      SetEntry(4, '62.5 kg', 8, SetStatus.next),
    ],
    this.onBack,
    this.onFinish,
    this.onExerciseDone,
    this.onLogSet,
    this.onSwap,
  });

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  late int _remaining = widget.restRemainingSeconds;
  late final List<SetEntry> _sets = List.of(widget.sets);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 0) return;
      setState(() => _remaining--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _clock {
    final m = (_remaining ~/ 60).toString().padLeft(2, '0');
    final s = (_remaining % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  int get _nowIndex => _sets.indexWhere((s) => s.status == SetStatus.now);

  void _logSet() {
    final i = _nowIndex;
    if (i == -1) {
      (widget.onExerciseDone ?? widget.onFinish)?.call();
      return;
    }
    setState(() {
      _sets[i] = _sets[i].withStatus(SetStatus.done);
      if (i + 1 < _sets.length) {
        _sets[i + 1] = _sets[i + 1].withStatus(SetStatus.now);
      }
      _remaining = widget.restTotalSeconds; // restart rest timer
    });
    widget.onLogSet?.call();
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.restTotalSeconds == 0
        ? 0.0
        : _remaining / widget.restTotalSeconds;
    final i = _nowIndex;
    final label = i == -1 ? 'Finish exercise' : 'Log set ${_sets[i].number}';

    return FormaScaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Row(
            children: [
              FormaSquareIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: widget.onBack ?? () => Navigator.maybePop(context),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    'Exercise ${widget.exerciseIndex} of ${widget.exerciseCount}',
                    style: formaText(16, FontWeight.w400, AppColors.textMuted),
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
                  onTap: widget.onFinish,
                  child: SizedBox(
                    height: 48,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Center(
                        child: Text('Finish',
                            style: formaText(
                                16, FontWeight.w800, AppColors.textPrimary)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(widget.progressSegments, (n) {
              return Expanded(
                child: Container(
                  height: 6,
                  margin: EdgeInsets.only(left: n == 0 ? 0 : 10),
                  decoration: BoxDecoration(
                    color: n < widget.progressDone ? AppColors.primary : AppColors.track,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 22),
          Text(widget.exercise,
              style: formaText(36, FontWeight.w800, AppColors.textPrimary,
                  ls: -0.5)),
          const SizedBox(height: 2),
          Text(widget.muscles,
              style: formaText(16, FontWeight.w400, AppColors.textMuted)),
          const SizedBox(height: 18),

          // Rest timer
          FormaPanel(
            highlighted: true,
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            child: Column(
              children: [
                Text('REST',
                    style: formaText(13, FontWeight.w700, AppColors.textMuted,
                        ls: 1.2)),
                const SizedBox(height: 8),
                Text(_clock,
                    style: formaText(76, FontWeight.w900, AppColors.primary)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: AppColors.track,
                    valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Sets table
          FormaPanel(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
            child: Column(
              children: [
                const _SetRow.header(),
                const SizedBox(height: 16),
                for (final s in _sets) ...[
                  _SetRow(entry: s),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          FormaPrimaryButton(label: label, onTap: _logSet),
          const SizedBox(height: 14),
          FormaSecondaryButton(label: 'Swap exercise', onTap: widget.onSwap),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  final SetEntry? entry;
  final bool isHeader;
  const _SetRow({required SetEntry this.entry}) : isHeader = false;
  const _SetRow.header()
      : entry = null,
        isHeader = true;

  @override
  Widget build(BuildContext context) {
    if (isHeader) {
      final s = formaText(13, FontWeight.w700, AppColors.textMuted, ls: 1.2);
      return Row(children: [
        Expanded(flex: 2, child: Text('SET', style: s)),
        Expanded(
            flex: 4,
            child: Text('WEIGHT', textAlign: TextAlign.center, style: s)),
        Expanded(
            flex: 3,
            child: Text('REPS', textAlign: TextAlign.center, style: s)),
        Expanded(
            flex: 3,
            child: Text('STATUS', textAlign: TextAlign.right, style: s)),
      ]);
    }

    final e = entry!;
    final isNow = e.status == SetStatus.now;
    final isDone = e.status == SetStatus.done;
    final isNext = e.status == SetStatus.next;

    final style = formaText(
        22, FontWeight.w700, isNext ? AppColors.textMuted : AppColors.textPrimary);
    final statusStyle = isDone
        ? formaText(20, FontWeight.w500, AppColors.primary)
        : formaText(18, FontWeight.w400, AppColors.textMuted);

    return Row(children: [
      Expanded(
        flex: 2,
        child: Text('${e.number}',
            style: isNow
                ? formaText(22, FontWeight.w800, AppColors.primary)
                : style),
      ),
      Expanded(
          flex: 4,
          child: Text(e.weight, textAlign: TextAlign.center, style: style)),
      Expanded(
          flex: 3,
          child: Text('${e.reps}', textAlign: TextAlign.center, style: style)),
      Expanded(
        flex: 3,
        child: Text(isDone ? 'Done' : (isNow ? 'Now' : 'Next'),
            textAlign: TextAlign.right, style: statusStyle),
      ),
    ]);
  }
}