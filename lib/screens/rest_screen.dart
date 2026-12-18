import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/app_locale.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

/// The rest between two sets, on its own screen.
///
/// Counts down from [seconds] and closes itself when the time is up. The user
/// can close it earlier with "Skip rest" (or the back button). Either way the
/// screen simply pops, so the caller just `await`s [RestScreen.show].
class RestScreen extends StatefulWidget {
  final int seconds;

  /// What comes next, shown under the timer (e.g. the exercise name).
  final String? exerciseName;

  /// e.g. "Next: set 3".
  final String? nextLabel;

  const RestScreen({
    super.key,
    required this.seconds,
    this.exerciseName,
    this.nextLabel,
  });

  /// Opens the rest screen and completes when it closes (finished or skipped).
  static Future<void> show(
    BuildContext context, {
    required int seconds,
    String? exerciseName,
    String? nextLabel,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RestScreen(
          seconds: seconds,
          exerciseName: exerciseName,
          nextLabel: nextLabel,
        ),
      ),
    );
  }

  @override
  State<RestScreen> createState() => _RestScreenState();
}

class _RestScreenState extends State<RestScreen> {
  /// Limits for the +10 / -10 buttons (seconds).
  static const _step = 10;
  static const _minRest = 10; // -10 is disabled at or below this
  static const _maxRest = 600; // +10 is disabled at or above this (10 min)

  Timer? _timer;
  // Based on a real end time, so the countdown stays right even if the app
  // was in the background for a while.
  late DateTime _end = DateTime.now().add(Duration(seconds: widget.seconds));
  late int _left = widget.seconds;
  late int _total = widget.seconds;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      final left = (_end.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil();
      if (left <= 0) {
        HapticFeedback.mediumImpact(); // rest is over
        _close();
        return;
      }
      if (left != _left) setState(() => _left = left);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Adds or removes [secs] from the rest, kept between [_minRest] and
  /// [_maxRest]. The minus button never ends the rest by accident
  /// ("Skip rest" is there for that).
  void _adjust(int secs) {
    setState(() {
      // Never go past the limits, even by a few seconds.
      final target = (_left + secs).clamp(_minRest, _maxRest).toInt();
      final change = target - _left;
      if (change == 0) return;
      _end = _end.add(Duration(seconds: change));
      _left = target;
      _total = (_total + change).clamp(_left, _maxRest).toInt();
    });
  }

  void _close() {
    _timer?.cancel();
    if (mounted) Navigator.of(context).pop();
  }

  String _clock(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final total = _total;
    return FormaScaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FormaSquareIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: _close,
              ),
            ),
            const Spacer(),
            Text(
              'REST'.tr,
              style: formaText(
                14,
                FontWeight.w700,
                AppColors.textMuted,
                ls: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _clock(_left),
              style: formaText(88, FontWeight.w900, AppColors.primary),
            ),
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : (_left / total).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: AppColors.track,
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
            if (widget.exerciseName != null || widget.nextLabel != null) ...[
              const SizedBox(height: 32),
              if (widget.nextLabel != null)
                Text(
                  widget.nextLabel!,
                  style: formaText(14, FontWeight.w600, AppColors.textMuted),
                ),
              if (widget.exerciseName != null) ...[
                const SizedBox(height: 4),
                Text(
                  widget.exerciseName!,
                  textAlign: TextAlign.center,
                  style: formaText(22, FontWeight.w800, AppColors.textPrimary),
                ),
              ],
            ],
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: _AdjustButton(
                    label: '-10',
                    onTap: _left <= _minRest ? null : () => _adjust(-_step),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AdjustButton(
                    label: '+10',
                    onTap: _left >= _maxRest ? null : () => _adjust(_step),
                  ),
                ),
              ],
            ),
            const Spacer(),
            FormaSecondaryButton(label: 'Skip rest', onTap: _close),
          ],
        ),
      ),
    );
  }
}

class _AdjustButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _AdjustButton({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: AppColors.surfaceHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Center(
            child: Text(
              l10n('$label s', '$label ث'),
              style: formaText(
                18,
                FontWeight.w800,
                enabled ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
