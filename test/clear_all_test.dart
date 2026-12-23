import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:twelvestepsapp/agnosticism/models/barrier_power_pair.dart';
import 'package:twelvestepsapp/eighth_step/models/person.dart';
import 'package:twelvestepsapp/evening_ritual/models/reflection_entry.dart';
import 'package:twelvestepsapp/fourth_step/models/i_am_definition.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/gratitude/models/gratitude_entry.dart';
import 'package:twelvestepsapp/morning_ritual/models/morning_ritual_entry.dart';
import 'package:twelvestepsapp/morning_ritual/models/ritual_item.dart';
import 'package:twelvestepsapp/notifications/models/app_notification.dart';
import 'package:twelvestepsapp/notifications/services/notifications_service.dart';
import 'package:twelvestepsapp/shared/pages/data_management_tab_mobile.dart'
    as phone;
import 'package:twelvestepsapp/shared/pages/data_management_tab_windows.dart'
    as desktop;
import 'package:twelvestepsapp/shared/services/local_backup_service.dart';

import 'support/hive_test_harness.dart';

class _TemporaryPaths extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _TemporaryPaths(this.path);
  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;
  @override
  Future<String?> getApplicationSupportPath() async => path;
}

/// "Clear All Entries" on the real page, on phones and on desktop.
void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
  const timezone = MethodChannel('flutter_timezone');

  /// What the phone would ring, by the plugin's id.
  final ringing = <int>{};
  late Directory files;

  setUpAll(AndroidFlutterLocalNotificationsPlugin.registerWith);

  setUp(() async {
    ringing.clear();
    messenger
      ..setMockMethodCallHandler(timezone, (_) async => 'Europe/Copenhagen')
      ..setMockMethodCallHandler(plugin, (call) async {
        final arguments = call.arguments;
        switch (call.method) {
          case 'initialize':
            return true;
          case 'zonedSchedule':
            ringing.add((arguments as Map)['id'] as int);
          case 'cancel':
            ringing.remove(arguments is Map ? arguments['id'] : arguments);
          case 'pendingNotificationRequests':
            return [
              for (final id in ringing)
                {'id': id, 'title': '', 'body': '', 'payload': ''},
            ];
        }
        return null;
      });
    files = await Directory.systemTemp.createTemp('clear_all_');
    PathProviderPlatform.instance = _TemporaryPaths(files.path);
    LocalBackupService.instance.resetLegacyMigrationForTesting();
    await openAllBoxes();

    // Straight into the box: the service would also plan a backup of its own.
    Future<void> remind(AppNotification reminder) =>
        NotificationsService.box.put(reminder.id, reminder);
    await Hive.box<InventoryEntry>(
      'entries',
    ).add(InventoryEntry('Entry', null, null, null, null));
    await Hive.box<IAmDefinition>(
      'i_am_definitions',
    ).add(IAmDefinition(id: 'i-am', name: 'I am'));
    await remind(
      AppNotification(
        notificationId: 1000,
        title: 'Every day',
        body: '',
        enabled: true,
        scheduleType: NotificationScheduleType.daily,
        timeMinutes: 8 * 60,
      ),
    );
    await remind(
      AppNotification(
        notificationId: 2000,
        title: 'Every week',
        body: '',
        enabled: true,
        scheduleType: NotificationScheduleType.weekly,
        timeMinutes: 9 * 60,
        weekdays: [1, 3],
      ),
    );
    await NotificationsService.rescheduleAll();
  });

  tearDown(() async {
    messenger
      ..setMockMethodCallHandler(plugin, null)
      ..setMockMethodCallHandler(timezone, null);
    await closeAllBoxes();
    await files.delete(recursive: true);
  });

  int records() =>
      Hive.box<InventoryEntry>('entries').length +
      Hive.box<IAmDefinition>('i_am_definitions').length +
      Hive.box<Person>('people_box').length +
      Hive.box<ReflectionEntry>('reflections_box').length +
      Hive.box<GratitudeEntry>('gratitude_box').length +
      Hive.box<BarrierPowerPair>('agnosticism_pairs').length +
      Hive.box<RitualItem>('morning_ritual_items').length +
      Hive.box<MorningRitualEntry>('morning_ritual_entries').length +
      Hive.box<AppNotification>('notifications_box').length;

  Box<InventoryEntry> box() => Hive.box<InventoryEntry>('entries');
  final pages = <String, (Widget Function(), String)>{
    'phones': (() => phone.DataManagementTab(box: box()), 'Clear All Entries'),
    'desktop': (() => desktop.DataManagementTab(box: box()), 'Clear'),
  };

  for (final MapEntry(key: name, value: (page, confirm)) in pages.entries) {
    testWidgets('$name: clears everything, reminders too', (tester) async {
      tester.view
        ..physicalSize = const Size(900, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      /// Lets the page work, and goes on until [done] when the disk is slow.
      Future<void> settle([bool Function()? done]) async {
        for (var i = 0; i < 5 || (i < 200 && !(done?.call() ?? true)); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)),
          );
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      /// Runs the button called [label], whose text has to be white.
      Future<void> press(String label, [bool Function()? done]) async {
        final button = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, label).last,
        );
        final style = button.style!;
        expect(style.backgroundColor!.resolve({}), Colors.red);
        expect(style.foregroundColor?.resolve({}), Colors.white);
        await tester.runAsync(() async {
          button.onPressed!(); // Waits for the dialog, so it is not awaited
        });
        await settle(done);
      }

      await tester.runAsync(
        () => tester.pumpWidget(MaterialApp(home: Scaffold(body: page()))),
      );
      await settle();
      expect(records(), 4);
      expect(ringing, {1000, 2001, 2003});

      await press('Clear All Entries');
      expect(records(), 4, reason: 'nothing goes before the person agrees');
      await press(confirm, () => records() == 0 && ringing.isEmpty);

      expect(records(), 0);
      expect(ringing, isEmpty);
      expect(
        files
            .listSync(recursive: true)
            .where((file) => file.path.endsWith('.json')),
        hasLength(1),
        reason: 'the safety backup',
      );
    });
  }
}
