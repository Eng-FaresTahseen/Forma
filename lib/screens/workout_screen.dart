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
}

/// Design page 3: active exercise (Barbell Bench Press) with rest timer.
class WorkoutScreen extends StatefulWidget {
  final String exercise;
  final String muscles;
  final int exerciseIndex;
  final int exerciseCount;
  final int restTotalSeconds;
  final int restRemainingSeconds;
  final List<SetEntry> sets;
  final VoidCallback? onBack;
  final VoidCallback? onLogSet;
  final VoidCallback? onSwap;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const WorkoutScreen({
    super.key,
    this.exercise = 'Barbell Bench Press',
    this.muscles = 'Chest · Triceps · Barbell',
    this.exerciseIndex = 2,
    this.exerciseCount = 6,
    this.restTotalSeconds = 120,
    this.restRemainingSeconds = 72,
    this.sets = const [
      SetEntry(1, '60 kg', 10, SetStatus.done),
      SetEntry(2, '60 kg', 10, SetStatus.done),
      SetEntry(3, '62.5 kg', 8, SetStatus.now),
      SetEntry(4, '62.5 kg', 8, SetStatus.next),
    ],
    this.onBack,
    this.onLogSet,
    this.onSwap,
    this.onNavTap,
    this.navIndex = 1,
  });

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  late int _remaining = widget.restRemainingSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 0) {
        _timer?.cancel();
        return;
      }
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

  int get _currentSet {
    final now = widget.sets.where((s) => s.status == SetStatus.now);
    return now.isEmpty ? widget.sets.length : now.first.number;
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.restTotalSeconds == 0
        ? 0.0
        : _remaining / widget.restTotalSeconds;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  Row(
                    children: [
                      Material(
                        color: AppColors.surfaceHigh,
                        borderRadius: BorderRadius.circular(22),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: widget.onBack ?? () => Navigator.maybePop(context),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 22, vertical: 18),
                            child: Text('Back',
                                style: formaText(
                                    18, FontWeight.w500, AppColors.textPrimary)),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                          'Exercise ${widget.exerciseIndex} of ${widget.exerciseCount}',
                          style: formaText(
                              18, FontWeight.w400, AppColors.textMuted)),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(widget.exercise,
                      style: formaText(34, FontWeight.w800, AppColors.textPrimary,
                          ls: -0.5)),
                  const SizedBox(height: 2),
                  Text(widget.muscles,
                      style: formaText(18, FontWeight.w400, AppColors.textMuted)),
                  const SizedBox(height: 18),

                  // Rest timer
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      children: [
                        Text('Rest timer',
                            style: formaText(
                                18, FontWeight.w400, AppColors.textMuted)),
                        const SizedBox(height: 10),
                        Text(_clock,
                            style: formaText(
                                76, FontWeight.w900, AppColors.primary)),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress.clamp(0.0, 1.0),
                            minHeight: 10,
                            backgroundColor: AppColors.surfaceHigh,
                            valueColor:
                                const AlwaysStoppedAnimation(AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Sets table
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      children: [
                        const _SetRow.header(),
                        const SizedBox(height: 18),
                        for (final s in widget.sets) ...[
                          _SetRow(entry: s),
                          const SizedBox(height: 18),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FormaPrimaryButton(
                      label: 'Log set $_currentSet', onTap: widget.onLogSet),
                  const SizedBox(height: 16),
                  Material(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(26),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(26),
                      onTap: widget.onSwap,
                      child: SizedBox(
                        height: 76,
                        width: double.infinity,
                        child: Center(
                          child: Text('No bench? Swap for a similar exercise',
                              style: formaText(
                                  17, FontWeight.w400, AppColors.textPrimary)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _FlatNav(currentIndex: widget.navIndex, onTap: widget.onNavTap),
          ],
        ),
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
      final s = formaText(17, FontWeight.w400, AppColors.textMuted);
      return Row(children: [
        Expanded(flex: 2, child: Text('Set', style: s)),
        Expanded(flex: 4, child: Text('Weight', textAlign: TextAlign.center, style: s)),
        Expanded(flex: 3, child: Text('Reps', textAlign: TextAlign.center, style: s)),
        Expanded(flex: 3, child: Text('Done', textAlign: TextAlign.right, style: s)),
      ]);
    }

    final e = entry!;
    final isNow = e.status == SetStatus.now;
    final isDone = e.status == SetStatus.done;
    final isNext = e.status == SetStatus.next;

    final size = isNext ? 20.0 : 22.0;
    final weight = isNow ? FontWeight.w800 : (isNext ? FontWeight.w400 : FontWeight.w500);
    final color = isNext ? AppColors.textMuted : AppColors.textPrimary;
    final style = formaText(size, weight, color);

    final statusText = isDone ? 'Done' : (isNow ? 'Now' : 'Next');
    final statusStyle = isDone
        ? formaText(22, FontWeight.w500, AppColors.primary)
        : formaText(20, FontWeight.w400, AppColors.textMuted);

    return Row(children: [
      Expanded(
        flex: 2,
        child: Text('${e.number}',
            style: isNow
                ? formaText(size, FontWeight.w800, AppColors.primary)
                : style),
      ),
      Expanded(flex: 4, child: Text(e.weight, textAlign: TextAlign.center, style: style)),
      Expanded(flex: 3, child: Text('${e.reps}', textAlign: TextAlign.center, style: style)),
      Expanded(
          flex: 3,
          child: Text(statusText, textAlign: TextAlign.right, style: statusStyle)),
    ]);
  }
}

/// Flat bottom bar used only by this screen in the design
/// (Home / Workout / Coach / Groups / Progress, with a dot above the active tab).
class _FlatNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;
  const _FlatNav({required this.currentIndex, this.onTap});

  static const _labels = ['Home', 'Workout', 'Coach', 'Groups', 'Progress'];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 18),
      child: Row(
        children: List.generate(_labels.length, (i) {
          final selected = i == currentIndex;
          return Expanded(
            child: InkWell(
              onTap: () => onTap?.call(i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _labels[i],
                    style: formaText(
                        17,
                        selected ? FontWeight.w800 : FontWeight.w400,
                        selected ? AppColors.primary : AppColors.textMuted),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
