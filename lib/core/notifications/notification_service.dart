import '../l10n/app_locale.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../utils/reminder_schedule.dart';
import '../utils/reminders.dart';

/// Real system notifications (they arrive when Forma is closed).
///
/// Screens never use the plugin. They call this class through the shell.
/// Every method is safe to call on an unsupported platform or when the plugin
/// is missing (tests, web, desktop): it simply does nothing.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  String? _lastSignature;

  /// Calls run one after another so a cancel never overlaps a schedule.
  Future<void> _tail = Future.value();

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Sets up the plugin and the phone's time zone. Safe to call many times.
  Future<void> init() async {
    if (_ready || !_supported) return;
    try {
      tz.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // Permission is asked from the Notifications screen, not at start-up.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('NotificationService.init failed: $e');
      _ready = false;
    }
  }

  /// True when the user allowed notifications for Forma.
  Future<bool> isPermitted() async {
    await init();
    if (!_ready) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.areNotificationsEnabled() ??
            false;
      }
      final options = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      return options?.isEnabled ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Shows the system permission prompt (Android 13+ and iOS). Returns whether
  /// notifications are allowed afterwards. Once the user has refused twice the
  /// OS stops showing the prompt and they must use the phone's settings.
  Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.requestNotificationsPermission() ??
            false;
      }
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Makes the phone's scheduled notifications match [items]. Skips the work
  /// when nothing changed since the last call, unless [force] is true (use it
  /// after the permission changed).
  Future<void> apply(List<PlannedNotification> items, {bool force = false}) {
    final signature = (items.map((i) => i.signature).toList()..sort()).join(
      ';',
    );
    _tail = _tail.then((_) async {
      if (!force && signature == _lastSignature) return;
      await init();
      if (!_ready) return;
      try {
        await _plugin.cancelAllPendingNotifications();
        if (items.isNotEmpty && await isPermitted()) {
          for (final i in items) {
            await _schedule(i);
          }
        }
        _lastSignature = signature;
      } catch (e) {
        debugPrint('NotificationService.apply failed: $e');
        _lastSignature = null; // try again next time
      }
    });
    return _tail;
  }

  /// Removes every scheduled notification (use when the user logs out).
  Future<void> cancelAll() {
    _tail = _tail.then((_) async {
      await init();
      if (!_ready) return;
      try {
        await _plugin.cancelAllPendingNotifications();
      } catch (_) {}
      _lastSignature = null;
    });
    return _tail;
  }

  Future<void> _schedule(PlannedNotification i) {
    final water = i.kind == ReminderKind.hydration;
    return _plugin.zonedSchedule(
      id: i.id,
      title: i.title,
      body: i.body,
      scheduledDate: tz.TZDateTime.from(i.firstAt, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          water ? 'forma_hydration' : 'forma_workout',
          water ? 'Hydration reminders'.tr : 'Workout reminders'.tr,
          channelDescription: water
              ? 'Reminds you to drink water during the day'.tr
              : 'Reminds you about your planned workout'.tr,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      // Inexact: no special "alarms" permission is needed; delivery can be a
      // few minutes late, which is fine for reminders.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: i.weekly
          ? DateTimeComponents.dayOfWeekAndTime
          : DateTimeComponents.time,
    );
  }
}
