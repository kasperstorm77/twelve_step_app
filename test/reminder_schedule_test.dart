import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/notifications/models/app_notification.dart';
import 'package:twelvestepsapp/notifications/pages/notifications_home.dart';
import 'package:twelvestepsapp/notifications/services/notifications_service.dart';

import 'support/hive_test_harness.dart';

/// What the phone holds, by the plugin's id: the arguments it was given.
final _phone = <int, Map>{};

/// The ids whose reminder is showing in the notification shade.
final _shade = <int>{};

/// The name of each channel in the phone's settings, by its id.
final _channelNames = <String, String>{};

/// How often the phone was given a reminder.
var _registered = 0;

String _deviceZone = 'Europe/Copenhagen';

Future<Object?> _plugin(MethodCall call) async {
  final arguments = call.arguments;
  switch (call.method) {
    case 'initialize':
      return true;
    case 'zonedSchedule':
      _registered++;
      _phone[(arguments as Map)['id'] as int] = arguments;
      return null;
    case 'createNotificationChannel':
      _channelNames[(arguments as Map)['id'] as String] =
          arguments['name'] as String;
      return null;
    case 'cancel':
      // The real one takes the shown reminder away too, on both platforms.
      final id = arguments is Map ? arguments['id'] : arguments;
      _phone.remove(id);
      _shade.remove(id);
      return null;
    case 'pendingNotificationRequests':
      return [
        for (final MapEntry(key: id, value: held) in _phone.entries)
          {
            'id': id,
            'title': held['title'],
            'body': held['body'],
            'payload': held['payload'],
          },
      ];
  }
  throw MissingPluginException(call.method);
}

AppNotification _reminder({
  int id = 1000,
  int hour = 8,
  int minute = 0,
  List<int>? weekdays,
  bool vibrate = true,
  bool sound = true,
  bool enabled = true,
}) => AppNotification(
  notificationId: id,
  title: 'Reminder',
  body: '',
  enabled: enabled,
  scheduleType: weekdays == null
      ? NotificationScheduleType.daily
      : NotificationScheduleType.weekly,
  timeMinutes: hour * 60 + minute,
  weekdays: weekdays,
  vibrateEnabled: vibrate,
  soundEnabled: sound,
);

