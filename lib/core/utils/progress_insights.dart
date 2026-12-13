import 'package:flutter/material.dart';

import '../../models/progress_models.dart';

enum InsightTone { watch, good, info }

class Insight {
  final IconData icon;
  final String title;
  final String message;
  final InsightTone tone;
  const Insight(this.icon, this.title, this.message, this.tone);
}

/// "1.0" -> "1", "78.40" -> "78.4"
String fmt1(double v) {
  final s = v.toStringAsFixed(1);
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

/// Turns raw logs into short, goal-aware insights. Pure Dart, runs on the
/// device: nothing here talks to a server or an AI model.
class ProgressInsights {
  ProgressInsights._();

  static List<WeightEntry> inRange(
    List<WeightEntry> all,
    int days,
    DateTime now,
  ) {
    final from = now.subtract(Duration(days: days));
    return all.where((e) => !e.date.isBefore(from)).toList();
  }

  /// Least-squares weight change in kg per week, or null if there is not
  /// enough data (needs 3+ weigh-ins spanning at least a week).
  static double? slopePerWeek(List<WeightEntry> e) {
    if (e.length < 3) return null;
    final t0 = e.first.date;
    final xs = e.map((w) => w.date.difference(t0).inHours / 24.0).toList();
    if (xs.last < 7) return null;
    final ys = e.map((w) => w.kg).toList();
    final n = xs.length;
    final mx = xs.reduce((a, b) => a + b) / n;
    final my = ys.reduce((a, b) => a + b) / n;
    var cov = 0.0, den = 0.0;
    for (var i = 0; i < n; i++) {
      cov += (xs[i] - mx) * (ys[i] - my);
      den += (xs[i] - mx) * (xs[i] - mx);
    }
    if (den == 0) return null;
    return cov / den * 7;
  }

  /// Moving average to calm day-to-day noise in the chart.
  static List<double> smooth(List<double> v, {int window = 3}) {
    if (v.length < 3) return List.of(v);
    return [
      for (var i = 0; i < v.length; i++)
        () {
          final from = (i - window ~/ 2).clamp(0, v.length - 1).toInt();
          final to = (i + window ~/ 2).clamp(0, v.length - 1).toInt();
          final part = v.sublist(from, to + 1);
          return part.reduce((a, b) => a + b) / part.length;
        }(),
    ];
  }

  static double avg(List<double> v) =>
      v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;

  static double sum(List<double> v) =>
      v.isEmpty ? 0 : v.reduce((a, b) => a + b);

  static List<Insight> generate(
    ProgressData d, {
    required int rangeDays,
    DateTime? now,
    int max = 4,
  }) {
    final today = now ?? DateTime.now();
    final out = <Insight>[];

    // ── Weight vs goal ──
    final entries = inRange(d.weights, rangeDays, today);
    final slope = slopePerWeek(entries);
    if (slope != null) {
      final current = entries.last.kg;
      final pct = slope / current * 100; // % body weight per week
      final rate =
          '${slope >= 0 ? '+' : ''}${slope.toStringAsFixed(2)} kg/week';
      String? eta;
      final target = d.targetWeightKg;
      if (target != null && slope != 0 && (target - current) / slope > 0) {
        final weeks = ((target - current) / slope).ceil();
        if (weeks <= 52) {
          eta =
              ' At this pace you reach ${fmt1(target)} kg in about '
              '$weeks ${weeks == 1 ? 'week' : 'weeks'}.';
        }
      }
      switch (d.goal) {
        case GoalType.buildMuscle:
          if (slope > 0.5) {
            out.add(
              Insight(
                Icons.trending_up_rounded,
                'Gaining fast',
                '$rate. Gaining much faster than ~0.5 kg/week tends to add '
                    'extra fat. A small calorie trim may help.',
                InsightTone.watch,
              ),
            );
          } else if (slope >= 0.1) {
            out.add(
              Insight(
                Icons.trending_up_rounded,
                'Steady gain',
                '$rate is a steady pace for building muscle.${eta ?? ''}',
                InsightTone.good,
              ),
            );
          } else {
            out.add(
              Insight(
                Icons.trending_flat_rounded,
                'Weight is flat',
                'Your weight is not moving. To build muscle you may need a '
                    'few more calories.',
                InsightTone.info,
              ),
            );
          }
        case GoalType.loseFat:
          if (pct < -1) {
            out.add(
              Insight(
                Icons.trending_down_rounded,
                'Losing quickly',
                '$rate is more than 1% of your body weight per week. Make '
                    'sure you are eating enough to keep your strength.',
                InsightTone.watch,
              ),
            );
          } else if (pct <= -0.25) {
            out.add(
              Insight(
                Icons.trending_down_rounded,
                'On track',
                '$rate is a sustainable pace.${eta ?? ''}',
                InsightTone.good,
              ),
            );
          } else {
            out.add(
              Insight(
                Icons.trending_flat_rounded,
                'Weight is flat',
                'No real change yet. A small deficit or a bit more activity '
                    'would get things moving.',
                InsightTone.info,
              ),
            );
          }
        case GoalType.getStronger:
        case GoalType.stayActive:
          if (pct.abs() < 0.5) {
            out.add(
              Insight(
                Icons.balance_rounded,
                'Weight is stable',
                '$rate. Your weight is holding steady.',
                InsightTone.good,
              ),
            );
          } else {
            out.add(
              Insight(
                Icons.show_chart_rounded,
                'Weight is shifting',
                '$rate over this period.',
                InsightTone.info,
              ),
            );
          }
      }
    }

    // ── Consistency ──
    if (d.plannedSessions > 0) {
      final left = d.plannedSessions - d.completedSessions;
      if (left <= 0) {
        out.add(
          Insight(
            Icons.check_circle_outline_rounded,
            'Week complete',
            'You finished all ${d.plannedSessions} planned sessions.',
            InsightTone.good,
          ),
        );
      } else if (d.completedSessions == 0) {
        out.add(
          Insight(
            Icons.event_busy_rounded,
            'No sessions yet',
            '${d.plannedSessions} planned this week. Start with the next one.',
            InsightTone.watch,
          ),
        );
      } else {
        out.add(
          Insight(
            Icons.event_available_rounded,
            '${d.completedSessions} of ${d.plannedSessions} sessions',
            '$left left this week.',
            InsightTone.info,
          ),
        );
      }
    }

    // ── Volume ──
    final vNow = sum(d.volumeThisWeek);
    final vPrev = sum(d.volumePrevWeek);
    if (vPrev > 0 && vNow > 0) {
      final change = (vNow - vPrev) / vPrev * 100;
      if (change >= 10) {
        out.add(
          Insight(
            Icons.bolt_rounded,
            'Volume up ${change.round()}%',
            'You lifted more than last week. Keep sleep and protein up to '
                'recover.',
            InsightTone.good,
          ),
        );
      } else if (change <= -15) {
        out.add(
          Insight(
            Icons.south_east_rounded,
            'Volume down ${change.abs().round()}%',
            'Lighter than last week. Fine for a deload, otherwise try to add '
                'a set or two.',
            InsightTone.watch,
          ),
        );
      }
    }

    // ── Nutrition ──
    if (d.proteinLast7.isNotEmpty && d.proteinTarget > 0) {
      final a = avg(d.proteinLast7);
      final ratio = a / d.proteinTarget;
      if (ratio < 0.85) {
        out.add(
          Insight(
            Icons.egg_alt_rounded,
            'Protein is low',
            'Averaging ${a.round()} g against a ${d.proteinTarget.round()} g '
                'target. One extra protein meal a day closes most of it.',
            InsightTone.watch,
          ),
        );
      } else if (ratio >= 0.95) {
        out.add(
          Insight(
            Icons.egg_alt_rounded,
            'Protein on target',
            'Averaging ${a.round()} g a day this week.',
            InsightTone.good,
          ),
        );
      }
    }
    if (d.waterLast7.isNotEmpty && d.waterGoalL > 0) {
      final a = avg(d.waterLast7);
      if (a / d.waterGoalL < 0.8) {
        out.add(
          Insight(
            Icons.water_drop_rounded,
            'Drink more water',
            'Averaging ${fmt1(a)} L against a ${fmt1(d.waterGoalL)} L goal.',
            InsightTone.watch,
          ),
        );
      }
    }

    // ── Lifts: PRs and plateaus ──
    for (final lift in d.lifts) {
      final s = lift.sessions;
      if (s.length < 2) continue;
      final last = s.last.e1rm;
      final bestBefore = s
          .sublist(0, s.length - 1)
          .map((e) => e.e1rm)
          .reduce((a, b) => a > b ? a : b);
      if (last > bestBefore * 1.005) {
        out.add(
          Insight(
            Icons.emoji_events_outlined,
            'New best: ${lift.name}',
            'Estimated 1RM ${fmt1(last)} kg, up ${fmt1(last - bestBefore)} kg.',
            InsightTone.good,
          ),
        );
      } else if (s.length >= 4) {
        final recent = s.sublist(s.length - 4).map((e) => e.e1rm).toList();
        final hi = recent.reduce((a, b) => a > b ? a : b);
        final lo = recent.reduce((a, b) => a < b ? a : b);
        if ((hi - lo) / avg(recent) <= 0.01) {
          out.add(
            Insight(
              Icons.horizontal_rule_rounded,
              '${lift.name} has stalled',
              'No change over 4 sessions. Try one extra rep, a small weight '
                  'jump, or a short deload.',
              InsightTone.watch,
            ),
          );
        }
      }
    }

    // Problems first, then wins, then neutral info.
    out.sort((a, b) => a.tone.index.compareTo(b.tone.index));
    return out.take(max).toList();
  }
}
