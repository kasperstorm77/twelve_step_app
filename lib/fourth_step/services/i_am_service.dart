import 'package:hive_flutter/hive_flutter.dart';
import '../../fourth_step/models/i_am_definition.dart';
import '../../fourth_step/models/inventory_entry.dart';
import 'package:uuid/uuid.dart';
import '../../shared/services/all_apps_drive_service.dart';

class IAmService {
  static final IAmService _instance = IAmService._internal();
  factory IAmService() => _instance;
  IAmService._internal();

  final _uuid = const Uuid();

  /// Initialize the I Am definitions box with default value if empty
  /// NOTE: This does NOT trigger a Drive upload - it's for initialization only
  Future<void> initializeDefaults() async {
    final box = Hive.box<IAmDefinition>('i_am_definitions');

    if (box.isEmpty) {
      final defaultIAm = IAmDefinition(
        id: _uuid.v4(),
        name: 'Sober member in recovery',
        reasonToExist: null,
      );
      // Add directly to box without triggering Drive sync
      // This is initialization only, not a user action
      await box.add(defaultIAm);
    }
  }

  /// Add a new I Am definition
  Future<void> addDefinition(
    Box<IAmDefinition> box,
    IAmDefinition definition,
  ) async {
    await box.add(definition);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  /// Saves [definition] over the one with its id, or adds it when that is gone.
  /// Not by row: a restore may have changed the rows behind an open dialog.
  Future<void> updateDefinition(
    Box<IAmDefinition> box,
    IAmDefinition definition,
  ) async {
    final index = _rowOf(box, definition.id);
    if (index < 0) return addDefinition(box, definition);
    await box.putAt(index, definition);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  /// Delete an I Am definition
  Future<void> deleteDefinition(Box<IAmDefinition> box, String id) async {
    final index = _rowOf(box, id);
    if (index < 0) return;
    await box.deleteAt(index);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  int _rowOf(Box<IAmDefinition> box, String id) =>
      box.values.toList().indexWhere((definition) => definition.id == id);

  /// Find I Am definition by ID
  /// Returns null if not found (clean API - caller handles null case)
  IAmDefinition? findById(Box<IAmDefinition> box, String? id) {
    if (id == null || id.isEmpty) return null;

    try {
      return box.values.firstWhere((def) => def.id == id);
    } catch (e) {
      // Not found
      return null;
    }
  }

  /// Get the name of an I Am definition by ID
  /// Returns null if not found or if id is null/empty
  String? getNameById(Box<IAmDefinition> box, String? id) {
    final definition = findById(box, id);
    return definition?.name;
  }

  /// Count how many entries reference a specific I Am definition
  /// Checks both legacy single iAmId and new iAmIds list
  int getUsageCount(Box<InventoryEntry> entriesBox, String iAmId) {
    return entriesBox.values
        .where((entry) => entry.effectiveIAmIds.contains(iAmId))
        .length;
  }

  /// Generate a new UUID
  String generateId() {
    return _uuid.v4();
  }
}
