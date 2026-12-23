import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis/drive/v3.dart' as drive_api;
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart' show TimeOfDay;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/shared/services/all_apps_drive_service.dart';
import 'package:twelvestepsapp/shared/services/app_settings_service.dart';
import 'package:twelvestepsapp/shared/services/backup_restore_service.dart';
import 'package:twelvestepsapp/shared/services/google_drive/drive_config.dart';
import 'package:twelvestepsapp/shared/services/google_drive/drive_crud_client.dart';
import 'package:twelvestepsapp/shared/services/google_drive/windows_drive_service.dart';
import 'package:twelvestepsapp/shared/services/google_drive/windows_drive_service_wrapper.dart';
import 'package:twelvestepsapp/shared/services/google_drive/windows_google_auth_service.dart';
import 'package:twelvestepsapp/shared/services/local_backup_service.dart';

import 'support/hive_test_harness.dart';

/// What the app remembers about an upload is what happened at Drive, and no
/// change is left behind or sent too late.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = AllAppsDriveService.instance;
  late Directory files;
  late _Drive drive;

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

  /// Longer than an upload or a local backup waits for more changes.
  Future<void> afterTheWait() =>
      Future<void>.delayed(const Duration(milliseconds: 1400));

  setUp(() async {
    files = await Directory.systemTemp.createTemp('upload_outcome_');
    PathProviderPlatform.instance = _TemporaryPaths(files.path);
    LocalBackupService.instance.resetLegacyMigrationForTesting();
    await openAllBoxes();
    drive = _Drive();
    service.desktopServiceForTesting = WindowsDriveServiceWrapper(
      driveService: WindowsDriveService(authService: _Account(drive)),
      syncEnabled: true,
    );
    await write('First');
  });

  tearDown(() async {
    // A local backup that still waits would read closed boxes.
    await afterTheWait();
    service.desktopServiceForTesting = null;
    await closeAllBoxes();
    await files.delete(recursive: true);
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
    await expectLater(
      service.uploadFromBoxWithNotification(entries()),
      throwsA(isA<SocketException>()),
    );
    expect(setting('lastSyncError'), contains('no network'));
    // The next start finds the device ahead of Drive and tries again.
    drive.error = null;
    expect(await service.uploadIfLocalNewer(), isTrue);
  });

  test('an upload the person asks for is done when Drive has it', () async {
    await Hive.box<dynamic>('settings').put('lastSyncError', 'an old one');
    await service.uploadFromBoxWithNotification(entries());

    expect(drive.uploads, hasLength(1));
    expect(setting('lastSyncError'), isNull);
    expect(setting('lastSyncSuccessAt'), isNotNull);
  });

  test('a change made while an upload runs is uploaded after it', () async {
    drive.gate = Completer<void>();
    service.scheduleUploadFromBox();
    final first = service.flushPendingUpload();
    await drive.started.future;

    await write('Second');
    service.scheduleUploadFromBox();
    await service.flushPendingUpload();
    // The app may be closed right here. The next start has to see that the
    // device is ahead of what this upload brings to Drive.
    final sent =
        (jsonDecode(drive.received!) as Map<String, dynamic>)['lastModified'];
    expect(
      DateTime.parse(
        setting('lastModified')! as String,
      ).isAfter(DateTime.parse(sent as String)),
      isTrue,
    );
    drive.gate!.complete();
    await first;

    expect(drive.uploads, hasLength(2));
    expect(drive.uploads.first, isNot(contains('Second')));
    expect(drive.uploads.last, contains('Second'));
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
    expect(await service.uploadIfLocalNewer(), isFalse);
    // Its refresh button would upload the empty app.
    expect(setting('lastSyncError'), isNull);

    // A new entry is work again, and so is data that was brought back.
    await write('New');
    drive.error = const SocketException('no network');
    service.scheduleUploadFromBox();
    await service.flushPendingUpload();
    expect(await service.uploadIfLocalNewer(), isTrue);

    await BackupRestoreService.clearAllData();
    final restored = await BackupRestoreService.restoreFromPayload(
      localBackups().first,
      createSafetyBackup: false,
    );
    expect(restored.success, isTrue);
    expect(await service.uploadIfLocalNewer(), isTrue);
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
        service.desktopServiceForTesting = null;
        await change();
        await afterTheWait();
        expect(localBackups(), hasLength(1));
        expect((localBackups().single['appSettings'] as Map)[key], value);
      });
    }
  });
}

class _TemporaryPaths extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _TemporaryPaths(this.path);
  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;
  @override
  Future<String?> getApplicationSupportPath() async => path;
}

/// A signed-in account on a computer.
class _Account extends Fake implements WindowsGoogleAuthService {
  _Account(this.drive);
  final _Drive drive;

  @override
  final config = const GoogleDriveConfig(
    fileName: 'twelve_steps_backup.json',
    mimeType: 'application/json',
    scope: 'https://www.googleapis.com/auth/drive.appdata',
    parentFolder: 'appDataFolder',
  );

  @override
  bool get isSignedIn => true;

  @override
  Future<bool> refreshTokenIfNeeded() async => true;

  @override
  Future<GoogleDriveCrudClient?> createDriveClient() async => drive;
}

/// A Drive that can refuse an upload or keep it waiting.
class _Drive extends Fake implements GoogleDriveCrudClient {
  final uploads = <String>[];
  final started = Completer<void>();
  String? received;
  Object? error;
  Completer<void>? gate;

  @override
  Future<List<drive_api.File>> findBackupFiles(String fileNamePattern) async =>
      [];

  @override
  Future<String> createDatedBackupFile(String content, DateTime date) async {
    received = content;
    if (!started.isCompleted) started.complete();
    await gate?.future;
    if (error case final error?) throw error;
    uploads.add(content);
    return 'id';
  }
}
