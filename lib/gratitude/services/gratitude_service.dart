import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import '../models/gratitude_entry.dart';
import '../../shared/services/all_apps_drive_service.dart';

class GratitudeService {
  /// Add a new gratitude entry
  Future<void> addEntry(Box<GratitudeEntry> box, GratitudeEntry entry) async {
    await box.add(entry);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  /// Update an existing gratitude entry
  Future<void> updateEntry(
    Box<GratitudeEntry> box,
    int index,
    GratitudeEntry entry,
  ) async {
    await box.putAt(index, entry);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  /// Changes when the person deleted an entry. The box cannot tell: a restore
  /// empties it for a moment too.
  static final deletions = ValueNotifier<int>(0);

  /// Delete a gratitude entry
  Future<void> deleteEntry(Box<GratitudeEntry> box, int index) async {
    await box.deleteAt(index);
    deletions.value++;
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  /// The entry written at [createdAt], or null. To the millisecond: the box
  /// keeps no more than that.
  GratitudeEntry? getEntryCreatedAt(
    Box<GratitudeEntry> box,
    DateTime? createdAt,
  ) => box.values
      .where(
        (entry) =>
            entry.createdAt.millisecondsSinceEpoch ==
            createdAt?.millisecondsSinceEpoch,
      )
      .firstOrNull;

  /// Get all entries sorted by date (newest first)
  List<GratitudeEntry> getAllEntries(Box<GratitudeEntry> box) {
    final entries = box.values.toList();
    entries.sort((a, b) => b.date.compareTo(a.date));
    return entries;
  }

  /// Get entries for a specific date (newest first by creation time)
  List<GratitudeEntry> getEntriesForDate(
    Box<GratitudeEntry> box,
    DateTime date,
  ) {
    final targetDate = DateTime(date.year, date.month, date.day);
    final entries = box.values.where((entry) {
      final entryDate = DateTime(
        entry.date.year,
        entry.date.month,
        entry.date.day,
      );
      return entryDate.isAtSameMomentAs(targetDate);
    }).toList();
    // Sort by creation time, newest first
    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  /// Get all entries grouped by date
  Map<DateTime, List<GratitudeEntry>> getEntriesGroupedByDate(
    Box<GratitudeEntry> box,
  ) {
    final entries = getAllEntries(box);
    final grouped = <DateTime, List<GratitudeEntry>>{};

    for (final entry in entries) {
      final dateKey = DateTime(
        entry.date.year,
        entry.date.month,
        entry.date.day,
      );
      if (!grouped.containsKey(dateKey)) {
        grouped[dateKey] = [];
      }
      grouped[dateKey]!.add(entry);
    }

    return grouped;
  }
}