String _time(int id) => _phone[id]!['scheduledDateTime'] as String;
Map _android(int id) => _phone[id]!['platformSpecifics'] as Map;

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
  const timezone = MethodChannel('flutter_timezone');

  setUpAll(initializeDateFormatting);
  setUpAll(AndroidFlutterLocalNotificationsPlugin.registerWith);

  setUp(() async {
    _phone.clear();
    _shade.clear();
    _channelNames.clear();
    _registered = 0;
    messenger.setMockMethodCallHandler(plugin, _plugin);
    messenger.setMockMethodCallHandler(timezone, (_) async => _deviceZone);
    await openAllBoxes();
  });

  tearDown(() async {
    NotificationsService.now = DateTime.now;
    messenger.setMockMethodCallHandler(plugin, null);
    messenger.setMockMethodCallHandler(timezone, null);
    await closeAllBoxes();
  });

  /// Puts the clock at [utc]; Copenhagen is one or two hours ahead.
  void at(DateTime utc) => NotificationsService.now = () => utc;

  group('the clock changes in Copenhagen', () {
    // Both platforms repeat from the hour they are given, so one hour off here
    // stays one hour off until the app is started again.
    test('spring: a daily reminder keeps its hour', () async {
      at(DateTime.utc(2027, 3, 27, 8)); // Saturday 09:00, changes on Sunday
      await NotificationsService.upsert(_reminder());
      expect(_time(1000), '2027-03-28T08:00:00');
    });

    test('autumn: a daily reminder keeps its hour', () async {
      at(DateTime.utc(2027, 10, 30, 7)); // Saturday 09:00, changes on Sunday
      await NotificationsService.upsert(_reminder());
      expect(_time(1000), '2027-10-31T08:00:00');
    });

    test('spring: a weekly reminder keeps its hour', () async {
      at(DateTime.utc(2027, 3, 25, 8)); // Thursday
      await NotificationsService.upsert(_reminder(weekdays: [1, 4, 6]));
      expect(_time(1001), '2027-03-29T08:00:00');
      expect(_time(1004), '2027-04-01T08:00:00', reason: '08:00 is over today');
      expect(_time(1006), '2027-03-27T08:00:00');
    });

    test('autumn: a weekly reminder keeps its hour', () async {
      at(DateTime.utc(2027, 10, 28, 7)); // Thursday
      await NotificationsService.upsert(_reminder(weekdays: [1, 4, 6]));
      expect(_time(1001), '2027-11-01T08:00:00');
      expect(_time(1004), '2027-11-04T08:00:00', reason: '08:00 is over today');
      expect(_time(1006), '2027-10-30T08:00:00');
    });

    test('a time that the change skips is not moved for good', () async {
      at(DateTime.utc(2027, 3, 27, 8));
      await NotificationsService.upsert(_reminder(hour: 2, minute: 30));
      await NotificationsService.upsert(
        _reminder(id: 2000, hour: 2, minute: 30, weekdays: [7]),
      );
      expect(_time(1000), endsWith('T02:30:00'));
      expect(_time(2007), '2027-04-04T02:30:00');
    });
  });

  test('a reminder later today is not put off to tomorrow', () async {
    at(DateTime.utc(2027, 6, 7, 5)); // Monday 07:00
    await NotificationsService.upsert(_reminder());
    await NotificationsService.upsert(_reminder(id: 2000, weekdays: [1]));
    expect(_time(1000), '2027-06-07T08:00:00');
    expect(_time(2001), '2027-06-07T08:00:00');
  });

  test('the channels are named in the language of the app', () async {
    await NotificationsService.upsert(_reminder());
    expect(_channelNames, {
      'daily_notifications_sound': 'Reminders with sound',
    });

    await Hive.box<dynamic>('settings').put('language', 'da');
    await NotificationsService.upsert(_reminder(sound: false, vibrate: false));
    expect(
      _channelNames['daily_notifications_silent_novibrate'],
      'Påmindelser uden lyd, uden vibration',
    );
  });

  test('vibration and sound each have their own channel', () async {
    // Android fixes both when it makes the channel, so reminders that differ
    // cannot share one. The first two ids are on people's phones already.
    final channels = {
      (true, true): 'daily_notifications_sound',
      (true, false): 'daily_notifications_silent',
      (false, true): 'daily_notifications_sound_novibrate',
      (false, false): 'daily_notifications_silent_novibrate',
    };
    for (final MapEntry(key: (vibrate, sound), value: channel)
        in channels.entries) {
      await NotificationsService.upsert(
        _reminder(vibrate: vibrate, sound: sound),
      );
      expect(_android(1000)['channelId'], channel);
      expect(_android(1000)['enableVibration'], vibrate);
      expect(_android(1000)['playSound'], sound);
    }
  });

  group('a start of the app', () {
    test('leaves the reminders in the shade', () async {
      await NotificationsService.upsert(_reminder());
      await NotificationsService.upsert(_reminder(id: 2000, weekdays: [1, 3]));
      _shade.addAll([1000, 2003]);

      await NotificationsService.rescheduleAll();

      expect(_shade, {1000, 2003});
      expect(_phone.keys, unorderedEquals([1000, 2001, 2003]));
    });

    test('registers again what the phone lost', () async {
      await NotificationsService.upsert(_reminder());
      _registered = 0;
      // The plugin's list outlives the alarms, so it says nothing is missing.
      await NotificationsService.rescheduleAll();
      expect(_registered, 1);
    });

    test('cancels weekdays and reminders that are switched off', () async {
      final weekly = _reminder(weekdays: [1, 3]);
      await NotificationsService.upsert(weekly);
      await NotificationsService.upsert(_reminder(id: 2000));
      final box = NotificationsService.box;
      await box.put(weekly.id, weekly.copyWith(weekdays: [3]));
      final daily = box.values.firstWhere((n) => n.notificationId == 2000);
      await box.put(daily.id, daily.copyWith(enabled: false));

      await NotificationsService.rescheduleAll();

      expect(_phone.keys, [1003]);
    });
  });

  group('all seven weekdays', () {
    test('take one place on the phone, not seven', () async {
      // iOS keeps 64 in all.
      await NotificationsService.upsert(
        _reminder(weekdays: [1, 2, 3, 4, 5, 6, 7]),
      );
      expect(_phone.keys, [1000]);
      expect(
        _phone[1000]!['matchDateTimeComponents'],
        DateTimeComponents.time.index,
      );
    });

    test('leave nothing behind when the days change', () async {
      final every = _reminder(weekdays: [1, 2, 3, 4, 5, 6, 7]);
      await NotificationsService.upsert(every);
      final some = every.copyWith(weekdays: [2, 5]);
      await NotificationsService.upsert(some);
      expect(_phone.keys, unorderedEquals([1002, 1005]));
      await NotificationsService.upsert(
        some.copyWith(weekdays: [1, 2, 3, 4, 5, 6, 7]),
      );
      expect(_phone.keys, [1000]);
    });
  });

  test('weekdays that do not exist are ignored', () async {
    final read = AppNotification.fromJson({
      ..._reminder(weekdays: [2]).toJson(),
      'weekdays': [0, 2, 8],
    });
    expect(read.weekdays, [2]);

    await NotificationsService.upsert(read);
    expect(_phone.keys, [1002]);
  });

  group('the device changes time zone', () {
    tearDown(() async {
      _deviceZone = 'Europe/Copenhagen';
      await NotificationsService.followDeviceTimeZone();
    });

    test(
      'the reminders follow, and nothing is done without a change',
      () async {
        at(DateTime.utc(2027, 6, 7, 16)); // 18:00, and 12:00 in New York
        await NotificationsService.upsert(_reminder());
        expect(_phone[1000]!['timeZoneName'], 'Europe/Copenhagen');
        _registered = 0;

        await NotificationsService.followDeviceTimeZone();
        expect(_registered, 0);

        _deviceZone = 'America/New_York';
        await NotificationsService.followDeviceTimeZone();
        expect(_registered, 1);
        expect(_phone[1000]!['timeZoneName'], 'America/New_York');
        expect(_time(1000), '2027-06-08T08:00:00');
      },
    );

    test('a zone the app does not know changes nothing', () async {
      await NotificationsService.upsert(_reminder());
      _registered = 0;
      _deviceZone = 'Nowhere/Land';
      await NotificationsService.followDeviceTimeZone();
      expect(_registered, 0);
      expect(_phone[1000]!['timeZoneName'], 'Europe/Copenhagen');
    });
  });

  for (final (platform, shown) in [
    (TargetPlatform.android, findsOneWidget),
    (TargetPlatform.iOS, findsNothing),
  ]) {
    testWidgets('the vibrate switch on ${platform.name}', (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      await tester.pumpWidget(const MaterialApp(home: NotificationsHome()));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(SwitchListTile, 'Sound'), findsOneWidget);
      expect(find.widgetWithText(SwitchListTile, 'Vibrate'), shown);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
