import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/reflection_entry.dart';
import '../../shared/services/all_apps_drive_service.dart';
import '../../shared/utils/selected_day_rollover.dart';

class ReflectionService {
  // Looked up every time: a box that was damaged is deleted and opened anew.
  static Box<ReflectionEntry> get _box =>
      Hive.box<ReflectionEntry>('reflections_box');

  static List<ReflectionEntry> getAllReflections() {
    return _box.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  static List<ReflectionEntry> getReflectionsByDate(DateTime date) =>
      _box.values.where((entry) => sameDay(entry.date, date)).toList();

  static Future<void> addReflection(ReflectionEntry reflection) async {
    await _box.put(reflection.internalId, reflection);
    _triggerSync();
  }

  static Future<void> updateReflection(ReflectionEntry reflection) async {
    reflection.lastModified = DateTime.now();
    await _box.put(reflection.internalId, reflection);
    _triggerSync();
  }

  /// Changes when the person deleted a reflection. The box cannot tell: a
  /// restore empties it for a moment too.
  static final deletions = ValueNotifier<int>(0);

  static Future<void> deleteReflection(String internalId) async {
    await _box.delete(internalId);
    deletions.value++;
    _triggerSync();
  }

  static ReflectionEntry? getReflectionById(String internalId) {
    return _box.get(internalId);
  }

  static Box<ReflectionEntry> getBox() {
    return _box;
  }

  static bool hasReflectionsForDate(DateTime date) =>
      _box.values.any((entry) => sameDay(entry.date, date));

  static void _triggerSync() =>
      AllAppsDriveService.instance.scheduleUploadFromBox();
}
