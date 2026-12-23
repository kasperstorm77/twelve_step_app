import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/inventory_entry.dart';
import '../../shared/services/all_apps_drive_service.dart';

class InventoryService {
  final Box<InventoryEntry> _box = Hive.box<InventoryEntry>('entries');

  /// Assign order values to entries that don't have them.
  /// Entries are ordered by their Hive key (creation order), with newest getting highest order.
  /// This is used both at app startup (migration) and after restoring from backup.
  static Future<void> migrateOrderValues() async {
    final entriesBox = Hive.box<InventoryEntry>('entries');
    if (entriesBox.isEmpty) {
      return;
    }

    // Get only entries without order values
    final keysWithoutOrder = entriesBox.keys
        .where((key) => entriesBox.get(key)?.order == null)
        .toList();

    if (keysWithoutOrder.isEmpty) {
      return;
    }

    if (kDebugMode) {
      print(
        'Migrating ${keysWithoutOrder.length} entries without order values...',
      );
    }

    // Sort by key (creation order) - oldest first
    keysWithoutOrder.sort((a, b) => (a as int).compareTo(b as int));

    // Find the current max order value (from entries that already have order)
    int maxOrder = 0;
    for (final entry in entriesBox.values) {
      if (entry.order != null && entry.order! > maxOrder) {
        maxOrder = entry.order!;
      }
    }

    // Assign order values starting from maxOrder + 1
    // Oldest unordered entry gets lowest new order, newest gets highest
    for (int i = 0; i < keysWithoutOrder.length; i++) {
      final entry = entriesBox.get(keysWithoutOrder[i]);
      if (entry != null) {
        entry.order = maxOrder + i + 1;
        await entry.save();
      }
    }

    if (kDebugMode) {
      print('✓ Migrated ${keysWithoutOrder.length} entries with order values');
    }
  }

  // Get all entries sorted by order (highest first = newest on top)
  // Entries without order are treated as oldest (order 0)
  List<InventoryEntry> getAllEntries() {
    final entries = _box.values.toList();
    entries.sort((a, b) => (b.order ?? 0).compareTo(a.order ?? 0));
    return entries;
  }

  // Get the next order value (highest + 1)
  int _getNextOrder() {
    if (_box.isEmpty) return 1;
    int maxOrder = 0;
    for (final entry in _box.values) {
      if ((entry.order ?? 0) > maxOrder) {
        maxOrder = entry.order ?? 0;
      }
    }
    return maxOrder + 1;
  }

  // Add new entry (automatically assigns highest order)
  Future<void> addEntry(InventoryEntry entry) async {
    entry.order = _getNextOrder();
    await _box.add(entry);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  /// Puts [entry] in the place of [old], which must be a record of the box.
  Future<void> replaceEntry(InventoryEntry old, InventoryEntry entry) async {
    await _box.put(old.key, entry);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  /// The entry with [id], or null. Hive's own numbers are given out anew after
  /// a restore; the id stays.
  InventoryEntry? getEntryById(String? id) =>
      _box.values.where((entry) => entry.id == id).firstOrNull;

  /// Moves the entry with id [movedId] to the place of the one with [targetId].
  ///
  /// Ids and not row numbers: a filtered list numbers only the rows it shows.
  /// The entries it hides keep their order among themselves.
  Future<void> reorderEntries(String movedId, String targetId) async {
    final entries = getAllEntries();
    final oldIndex = entries.indexWhere((e) => e.id == movedId);
    final newIndex = entries.indexWhere((e) => e.id == targetId);
    if (oldIndex < 0 || newIndex < 0 || oldIndex == newIndex) return;

    // Reassign order values based on new positions
    // After reorder, rebuild order values from scratch
    final entry = entries.removeAt(oldIndex);
    entries.insert(newIndex, entry);

    // Assign new order values (highest to lowest)
    for (int i = 0; i < entries.length; i++) {
      entries[i].order = entries.length - i;
      await entries[i].save(); // HiveObject.save() updates in place
    }

    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  Future<void> deleteEntry(InventoryEntry entry) async {
    if (!entry.isInBox) return; // Replaced while the question was open.
    await _box.delete(entry.key);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }
}
