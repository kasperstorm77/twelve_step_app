import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/barrier_power_pair.dart';
import '../../shared/services/all_apps_drive_service.dart';

class AgnosticismService {
  static const _uuid = Uuid();
  static const int maxActivePairs = 5;

  /// Get all active (non-archived) pairs sorted by position
  List<BarrierPowerPair> getActivePairs(Box<BarrierPowerPair> box) {
    final pairs = box.values.where((p) => !p.isArchived).toList();
    pairs.sort((a, b) => a.position.compareTo(b.position));
    return pairs;
  }

  /// Get all archived pairs sorted by archived date (newest first)
  List<BarrierPowerPair> getArchivedPairs(Box<BarrierPowerPair> box) {
    final pairs = box.values.where((p) => p.isArchived).toList();
    pairs.sort(
      (a, b) =>
          (b.archivedAt ?? b.createdAt).compareTo(a.archivedAt ?? a.createdAt),
    );
    return pairs;
  }

  /// Get active pair count
  int getActivePairCount(Box<BarrierPowerPair> box) {
    return box.values.where((p) => !p.isArchived).length;
  }

  /// Check if can add more pairs
  bool canAddPair(Box<BarrierPowerPair> box) {
    return getActivePairCount(box) < maxActivePairs;
  }

  /// Adds a pair: to the paper, or to the archive when the paper is full.
  Future<BarrierPowerPair> addPair(
    Box<BarrierPowerPair> box,
    String barrier,
    String power, {
    String connectedFear = '',
  }) async {
    final hasRoom = canAddPair(box);
    final now = DateTime.now();
    final pair = BarrierPowerPair(
      id: _uuid.v4(),
      barrier: barrier,
      power: power,
      isArchived: !hasRoom,
      createdAt: now,
      archivedAt: hasRoom ? null : now,
      position: getActivePairCount(box),
      connectedFear: connectedFear,
    );

    await box.put(pair.id, pair);
    AllAppsDriveService.instance.scheduleUploadFromBox();
    return pair;
  }

  /// Update an existing pair
  Future<void> updatePair(
    Box<BarrierPowerPair> box,
    String id,
    String barrier,
    String power, {
    String? connectedFear,
  }) async {
    final pair = box.get(id);
    if (pair == null) return;

    pair.barrier = barrier;
    pair.power = power;
    if (connectedFear != null) pair.connectedFear = connectedFear;
    await pair.save();
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  /// Archive a pair
  Future<void> archivePair(Box<BarrierPowerPair> box, String id) async {
    final pair = box.get(id);
    if (pair == null) return;

    pair.isArchived = true;
    pair.archivedAt = DateTime.now();
    await pair.save();

    // Reorder remaining active pairs
    await _reorderActivePairs(box);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  /// Restore an archived pair (if space available)
  Future<bool> restorePair(Box<BarrierPowerPair> box, String id) async {
    if (!canAddPair(box)) {
      return false; // No space
    }

    final pair = box.get(id);
    if (pair == null || !pair.isArchived) return false;

    final activePairs = getActivePairs(box);
    pair.isArchived = false;
    pair.archivedAt = null;
    pair.position = activePairs.length;
    await pair.save();
    AllAppsDriveService.instance.scheduleUploadFromBox();
    return true;
  }

  /// Delete an archived pair
  Future<void> deletePair(Box<BarrierPowerPair> box, String id) async {
    final pair = box.get(id);
    if (pair == null || !pair.isArchived) {
      return; // Only archived pairs can be deleted
    }

    await box.delete(id);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  /// Reorder active pairs after archiving
  Future<void> _reorderActivePairs(Box<BarrierPowerPair> box) async {
    final activePairs = getActivePairs(box);
    for (var i = 0; i < activePairs.length; i++) {
      if (activePairs[i].position != i) {
        activePairs[i].position = i;
        await activePairs[i].save();
      }
    }
  }
}
