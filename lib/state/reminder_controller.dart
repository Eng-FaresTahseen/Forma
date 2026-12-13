import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils/reminders.dart';
import '../data/reminder_local_store.dart';

/// Reminder preferences + "remind me later". The Home screen asks
/// [current] for the card to show.
class ReminderController extends ChangeNotifier {
  ReminderController(this._store);
  final ReminderLocalStore _store;

  /// How long a dismissed reminder stays hidden.
  static const snooze = Duration(minutes: 60);

  ReminderSettings _settings = const ReminderSettings();
  final Map<ReminderKind, DateTime> _snoozedUntil = {};
  bool _disposed = false;

  ReminderSettings get settings => _settings;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    _settings = await _store.load();
    notifyListeners();
  }

  Future<void> update(ReminderSettings s) async {
    _settings = s;
    notifyListeners();
    await _store.save(s);
  }

  /// Hides this kind of reminder for [snooze].
  void dismiss(ReminderKind kind, {DateTime? now}) {
    _snoozedUntil[kind] = (now ?? DateTime.now()).add(snooze);
    notifyListeners();
  }

  bool _isSnoozed(ReminderKind kind, DateTime now) {
    final until = _snoozedUntil[kind];
    return until != null && now.isBefore(until);
  }

  /// The one reminder to show now, or null. Water comes first.
  ReminderNudge? current({
    required DateTime now,
    required double drankMl,
    required double goalMl,
    required bool isTrainingDay,
    required bool workoutDone,
    String workoutTitle = 'workout',
  }) {
    final water = hydrationNudge(
      now: now,
      settings: _settings,
      drankMl: drankMl,
      goalMl: goalMl,
    );
    if (water != null && !_isSnoozed(ReminderKind.hydration, now)) return water;

    final workout = workoutNudge(
      now: now,
      settings: _settings,
      isTrainingDay: isTrainingDay,
      done: workoutDone,
      title: workoutTitle,
    );
    if (workout != null && !_isSnoozed(ReminderKind.workout, now)) {
      return workout;
    }
    return null;
  }
}
