import 'package:hive_flutter/hive_flutter.dart';
import '../../eighth_step/models/person.dart';
import '../../shared/services/all_apps_drive_service.dart';

class PersonService {
  static Box<Person> get _box => Hive.box<Person>('people_box');

  /// The people in [column], from the top of the board down.
  static List<Person> getPeopleByColumn(ColumnType column) =>
      _box.values.where((person) => person.column == column).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  static Future<void> addPerson(Person person) async {
    await _box.put(person.internalId, person);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  static Future<void> updatePerson(Person person) async {
    person.lastModified = DateTime.now();
    await _box.put(person.internalId, person);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  static Future<void> deletePerson(String internalId) async {
    await _box.delete(internalId);
    AllAppsDriveService.instance.scheduleUploadFromBox();
  }

  static Person? getPersonById(String internalId) => _box.get(internalId);

  static Future<void> toggleAmendsDone(String internalId) async {
    final person = _box.get(internalId);
    if (person == null) return;
    await updatePerson(person.copyWith(amendsDone: !person.amendsDone));
  }
}
