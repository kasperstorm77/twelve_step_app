import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../shared/localizations.dart';
import '../../shared/services/all_apps_drive_service.dart';
import '../../shared/utils/platform_helper.dart';
import '../models/app_notification.dart';

class NotificationsService {
  static const String notificationsBoxName = 'notifications_box';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  /// The id of the ritual timer's alarm on iOS. Reminders count from 0 up.
  static const _timerAlarmId = -1;

  /// The clock, so that a test can stand on the day before a change of the hour.
  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  static Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    tz.setLocalLocation(await _deviceLocation() ?? tz.getLocation('UTC'));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const linuxInit = LinuxInitializationSettings(defaultActionName: 'Open');

    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
      linux: linuxInit,
    );

    await _plugin.initialize(settings: initSettings);

    _initialized = true;
  }

  /// The device's time zone, or null when it cannot be read or is not known.
  static Future<tz.Location?> _deviceLocation() async {
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      return tz.getLocation(zone.identifier);
    } catch (e) {
      if (kDebugMode) print('NotificationsService: no time zone: $e');
      return null;
    }
  }

  /// Moves the reminders along when the device has changed time zone. The phone
  /// repeats a reminder in the zone it was registered with, so after a flight
  /// it would ring at the old hour until the app is started again.
  static Future<void> followDeviceTimeZone() async {
    if (!_initialized) return; // The start of the app registers them
    final location = await _deviceLocation();
    if (location == null || location == tz.local) return;
    tz.setLocalLocation(location);
    await rescheduleAll();
  }

  static Future<void> requestPermissionsIfNeeded() async {
    if (!PlatformHelper.isMobile) return;

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  static Box<AppNotification> get box =>
      Hive.box<AppNotification>(notificationsBoxName);

  static Future<void> openBox() async {
    if (!Hive.isBoxOpen(notificationsBoxName)) {
      await Hive.openBox<AppNotification>(notificationsBoxName);
    }
  }

  static int generateNotificationId() {
    final rng = Random();
    int id;
    do {
      id = rng.nextInt(1 << 31);
    } while (box.values.any((n) => n.notificationId == id));
    return id;
  }

  /// The next time the clock shows [timeMinutes], on [weekday] when one is
  /// given.
  ///
  /// Counts in calendar days: a day of 24 hours is one hour off when the clock
  /// changes. The phone repeats from the hour it is given here, so a day on
  /// which the change skips the time is passed over.
  static tz.TZDateTime _nextInstance(int timeMinutes, int? weekday) {
    final from = tz.TZDateTime.from(now(), tz.local);
    final time = timeMinutes % Duration.minutesPerDay;
    var day = from.day + (weekday == null ? 0 : (weekday - from.weekday) % 7);
    while (true) {
      final next = tz.TZDateTime(
        tz.local,
        from.year,
        from.month,
        day,
        time ~/ 60,
        time % 60,
      );
      if (next.isAfter(from) && next.hour * 60 + next.minute == time) {
        return next;
      }
      day += weekday == null ? 1 : 7;
    }
  }

  /// Android fixes a channel's sound and vibration when it is made, so each
  /// combination has its own. The ids without a suffix are the oldest ones.
  static AndroidNotificationChannel _channelOf(AppNotification notification) {
    final sound = notification.soundEnabled;
    final vibrate = notification.vibrateEnabled;
    // There is no page here to take the language from.
    final language = Hive.box<dynamic>('settings').get('language') ?? 'en';
    final texts = localizedValues[language] ?? localizedValues['en']!;
    return AndroidNotificationChannel(
      (sound ? 'daily_notifications_sound' : 'daily_notifications_silent') +
          (vibrate ? '' : '_novibrate'),
      [
        texts[sound
            ? 'notifications_channel_sound'
            : 'notifications_channel_silent'],
        if (!vibrate) texts['notifications_channel_no_vibration'],
      ].join(', '),
      importance: Importance.max,
      playSound: sound,
      enableVibration: vibrate,
    );
  }

  static NotificationDetails _details(AppNotification notification) {
    final channel = _channelOf(notification);
    final androidDetails = AndroidNotificationDetails(
      channel.id,
      channel.name,
      importance: channel.importance,
      priority: Priority.high,
      playSound: channel.playSound,
      enableVibration: channel.enableVibration,
      // Works on Android 7 to 9 only. Later versions ask for a permission that
      // the app does not have, and show an ordinary reminder.
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
    );

    // For iOS: presentSound controls whether sound plays
    final iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: notification.soundEnabled,
      // Ensure notifications show even when app is in foreground
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }

  static Future<void> schedule(AppNotification notification) async {
    await cancel(notification);
    await _register(notification);
  }

  /// Hand [notification] to the phone. An id it already holds is replaced, and
  /// a reminder that is showing under that id stays in the shade.
  static Future<void> _register(AppNotification notification) async {
    final slots = _slotsOf(notification);
    if (slots.isEmpty) return;
    try {
      // Making a channel that is there gives it the name of today's language.
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_channelOf(notification));
    } catch (e) {
      if (kDebugMode) print('NotificationsService: channel not named: $e');
    }
    try {
      for (final MapEntry(key: id, value: weekday) in slots.entries) {
        await _plugin.zonedSchedule(
          id: id,
          title: notification.title,
          body: notification.body,
          scheduledDate: _nextInstance(notification.timeMinutes, weekday),
          notificationDetails: _details(notification),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: weekday == null
              ? DateTimeComponents.time
              : DateTimeComponents.dayOfWeekAndTime,
          payload: notification.id,
        );
      }
    } catch (e) {
      if (kDebugMode) print('NotificationsService: scheduling failed: $e');
    }
  }

  /// The plugin ids this reminder rings under now, each with its weekday, or
  /// null for every day. All seven weekdays are one daily reminder, because
  /// iOS keeps no more than 64 in all.
  static Map<int, int?> _slotsOf(AppNotification notification) {
    if (!notification.enabled) return const {};
    final weekdays = notification.weekdays.toSet();
    if (notification.scheduleType == NotificationScheduleType.daily ||
        weekdays.length == 7) {
      return {notification.notificationId: null};
    }
    return {
      for (final weekday in weekdays)
        _derivedNotificationId(notification.notificationId, weekday): weekday,
    };
  }

  static int _derivedNotificationId(int base, int weekday) {
    // Keep IDs stable and distinct: base in high range, offset by weekday.
    // Weekday is 1..7.
    final safeBase = base & 0x7FFFFFF8;
    return safeBase + weekday;
  }

  /// Every plugin id this reminder can be scheduled under.
  static Set<int> _pluginIdsOf(AppNotification notification) => {
    notification.notificationId,
    for (var weekday = 1; weekday <= 7; weekday++)
      _derivedNotificationId(notification.notificationId, weekday),
  };

  static Future<void> cancel(AppNotification notification) async {
    await initialize();

    // After a reinstall the plugin's stored list can be stale, and it throws.
    try {
      for (final id in _pluginIdsOf(notification)) {
        await _plugin.cancel(id: id);
      }
    } catch (e) {
      if (kDebugMode) print('NotificationsService: cancelling failed: $e');
    }
  }

  /// Cancel what the phone still holds that no reminder in the box rings under.
  /// The phone keeps its own schedule, so a reminder a restore replaced would
  /// ring on, and the person could not see or delete it.
  static Future<void> _cancelUnlisted() async {
    try {
      final listed = {
        _timerAlarmId,
        for (final notification in box.values) ..._slotsOf(notification).keys,
      };
      for (final pending in await _plugin.pendingNotificationRequests()) {
        if (!listed.contains(pending.id)) await _plugin.cancel(id: pending.id);
      }
    } catch (e) {
      if (kDebugMode) {
        print('NotificationsService: cancelling old reminders failed: $e');
      }
      // The plugin's stored list can be stale; the listed ones still register.
    }
  }

  /// Make the phone's schedule match the box.
  ///
  /// Registers every reminder again, also one the plugin lists as pending: on
  /// Android that list is the plugin's own and outlives the alarms, which a
  /// force stop removes. It does not cancel them first, because that would take
  /// the reminders the person has not read yet out of the shade.
  static Future<void> rescheduleAll() async {
    await initialize();
    await openBox();
    await _cancelUnlisted();
    for (final notification in box.values.toList()) {
      await _register(notification);
    }
  }

  static Future<void> upsert(AppNotification notification) async {
    await openBox();

    await box.put(notification.id, notification);
    await schedule(notification);
    _triggerSync();
  }

  static Future<void> delete(AppNotification notification) async {
    await openBox();
    await cancel(notification);
    await box.delete(notification.id);
    _triggerSync();
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Has an iPhone ring once at [end], for a ritual timer that ends while the
  /// app is away. False when the person does not allow it.
  static Future<bool> setTimerAlarm({
    required DateTime end,
    required String title,
    required String body,
  }) async {
    try {
      final allowed = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      if (allowed == null || !allowed.isEnabled || !allowed.isSoundEnabled) {
        return false;
      }
      await initialize();
      await _plugin.zonedSchedule(
        id: _timerAlarmId,
        title: title,
        body: body,
        // Not the local time, which comes twice when the clock is set back.
        scheduledDate: tz.TZDateTime.from(end, tz.UTC),
        notificationDetails: const NotificationDetails(
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
          ),
        ),
        // Asked for on every platform, used on Android only.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      return true;
    } catch (e) {
      if (kDebugMode) print('NotificationsService: no timer alarm: $e');
      return false;
    }
  }

  /// Takes the timer's alarm from the iPhone, also one that is shown. True when
  /// it has rung.
  static Future<bool> takeTimerAlarmBack() async {
    try {
      final waiting = await _plugin.pendingNotificationRequests();
      await _plugin.cancel(id: _timerAlarmId);
      return !waiting.any((request) => request.id == _timerAlarmId);
    } catch (e) {
      if (kDebugMode) print('NotificationsService: timer alarm not taken: $e');
      return false;
    }
  }

  /// Whether the phone rings a timer to the minute. Android asks the person.
  static Future<bool> mayRingOnTime() async {
    try {
      return await _android?.canScheduleExactNotifications() ?? true;
    } catch (e) {
      if (kDebugMode) print('NotificationsService: exact alarms unknown: $e');
      return true;
    }
  }

  /// Opens the phone's setting for it.
  static Future<void> requestRingOnTime() async {
    try {
      await _android?.requestExactAlarmsPermission();
    } catch (e) {
      if (kDebugMode) print('NotificationsService: no alarm setting: $e');
    }
  }

  static void _triggerSync() =>
      AllAppsDriveService.instance.scheduleUploadFromBox();
}
