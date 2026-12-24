//main.dart - Flutter Modular Integration
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:window_manager/window_manager.dart';

import 'fourth_step/models/inventory_entry.dart';
import 'fourth_step/models/i_am_definition.dart';
import 'fourth_step/services/inventory_service.dart';
import 'shared/models/app_entry.dart';
import 'eighth_step/models/person.dart';
import 'evening_ritual/models/reflection_entry.dart';
import 'morning_ritual/models/ritual_item.dart';
import 'morning_ritual/models/morning_ritual_entry.dart';
import 'morning_ritual/services/morning_ritual_service.dart';
import 'morning_ritual/services/timer_alarm.dart';
import 'gratitude/models/gratitude_entry.dart';
import 'agnosticism/models/barrier_power_pair.dart';
import 'shared/services/all_apps_drive_service.dart';
import 'fourth_step/services/i_am_service.dart';
import 'shared/app_identity.dart';
import 'shared/utils/platform_helper.dart';
import 'shared/services/app_settings_service.dart';
import 'shared/services/app_switcher_service.dart';
import 'notifications/models/app_notification.dart';
import 'notifications/services/notifications_service.dart';

// Import modular app
import 'app/app_module.dart';
import 'app/app_widget.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final startupTotal = Stopwatch()..start();
  Future<T> timed<T>(String label, Future<T> Function() action) async {
    final sw = Stopwatch()..start();
    final result = await action();
    sw.stop();
    if (kDebugMode) {
      print(
        'startup: $label ${sw.elapsedMilliseconds}ms (total ${startupTotal.elapsedMilliseconds}ms)',
      );
    }
    return result;
  }

  // Initialize window manager for desktop platforms
  if (PlatformHelper.isDesktop) {
    await timed(
      'windowManager.ensureInitialized',
      () => windowManager.ensureInitialized(),
    );

    // The window title is the app's NAME, so it is not translated and not
    // reworded — it must read exactly what the launcher, CFBundleDisplayName
    // and MaterialApp.title read. This used to pick
    // between "Twelve Steps app" and "Tolv Trins app" off the *system* locale,
    // which produced a third and fourth name for the app and could show an
    // English title above a Danish UI.
    final windowOptions = WindowOptions(
      size: const Size(800, 800),
      minimumSize: const Size(400, 400),
      center: true,
      title: appDisplayName,
    );
    await timed(
      'windowManager.waitUntilReadyToShow',
      () => windowManager.waitUntilReadyToShow(windowOptions, () async {
        await windowManager.show();
        await windowManager.focus();
      }),
    );
  }

  // Loads the `intl` date symbols for every locale. Without it, the
  // locale-aware helpers in shared/utils/date_formats.dart throw
  // LocaleDataException the first time a Danish screen formats a date.
  await timed('initializeDateFormatting', () => initializeDateFormatting());

  await timed('Hive.initFlutter', () => Hive.initFlutter());

  Hive.registerAdapter(InventoryEntryAdapter());
  Hive.registerAdapter(InventoryCategoryAdapter());
  Hive.registerAdapter(IAmDefinitionAdapter());
  Hive.registerAdapter(AppEntryAdapter());
  Hive.registerAdapter(PersonAdapter());
  Hive.registerAdapter(ColumnTypeAdapter());
  Hive.registerAdapter(ReflectionEntryAdapter());
  Hive.registerAdapter(ReflectionTypeAdapter());
  Hive.registerAdapter(GratitudeEntryAdapter());
  Hive.registerAdapter(BarrierPowerPairAdapter());
  Hive.registerAdapter(RitualItemTypeAdapter());
  Hive.registerAdapter(RitualItemAdapter());
  Hive.registerAdapter(RitualItemStatusAdapter());
  Hive.registerAdapter(RitualItemRecordAdapter());
  Hive.registerAdapter(MorningRitualEntryAdapter());
  Hive.registerAdapter(NotificationScheduleTypeAdapter());
  Hive.registerAdapter(AppNotificationAdapter());

  /// A box this version cannot read is made anew: an app that does not start
  /// helps nobody, and the backups still hold the data.
  Future<void> openOrRecreate<T>(String name) => timed(name, () async {
    try {
      await Hive.openBox<T>(name);
    } catch (e) {
      if (kDebugMode) print('startup: $name could not be read: $e');
      await Hive.deleteBoxFromDisk(name);
      await Hive.openBox<T>(name);
    }
  });

  await openOrRecreate<InventoryEntry>('entries');
  await openOrRecreate<IAmDefinition>('i_am_definitions');
  await openOrRecreate<Person>('people_box');
  await openOrRecreate<ReflectionEntry>('reflections_box');
  await openOrRecreate<GratitudeEntry>('gratitude_box');
  await openOrRecreate<BarrierPowerPair>('agnosticism_pairs');
  await openOrRecreate<RitualItem>('morning_ritual_items');
  await openOrRecreate<MorningRitualEntry>('morning_ritual_entries');
  await openOrRecreate<AppNotification>(
    NotificationsService.notificationsBoxName,
  );
  await timed('settings', () => Hive.openBox<dynamic>('settings'));

  // Initialize local notifications for mobile platforms and reschedule.
  try {
    await timed(
      'NotificationsService.initialize',
      () => NotificationsService.initialize(),
    );
    await timed(
      'NotificationsService.requestPermissionsIfNeeded',
      () => NotificationsService.requestPermissionsIfNeeded(),
    );
    await timed(
      'NotificationsService.rescheduleAll',
      () => NotificationsService.rescheduleAll(),
    );
  } catch (e) {
    if (kDebugMode) print('startup: Notifications init failed: $e');
  }

  // A timer ends with the app that ran it, and so does its alarm.
  await timed('TimerAlarm.takeBack', TimerAlarm.takeBack);

  // Migration: Assign order values to existing entries (runs once, also called after restore)
  await timed(
    'InventoryService.migrateOrderValues',
    () => InventoryService.migrateOrderValues(),
  );

  // Migration: repair Morning definitions whose sort orders have gaps or
  // duplicates. The shared backup contract requires them contiguous from zero,
  // and a set with a hole is refused wholesale by Emotional Sobriety.
  await timed(
    'MorningRitualService.migrateSortOrders',
    () => MorningRitualService.migrateSortOrders(),
  );

  // Initialize I Am definitions with default value
  await timed(
    'IAmService.initializeDefaults',
    () => IAmService().initializeDefaults(),
  );

  // Check if we should auto-load morning ritual at app startup (only once per day)
  if (AppSettingsService.shouldForceMorningRitual()) {
    if (kDebugMode) {
      print(
        'main: Within morning ritual window (first time today), setting morning ritual as selected app',
      );
    }
    await timed(
      'AppSwitcherService.setSelectedAppId(morningRitual)',
      () => AppSwitcherService.setSelectedAppId(AvailableApps.morningRitual),
    );
    await timed(
      'AppSettingsService.markMorningRitualForced',
      () => AppSettingsService.markMorningRitualForced(),
    );
  }

  startupTotal.stop();
  if (kDebugMode) {
    print('startup: runApp (total ${startupTotal.elapsedMilliseconds}ms)');
  }
  runApp(ModularApp(module: AppModule(), child: const AppWidget()));

  // After the first screen, so a poor connection does not keep the person
  // waiting. AppWidget asks when Drive turns out to have newer data.
  unawaited(AllAppsDriveService.instance.syncWithDrive());
}
