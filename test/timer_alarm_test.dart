import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/morning_ritual/models/ritual_item.dart';
import 'package:twelvestepsapp/morning_ritual/services/timer_alarm.dart';
import 'package:twelvestepsapp/notifications/services/notifications_service.dart';

import 'support/hive_test_harness.dart';

/// What each phone is told to ring for a ritual timer that ends while the app
/// is away. Android rings through `TimerAlarm.kt`, an iPhone by a notification.
void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const android = MethodChannel('dk.stormstyrken.twelvestepsapp/timer_alarm');
  const plugin = MethodChannel('dexterous.com/flutter/local_notifications');

  final end = DateTime.now().add(const Duration(minutes: 10));

  RitualItem timer({String? soundId, bool sound = true, bool vibrate = true}) =>
      RitualItem(
        id: 'timer',
        name: 'Meditation',
        type: RitualItemType.timer,
        durationSeconds: 600,
        sortOrder: 0,
        soundId: soundId,
        soundEnabled: sound,
        vibrateEnabled: vibrate,
      );

  Future<bool?> set(WidgetTester tester, RitualItem item) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    return tester.runAsync(
      () => TimerAlarm.set(tester.element(find.byType(SizedBox)), item, end),
    );
  }

  group('Android', () {
    late Map<dynamic, dynamic> given;
    setUp(() {
      messenger.setMockMethodCallHandler(android, (call) async {
        given = call.arguments as Map;
        return null;
      });
    });
    tearDown(() => messenger.setMockMethodCallHandler(android, null));

    for (final (soundId, sound, vibrate, number) in [
      (null, true, true, 1),
      ('from a later version', true, true, 1),
      ('system_default_alarm', true, false, 1),
      ('system_default_notification', true, true, 2),
      ('system_default_ringtone', true, true, 3),
      ('system_default_ringtone', false, true, 0),
    ]) {
      testWidgets('$soundId, sound $sound, vibration $vibrate', (tester) async {
        final taken = await set(
          tester,
          timer(soundId: soundId, sound: sound, vibrate: vibrate),
        );
        expect(taken, isTrue);
        expect(given, {
          'at': end.millisecondsSinceEpoch,
          'sound': number,
          'vibrate': vibrate,
          'title': 'Meditation',
          'body': 'The timer is done',
          'channel': 'Timer',
        });
      });
    }

    testWidgets('says no when it fails', (tester) async {
      messenger.setMockMethodCallHandler(android, null);
      expect(await set(tester, timer()), isFalse);
      expect(await tester.runAsync(TimerAlarm.takeBack), isFalse);
    });
  });

  group('iPhone', () {
    final held = <int, Map<dynamic, dynamic>>{};
    late bool soundAllowed;

    setUp(() async {
      held.clear();
      soundAllowed = true;
      IOSFlutterLocalNotificationsPlugin.registerWith();
      messenger.setMockMethodCallHandler(plugin, (call) async {
        switch (call.method) {
          case 'zonedSchedule':
            held[(call.arguments as Map)['id'] as int] = call.arguments as Map;
            return null;
          case 'cancel':
            final id = call.arguments;
            held.remove(id is Map ? id['id'] : id);
            return null;
          case 'pendingNotificationRequests':
            return [
              for (final id in held.keys) {'id': id},
            ];
          case 'checkPermissions':
            return {
              'isEnabled': true,
              'isSoundEnabled': soundAllowed,
              'isAlertEnabled': true,
              'isBadgeEnabled': true,
              'isProvisionalEnabled': false,
              'isCriticalEnabled': false,
            };
        }
        return true;
      });
      await openAllBoxes();
    });
    tearDown(() async {
      messenger.setMockMethodCallHandler(plugin, null);
      await closeAllBoxes();
    });

    /// The platform has to be put back inside the test.
    Future<void> onIphone(Future<void> Function() body) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await body();
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }

    testWidgets(
      'keeps the alarm when reminders are registered again',
      (tester) => onIphone(() async {
        expect(await set(tester, timer()), isTrue);
        await tester.runAsync(NotificationsService.rescheduleAll);
        expect(held.keys, [-1]);
        expect(held[-1]!['title'], 'Meditation');
        expect(
          held[-1]!['timeZoneName'],
          'Etc/UTC',
          reason: 'the hour that comes twice is the right one',
        );
        expect(held[-1]!['matchDateTimeComponents'], isNull);
        expect(await tester.runAsync(TimerAlarm.takeBack), isFalse);
        expect(held, isEmpty);
      }),
    );

    testWidgets(
      'has rung when it waits no longer',
      (tester) => onIphone(() async {
        await set(tester, timer());
        held.clear();
        expect(await tester.runAsync(TimerAlarm.takeBack), isTrue);
      }),
    );

    // iOS gives a notification without a sound no vibration either, so nobody
    // would notice it: the app then ends the timer when it is opened.
    testWidgets(
      'takes no timer without sound',
      (tester) => onIphone(() async {
        expect(await set(tester, timer(sound: false)), isFalse);
        expect(held, isEmpty);
      }),
    );

    testWidgets(
      'takes no timer when its sound is not allowed',
      (tester) => onIphone(() async {
        soundAllowed = false;
        expect(await set(tester, timer()), isFalse);
        expect(held, isEmpty);
      }),
    );
  });

  testWidgets('a desktop rings itself', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final taken = await set(tester, timer());
    debugDefaultTargetPlatformOverride = null;
    expect(taken, isFalse);
  });
}
