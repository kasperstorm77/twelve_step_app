import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:twelvestepsapp/notifications/models/app_notification.dart';
import 'package:twelvestepsapp/notifications/services/notifications_service.dart';
import 'package:twelvestepsapp/shared/services/backup_restore_service.dart';
import 'package:twelvestepsapp/shared/services/sync_payload_builder.dart';

import 'support/hive_test_harness.dart';

/// What the phone would ring, by the plugin's id. The plugin keeps this list
/// itself, so it outlives the box: that is what these tests are about.
final _phone = <int, String>{};

Future<Object?> _plugin(MethodCall call) async {
  switch (call.method) {
    case 'initialize':
      return true;
    case 'zonedSchedule':
      final arguments = call.arguments as Map;
      _phone[arguments['id'] as int] = arguments['title'] as String;
      return null;
    case 'cancel':
      final arguments = call.arguments;
      _phone.remove(arguments is Map ? arguments['id'] : arguments);
      return null;
    case 'pendingNotificationRequests':
      return [
        for (final entry in _phone.entries)
          {'id': entry.key, 'title': entry.value, 'body': '', 'payload': ''},
      ];
  }
  throw MissingPluginException(call.method);
}

AppNotification _daily(int id, String title) => AppNotification(
  notificationId: id,
  title: title,
  body: '',
  enabled: true,
  scheduleType: NotificationScheduleType.daily,
  timeMinutes: 8 * 60,
);

AppNotification _weekly(int id, String title, List<int> weekdays) =>
    AppNotification(
      notificationId: id,
      title: title,
      body: '',
      enabled: true,
      scheduleType: NotificationScheduleType.weekly,
      timeMinutes: 9 * 60,
      weekdays: weekdays,
    );

/// A backup taken on a device that holds exactly [reminders].
Future<Map<String, dynamic>> _backupWith(
  List<AppNotification> reminders,
) async {
  final box = NotificationsService.box;
  for (final reminder in reminders) {
    await box.put(reminder.id, reminder);
  }
  final payload = SyncPayloadBuilder.buildPayload();
  await box.clear();
  return payload;
}

Future<RestoreResult> _restore(Map<String, dynamic> payload) =>
    BackupRestoreService.restoreFromPayload(payload, createSafetyBackup: false);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
  const timezone = MethodChannel('flutter_timezone');

  // A test has no device that registers the plugin.
  setUpAll(AndroidFlutterLocalNotificationsPlugin.registerWith);

  setUp(() async {
    _phone.clear();
    messenger.setMockMethodCallHandler(plugin, _plugin);
    messenger.setMockMethodCallHandler(
      timezone,
      (call) async => 'Europe/Copenhagen',
    );
    await openAllBoxes();
  });

  tearDown(() async {
    BackupRestoreService.afterSectionWriteForTest = null;
    messenger.setMockMethodCallHandler(plugin, null);
    messenger.setMockMethodCallHandler(timezone, null);
    await closeAllBoxes();
  });

  test('after a restore the phone rings the restored reminders only', () async {
    final backup = await _backupWith([
      _daily(1000, 'Restored daily'),
      _weekly(2000, 'Restored weekly', [1, 3]),
    ]);
    await NotificationsService.upsert(_daily(3000, 'Old daily'));
    await NotificationsService.upsert(_weekly(4000, 'Old weekly', [2, 5]));
    // A weekly reminder has one id per weekday: its base plus 1 to 7.
    expect(_phone, {3000: 'Old daily', 4002: 'Old weekly', 4005: 'Old weekly'});

    final result = await _restore(backup);

    expect(result.success, isTrue, reason: result.error);
    expect(_phone, {
      1000: 'Restored daily',
      2001: 'Restored weekly',
      2003: 'Restored weekly',
    });
  });

  test('a restore that rolls back leaves the phone as it was', () async {
    final backup = await _backupWith([_daily(1000, 'Restored')]);
    await NotificationsService.upsert(_daily(3000, 'Mine'));
    final before = Map.of(_phone);
    BackupRestoreService.afterSectionWriteForTest = (section) async {
      if (section == 'notifications') throw StateError('injected failure');
    };
    final afterReminders = await _restore(backup);
    BackupRestoreService.afterSectionWriteForTest = (section) async {
      if (section == 'appSettings') throw StateError('injected failure');
    };
    final afterSettings = await _restore(backup);

    expect(afterReminders.success, isFalse);
    expect(afterSettings.success, isFalse);
    expect(NotificationsService.box.values.single.title, 'Mine');
    expect(_phone, before);
  });

  test('a file without reminders leaves them ringing', () async {
    final backup = await _backupWith([])
      ..remove('notifications');
    await NotificationsService.upsert(_daily(3000, 'Mine'));

    final result = await _restore(backup);

    expect(result.success, isTrue, reason: result.error);
    expect(_phone.values, ['Mine']);
  });

  test('a start of the app stops a reminder that is not in the list', () async {
    await NotificationsService.upsert(_daily(3000, 'Mine'));
    _phone[5000] = 'Left by an earlier restore';

    await NotificationsService.rescheduleAll();

    expect(_phone.values, ['Mine']);
    expect(Hive.box<AppNotification>('notifications_box').length, 1);
  });
}
