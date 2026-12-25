import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart' show TimeOfDay;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/shared/services/all_apps_drive_service.dart';
import 'package:twelvestepsapp/shared/services/app_settings_service.dart';
import 'package:twelvestepsapp/shared/services/backup_restore_service.dart';
import 'package:twelvestepsapp/shared/services/google_drive/drive_backups.dart';
import 'package:twelvestepsapp/shared/services/local_backup_service.dart';

import 'support/fake_drive.dart';
import 'support/hive_test_harness.dart';

/// What the app remembers about an upload is what happened at Drive, and no
/// change is left behind or sent too late.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = AllAppsDriveService.instance;
  late Directory files;
  late FakeDrive drive;

  Box<InventoryEntry> entries() => Hive.box<InventoryEntry>('entries');
  Object? setting(String key) => Hive.box<dynamic>('settings').get(key);
  Future<void> write(String text) =>
      entries().add(InventoryEntry(text, null, null, null, null));

  /// The files in the folder with local backups, oldest first.
  List<Map<String, dynamic>> localBackups() {
    final found = files
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.json'))
        .toList();
    found.sort((a, b) => a.path.compareTo(b.path));
    return [
      for (final file in found)
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
    ];
  }

  /// The first local backup. The app begins it after a second, and a busy
  /// computer needs longer to write it, so no fixed time is enough.
  Future<Map<String, dynamic>> firstLocalBackup() async {
    final limit = Stopwatch()..start();
    while (limit.elapsed < const Duration(seconds: 20)) {
      try {
        if (localBackups() case [final first, ...]) return first;
      } on FormatException {
        // It is being written.
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    fail('no local backup within 20 seconds');
  }

  /// Longer than an upload or a local backup waits for more changes. Only for
  /// a test that nothing more comes.
  Future<void> afterTheWait() =>
      Future<void>.delayed(const Duration(milliseconds: 1400));

  setUp(() async {
    files = await Directory.systemTemp.createTemp('upload_outcome_');
    PathProviderPlatform.instance = TemporaryPaths(files.path);
    LocalBackupService.instance.resetLegacyMigrationForTesting();
    await openAllBoxes();
    drive = FakeDrive();
    service.driveForTesting = DriveBackups(FakeAccount(drive));
    await service.initialize();
    await write('First');
  });

  tearDown(() async {
    // Also after a test that failed halfway, nothing runs on into the next.
    service.driveForTesting = null;
    if (drive.gate case final gate? when !gate.isCompleted) gate.complete();
    try {
      await service.withoutUploads(() async {});
      // A local backup that still waits would read closed boxes. This one takes
      // its place, and is written after one that is being written.
      await LocalBackupService.instance.createBackupNow();
    } finally {
      await closeAllBoxes();
      await files.delete(recursive: true);
    }
  });

  test(
    'an upload in the background that fails is remembered as failed',
    () async {
      drive.error = const SocketException('no network');
      service.scheduleUploadFromBox();
      await service.flushPendingUpload();

      expect(drive.uploads, isEmpty);
      expect(setting('lastSyncError'), contains('no network'));
      expect(setting('lastSyncSuccessAt'), isNull);
    },
  );

  test('an upload the person asks for reports that it failed', () async {
    drive.error = const SocketException('no network');
    await expectLater(service.uploadNow(), throwsA(isA<SocketException>()));
    expect(setting('lastSyncError'), contains('no network'));
  });

  test('an upload the person asks for is done when Drive has it', () async {
    await Hive.box<dynamic>('settings').put('lastSyncError', 'an old one');
    expect(await service.uploadNow(), isTrue);

    expect(drive.uploads, hasLength(1));
    expect(setting('lastSyncError'), isNull);
    expect(setting('lastSyncSuccessAt'), isNotNull);
  });

  test('a change made while an upload runs is uploaded after it', () async {
    drive.gate = Completer<void>();
    service.scheduleUploadFromBox();
    final first = service.flushPendingUpload();
    await drive.received.future;

    await write('Second');
    service.scheduleUploadFromBox();
    final second = service.flushPendingUpload();
    drive.gate!.complete();
    await first;
    // The app may be closed right here, so the change is still unsent.
    expect(drive.uploads.single, isNot(contains('Second')));
    expect(setting('unsentChanges'), isTrue);
    await second;

    expect(drive.uploads, hasLength(2));
    expect(drive.uploads.last, contains('Second'));
    expect(setting('unsentChanges'), isFalse);
  });

  test('"Clear all" sends no empty backup after itself', () async {
    service.scheduleUploadFromBox();
    await BackupRestoreService.clearAllData();
    await afterTheWait();

    expect(entries(), isEmpty);
    expect(drive.uploads, isEmpty);
    expect(localBackups(), hasLength(1), reason: 'the safety backup');
    expect(localBackups().single['entries'], hasLength(1));
  });

  test('"Clear all" after an upload that failed sends nothing later', () async {
    drive.error = const SocketException('no network');
    service.scheduleUploadFromBox();
    await service.flushPendingUpload();
    drive.error = null;

    expect(setting('lastSyncError'), isNotNull);
    await BackupRestoreService.clearAllData();
    // Its refresh button would upload the empty app.
    expect(setting('lastSyncError'), isNull);
    await service.syncWithDrive();
    expect(drive.uploads, isEmpty);

    // Data that was brought back is work again.
    final restored = await BackupRestoreService.restoreFromPayload(
      localBackups().first,
      createSafetyBackup: false,
    );
    expect(restored.success, isTrue);
    await service.syncWithDrive();
    expect(drive.uploads.single, contains('First'));
  });

  test('two local backups at once are both made, each of its moment', () async {
    final first = LocalBackupService.instance.createBackupNow();
    final second = LocalBackupService.instance.createBackupNow();
    await write('Second'); // Before the second one is written
    await first;
    await second;
    expect(localBackups().last['entries'], hasLength(2));
  });

  group('a preference is backed up when it is saved, signed out too', () {
    final changes = <String, (Future<void> Function(), String, Object)>{
      'compact view': (
        () => AppSettingsService.setFourthStepCompactViewEnabled(true),
        'fourthStepCompactViewEnabled',
        true,
      ),
      'the morning window': (
        () => AppSettingsService.saveMorningRitualSettings(
          enabled: true,
          startTime: const TimeOfDay(hour: 6, minute: 30),
          endTime: const TimeOfDay(hour: 8, minute: 0),
        ),
        'morningRitualStartTime',
        '06:30:00',
      ),
    };
    for (final MapEntry(key: name, value: (change, key, value))
        in changes.entries) {
      test(name, () async {
        service.driveForTesting = null;
        await change();
        final backup = await firstLocalBackup();
        expect((backup['appSettings'] as Map)[key], value);
        await afterTheWait();
        expect(localBackups(), hasLength(1), reason: 'one for one change');
      });
    }
  });
}
