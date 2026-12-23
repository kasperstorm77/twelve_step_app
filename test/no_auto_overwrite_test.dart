import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:twelvestepsapp/evening_ritual/models/reflection_entry.dart';
import 'package:twelvestepsapp/evening_ritual/services/reflection_service.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/morning_ritual/services/morning_ritual_service.dart';
import 'package:twelvestepsapp/shared/services/all_apps_drive_service.dart';
import 'package:twelvestepsapp/shared/services/app_settings_service.dart';
import 'package:twelvestepsapp/shared/services/backup_restore_service.dart';
import 'package:twelvestepsapp/shared/services/google_drive/drive_backups.dart';
import 'package:twelvestepsapp/shared/services/local_backup_service.dart';
import 'package:twelvestepsapp/shared/services/sync_payload_builder.dart';

import 'support/fake_drive.dart';
import 'support/hive_test_harness.dart';

/// Drive never replaces the data on this device by itself, and older data on
/// this device never becomes the newest in Drive unasked [ADR-0002].
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = AllAppsDriveService.instance;
  late Directory files;
  late FakeDrive drive;
  late FakeAccount account;

  Box<InventoryEntry> entries() => Hive.box<InventoryEntry>('entries');
  Box<dynamic> settings() => Hive.box<dynamic>('settings');
  List<String?> written() =>
      entries().values.map((entry) => entry.resentment).toList();
  bool unsent() => settings().get('unsentChanges') == true;

  /// A change by the person, as a service makes it.
  Future<void> write(String text) async {
    await entries().add(InventoryEntry(text, null, null, null, null));
    service.scheduleUploadFromBox();
  }

  /// The app is closed and opened again.
  void restart() => service.driveForTesting = DriveBackups(account);

  /// Another device uploads its data, now.
  String otherDeviceUploads() {
    final payload = SyncPayloadBuilder.buildPayload();
    payload['entries'] = [
      InventoryEntry('Other', null, null, null, null).toJson(),
    ];
    final content = jsonEncode(payload);
    drive.add(content, created: DateTime.now().toUtc());
    return content;
  }

  setUp(() async {
    files = await Directory.systemTemp.createTemp('no_overwrite_');
    PathProviderPlatform.instance = TemporaryPaths(files.path);
    LocalBackupService.instance.resetLegacyMigrationForTesting();
    await openAllBoxes();
    drive = FakeDrive();
    account = FakeAccount(drive);
    restart();
    await service.initialize();
  });

  tearDown(() async {
    service.driveForTesting = null;
    LocalBackupService.instance.cancelPendingBackup();
    await closeAllBoxes();
    await files.delete(recursive: true);
  });

  test('newer data in Drive blocks uploads and changes nothing here', () async {
    await write('Mine');
    await service.flushPendingUpload();
    otherDeviceUploads();

    restart();
    await service.syncWithDrive();
    expect(service.uploadsBlocked, isTrue);

    await write('Written while blocked');
    await service.flushPendingUpload();
    expect(await service.uploadNow(), isFalse);
    expect(drive.uploads, hasLength(1));
    expect(entries().values.map((entry) => entry.resentment), [
      'Mine',
      'Written while blocked',
    ]);
  });

  test(
    'a change made without a connection goes up at the next start',
    () async {
      account
        ..isSignedIn = false
        ..remembered = false;
      await write('Offline');
      await service.flushPendingUpload();
      expect(drive.uploads, isEmpty);
      expect(unsent(), isTrue);

      account.remembered = true;
      restart();
      await service.syncWithDrive();
      expect(drive.uploads.single, contains('Offline'));
      expect(unsent(), isFalse);
    },
  );

  test('it also goes up when the app comes back', () async {
    drive.error = const SocketException('no network');
    await write('Offline');
    await service.flushPendingUpload();
    drive.error = null;
    await service.resume();
    expect(drive.uploads.single, contains('Offline'));
  });

  test('a change made with sync off goes up when it is on again', () async {
    await service.setSyncEnabled(false);
    await write('Sync off');
    restart();
    await service.syncWithDrive();
    expect(drive.uploads, isEmpty);

    await service.setSyncEnabled(true);
    await service.syncWithDrive();
    expect(drive.uploads.single, contains('Sync off'));
  });

  test('sync turned on again asks about what came meanwhile', () async {
    await write('Mine');
    await service.flushPendingUpload();
    await service.setSyncEnabled(false);
    otherDeviceUploads();
    await service.resume();
    await service.setSyncEnabled(true);
    expect(await service.checkDrive(), isFalse);
  });

  test('sync turned on sends work an older version did not note', () async {
    await write('Mine');
    await service.flushPendingUpload();
    await service.setSyncEnabled(false);
    await entries().add(InventoryEntry('Older app', null, null, null, null));
    await service.setSyncEnabled(true);
    await service.sendUnsentChanges();
    expect(drive.uploads.last, contains('Older app'));
  });

  test('an unsent change does not hide newer data in Drive', () async {
    await write('First');
    await service.flushPendingUpload();
    otherDeviceUploads();
    drive.error = const SocketException('no network');
    restart();
    await service.syncWithDrive(); // Could not ask
    await write('Offline');
    drive.error = null;

    await service.flushPendingUpload();
    expect(service.uploadsBlocked, isTrue);
    expect(drive.uploads, hasLength(1));
  });

  test('without an answer from Drive nothing is sent', () async {
    otherDeviceUploads();
    await write('Mine');
    // The question fails, and a moment later there is a connection.
    drive
      ..error = const SocketException('no network')
      ..refusals = 1;
    await service.flushPendingUpload();
    expect(drive.uploads, isEmpty);
    expect(settings().get('lastSyncError'), contains('no network'));
  });

  test(
    'an upload whose answer never came is not taken for newer data',
    () async {
      await write('Mine');
      // Drive stored the file, and the app was closed before it knew.
      drive.gate = null;
      final before = settings().get('lastModified');
      await service.flushPendingUpload();
      await settings().put('lastModified', before);
      await settings().put('unsentChanges', true);

      restart();
      await service.syncWithDrive();
      expect(service.uploadsBlocked, isFalse);
    },
  );

  test(
    '"Keep Local" becomes the newest backup and is not asked again',
    () async {
      await entries().add(InventoryEntry('Mine', null, null, null, null));
      otherDeviceUploads();
      await service.syncWithDrive();
      expect(service.uploadsBlocked, isTrue);

      await service.keepLocalData();
      expect(service.uploadsBlocked, isFalse);
      restart(); // Before the upload ran
      await service.syncWithDrive();
      expect(service.uploadsBlocked, isFalse);
      expect(drive.uploads.single, contains('Mine'));
    },
  );

  test('"Keep Local" with nothing on the device uploads nothing', () async {
    otherDeviceUploads();
    await service.syncWithDrive();
    await service.keepLocalData();
    await service.sendUnsentChanges();
    restart();
    await service.syncWithDrive();
    expect(drive.uploads, isEmpty);
  });

  test('fetched data is not sent back', () async {
    final content = otherDeviceUploads();
    await service.syncWithDrive();
    final result = await BackupRestoreService.restoreFromJsonString(
      content,
      from: RestoredFrom.newestInDrive,
    );
    expect(result.success, isTrue);

    restart();
    await service.syncWithDrive();
    expect(service.uploadsBlocked, isFalse);
    expect(drive.uploads, isEmpty);
    expect(entries().values.single.resentment, 'Other');
  });

  test(
    'an older file brought in does not make the device look older',
    () async {
      final old = SyncPayloadBuilder.buildPayload();
      old['entries'] = [InventoryEntry('Old', null, null, null, null).toJson()];
      await write('Mine');
      await service.flushPendingUpload();
      await BackupRestoreService.restoreFromPayload(
        old,
        createSafetyBackup: false,
      );
      restart();
      await service.syncWithDrive();
      expect(service.uploadsBlocked, isFalse);
      expect(drive.uploads, hasLength(2));
    },
  );

  test('a local backup brought back does not hide newer data', () async {
    await write('Mine');
    await service.flushPendingUpload();
    await service.signOut();
    otherDeviceUploads();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final local = SyncPayloadBuilder.buildJsonString(); // After that upload
    await BackupRestoreService.restoreFromJsonString(local);

    await service.signIn();
    expect(await service.checkDrive(), isFalse);
    expect(drive.uploads, hasLength(1));
  });

  test('the newest backup is restored while an upload runs', () async {
    await write('First');
    await service.flushPendingUpload();
    final listed = drive.uploads.single;
    drive.gate = Completer<void>();
    await write('Second');
    final upload = service.flushPendingUpload();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final restore = BackupRestoreService.restoreFromJsonString(
      listed,
      from: RestoredFrom.newestInDrive,
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    drive.gate!.complete();
    await upload;
    await restore;
    await service.syncWithDrive();

    expect(written(), ['First']);
    expect(service.uploadsBlocked, isFalse);
    expect(
      drive.uploads.last,
      isNot(contains('Second')),
      reason: 'Drive and the device hold the same',
    );
  });

  test('nothing is uploaded in the middle of a restore', () async {
    await write('Mine');
    await service.flushPendingUpload();
    final file = SyncPayloadBuilder.buildPayload();
    file['entries'] = [
      InventoryEntry('From the file', null, null, null, null).toJson(),
    ];
    await write('Mine too');

    late Future<void> upload;
    BackupRestoreService.afterSectionWriteForTest = (section) async {
      if (section != 'entries') return;
      upload = service.flushPendingUpload();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      throw StateError('disk full');
    };
    addTearDown(() => BackupRestoreService.afterSectionWriteForTest = null);
    final result = await BackupRestoreService.restoreFromPayload(file);
    await upload;

    expect(result.success, isFalse);
    expect(written(), ['Mine', 'Mine too']);
    expect(drive.uploads.last, contains('Mine too'));
    expect(drive.uploads.join(), isNot(contains('From the file')));
  });

  group('an app without data never becomes the newest backup by itself', () {
    test('after "Clear all" and a preference', () async {
      await write('Mine');
      await service.flushPendingUpload();
      await BackupRestoreService.clearAllData();
      await AppSettingsService.setFourthStepCompactViewEnabled(true);
      await service.flushPendingUpload();
      restart();
      await service.syncWithDrive();
      expect(drive.uploads, hasLength(1));

      await write('New'); // Data again
      await service.flushPendingUpload();
      expect(drive.uploads.last, contains('New'));
    });

    test('after "Clear all" and a look at Evening Ritual', () async {
      await write('Mine');
      await service.flushPendingUpload();
      await BackupRestoreService.clearAllData();
      ReflectionEntry slider(int value) => ReflectionEntry(
        date: DateTime.now(),
        type: ReflectionType.godsForgiveness,
        thinkingFocus: value,
      );
      // The page stores the middle for today before it is touched.
      final untouched = slider(5);
      await ReflectionService.addReflection(untouched);
      await service.flushPendingUpload();
      expect(drive.uploads, hasLength(1));

      await ReflectionService.updateReflection(untouched..thinkingFocus = 7);
      await service.flushPendingUpload();
      expect(drive.uploads, hasLength(2));
    });

    test('after a preference and "Keep Local"', () async {
      otherDeviceUploads();
      await AppSettingsService.setFourthStepCompactViewEnabled(true);
      await service.syncWithDrive();
      expect(service.uploadsBlocked, isTrue);
      await service.keepLocalData();
      await service.flushPendingUpload();
      expect(drive.uploads, isEmpty);
    });
  });

  test('a lost answer and then a change without a connection', () async {
    await write('First');
    await service.flushPendingUpload();
    drive.answerLost = true; // Drive stores the file, the app never hears
    await write('Second');
    await service.flushPendingUpload();
    expect(drive.uploads, hasLength(2));

    drive.error = const SocketException('no network');
    await write('Third');
    await service.flushPendingUpload();

    drive.error = null;
    restart();
    await service.syncWithDrive();
    expect(service.uploadsBlocked, isFalse, reason: 'it is its own file');
    expect(drive.uploads.last, contains('Third'));
  });

  test(
    'coming back asks about newer data before anything is written',
    () async {
      await write('Mine');
      await service.flushPendingUpload();
      otherDeviceUploads();
      await service.resume();
      expect(service.uploadsBlocked, isTrue);
    },
  );

  test('"Clear all" also drops a morning ritual that was begun', () async {
    final now = DateTime.now();
    await MorningRitualService.saveProgress(
      date: now,
      startedAt: now,
      records: const [],
    );
    expect(MorningRitualService.loadProgress(now), isNotNull);
    await BackupRestoreService.clearAllData();
    expect(MorningRitualService.loadProgress(now), isNull);
  });

  group('signing in', () {
    test('again with the same account asks nothing', () async {
      await write('Mine');
      await service.flushPendingUpload();
      await service.signOut();
      expect(service.syncEnabled, isFalse);
      expect(await service.signIn(), isTrue);
      expect(service.syncEnabled, isTrue);
      expect(await service.checkDrive(), isTrue);
    });

    test('with another account asks when that one has data', () async {
      await write('Mine');
      await service.flushPendingUpload();
      await service.signOut();

      final other = FakeDrive()
        ..add(
          '{"lastModified":"2020-01-01T00:00:00.000Z"}',
          created: DateTime.utc(2020),
        );
      account = FakeAccount(other, isSignedIn: false, id: 'other');
      restart();
      await service.signIn();
      expect(await service.checkDrive(), isFalse);
      expect(other.uploads, isEmpty);
    });

    test('with another, empty account sends the data there', () async {
      await write('Mine');
      await service.flushPendingUpload();
      await service.signOut();
      account = FakeAccount(FakeDrive(), isSignedIn: false, id: 'other');
      restart();
      await service.signIn();
      await service.sendUnsentChanges();
      expect(account.drive.uploads.single, contains('Mine'));
    });
  });
}
