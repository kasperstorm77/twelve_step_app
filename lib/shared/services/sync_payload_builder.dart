import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../fourth_step/models/inventory_entry.dart';
import '../../fourth_step/models/i_am_definition.dart';
import '../../eighth_step/models/person.dart';
import '../../evening_ritual/models/reflection_entry.dart';
import '../../morning_ritual/models/ritual_item.dart';
import '../../morning_ritual/models/morning_ritual_entry.dart';
import '../../gratitude/models/gratitude_entry.dart';
import '../../agnosticism/models/barrier_power_pair.dart';
import '../../notifications/models/app_notification.dart';
import 'app_settings_service.dart';

// --------------------------------------------------------------------------
// Sync Payload Builder - Centralized JSON Export
// --------------------------------------------------------------------------
//
// Single source of truth for building the Drive sync JSON payload.
// Used by AllAppsDriveService for both immediate and debounced uploads.
// --------------------------------------------------------------------------

/// Centralized builder for sync/export JSON payload.
/// Single source of truth for schema version and field mapping.
class SyncPayloadBuilder {
  /// Stable application origin for every JSON, local, safety, and Drive backup.
  static const String productId = 'twelve-steps';

  /// Current schema version for sync JSON format
  static const String schemaVersion = '8.0';

  /// Build the complete export payload from all Hive boxes.
  ///
  /// Returns a Map that can be encoded to JSON.
  static Map<String, dynamic> buildPayload() {
    final now = DateTime.now().toUtc();

    return {
      'product': productId,
      'version': schemaVersion,
      'exportDate': now.toIso8601String(),
      'lastModified': now.toIso8601String(),
      'iAmDefinitions': _exportIAmDefinitions(),
      'entries': _exportEntries(),
      'people': _exportPeople(),
      'reflections': _exportReflections(),
      'gratitude': _exportGratitude(),
      'agnosticism': _exportAgnosticism(),
      'morningRitualItems': _exportMorningRitualItems(),
      'morningRitualEntries': _exportMorningRitualEntries(),
      'notifications': _exportNotifications(),
      'appSettings': AppSettingsService.exportForSync(),
    };
  }

  /// Build and serialize to JSON string
  static String buildJsonString() => json.encode(buildPayload());

  /// Whether the person has written anything. The "I Am" list does not count,
  /// because every installation starts with one.
  static bool get hasData =>
      Hive.box<InventoryEntry>('entries').isNotEmpty ||
      Hive.box<Person>('people_box').isNotEmpty ||
      // Evening Ritual stores the middle of its slider when it is only opened.
      Hive.box<ReflectionEntry>(
        'reflections_box',
      ).values.any((entry) => entry.thinkingFocus != 5) ||
      Hive.box<GratitudeEntry>('gratitude_box').isNotEmpty ||
      Hive.box<BarrierPowerPair>('agnosticism_pairs').isNotEmpty ||
      Hive.box<RitualItem>('morning_ritual_items').isNotEmpty ||
      Hive.box<MorningRitualEntry>('morning_ritual_entries').isNotEmpty ||
      Hive.box<AppNotification>('notifications_box').isNotEmpty;

  // ---------------------------------------------------------------------------
  // Private export helpers - one per app/data type
  // ---------------------------------------------------------------------------

  static List<Map<String, dynamic>> _exportIAmDefinitions() {
    final box = Hive.box<IAmDefinition>('i_am_definitions');
    return box.values.map((def) {
      final map = <String, dynamic>{'id': def.id, 'name': def.name};
      if (def.reasonToExist != null && def.reasonToExist!.isNotEmpty) {
        map['reasonToExist'] = def.reasonToExist;
      }
      return map;
    }).toList();
  }

  static List<Map<String, dynamic>> _exportEntries() {
    return Hive.box<InventoryEntry>(
      'entries',
    ).values.map((e) => e.toJson()).toList();
  }

  static List<Map<String, dynamic>> _exportPeople() {
    final box = Hive.box<Person>('people_box');
    return box.values.map((p) => p.toJson()).toList();
  }

  static List<Map<String, dynamic>> _exportReflections() {
    final box = Hive.box<ReflectionEntry>('reflections_box');
    return box.values.map((r) => r.toJson()).toList();
  }

  static List<Map<String, dynamic>> _exportGratitude() {
    final box = Hive.box<GratitudeEntry>('gratitude_box');
    return box.values.map((g) => g.toJson()).toList();
  }

  static List<Map<String, dynamic>> _exportAgnosticism() {
    final box = Hive.box<BarrierPowerPair>('agnosticism_pairs');
    return box.values.map((p) => p.toJson()).toList();
  }

  static List<Map<String, dynamic>> _exportMorningRitualItems() {
    final box = Hive.box<RitualItem>('morning_ritual_items');
    return box.values.map((i) => i.toJson()).toList();
  }

  static List<Map<String, dynamic>> _exportMorningRitualEntries() {
    final box = Hive.box<MorningRitualEntry>('morning_ritual_entries');
    return box.values.map((e) => e.toJson()).toList();
  }

  static List<Map<String, dynamic>> _exportNotifications() {
    final box = Hive.box<AppNotification>('notifications_box');
    return box.values.map((n) => n.toJson()).toList();
  }
}
