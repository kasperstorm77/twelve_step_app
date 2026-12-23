import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/shared/pages/data_management_tab.dart';
import 'package:twelvestepsapp/shared/services/all_apps_drive_service.dart';
import 'package:twelvestepsapp/shared/services/backup_file.dart';
import 'package:twelvestepsapp/shared/services/google_drive/drive_backups.dart';
import 'package:twelvestepsapp/shared/services/local_backup_service.dart';
import 'package:twelvestepsapp/shared/services/sync_payload_builder.dart';

import 'support/fake_drive.dart';
import 'support/hive_test_harness.dart';

/// The page as the person uses it: signing in, and bringing a backup back.
void main() {
  final service = AllAppsDriveService.instance;
  late Directory files;
  late FakeDrive drive;
  late FakeAccount account;

  Box<InventoryEntry> entries() => Hive.box<InventoryEntry>('entries');
  List<String?> written() =>
      entries().values.map((entry) => entry.resentment).toList();

  String backupWith(String text, {required DateTime changed}) {
    final payload = SyncPayloadBuilder.buildPayload();
    payload['lastModified'] = changed.toUtc().toIso8601String();
    payload['entries'] = [
      InventoryEntry(text, null, null, null, null).toJson(),
    ];
    return jsonEncode(payload);
  }

  final monday = DateTime.utc(2026, 12, 21, 9);
  final tuesday = DateTime.utc(2026, 12, 22, 9);

  setUp(() async {
    files = await Directory.systemTemp.createTemp('data_management_');
    PathProviderPlatform.instance = TemporaryPaths(files.path);
    LocalBackupService.instance.resetLegacyMigrationForTesting();
    await openAllBoxes();
    await entries().add(InventoryEntry('Mine', null, null, null, null));
    drive = FakeDrive();
    account = FakeAccount(drive, isSignedIn: false)..remembered = false;
    service.driveForTesting = DriveBackups(account);
  });

  tearDown(() async {
    service.driveForTesting = null;
    LocalBackupService.instance.cancelPendingBackup();
    await closeAllBoxes();
    await files.delete(recursive: true);
  });

  /// Lets the page work until [text] is there.
  Future<void> waitFor(WidgetTester tester, Finder text) async {
    for (var i = 0; i < 100 && text.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(text, findsWidgets);
  }

  Future<void> open(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(900, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(
      () => tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: DataManagementTab())),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(WidgetTester tester, Finder button) async {
    await tester.runAsync(() => tester.tap(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> signedIn() async {
    account
      ..isSignedIn = true
      ..remembered = true;
    await service.initialize();
  }

  testWidgets('signing in on a device with data asks before anything is sent', (
    tester,
  ) async {
    drive.add(backupWith('Drive', changed: monday), created: monday);
    await open(tester);
    await tap(tester, find.text('Sign In with Google'));
    await waitFor(tester, find.text('Newer Data Available'));
    expect(drive.uploads, isEmpty);

    await tap(tester, find.text('Fetch'));
    await waitFor(tester, find.textContaining('Restored:'));
    expect(written(), ['Drive']);
    expect(drive.uploads, isEmpty);
    expect(service.uploadsBlocked, isFalse);
    expect(service.syncEnabled, isTrue);
  });

  testWidgets('signing in to an empty Drive sends the data there', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.text('Sign In with Google'));
    await waitFor(tester, find.textContaining('Backed up to Google Drive'));
    expect(drive.uploads.single, contains('Mine'));
  });

  testWidgets('an older backup in Drive is chosen once', (tester) async {
    drive
      ..add(backupWith('Monday', changed: monday), created: monday)
      ..add(backupWith('Tuesday', changed: tuesday), created: tuesday);
    await tester.runAsync(signedIn);
    await open(tester);
    await waitFor(tester, find.textContaining('(latest)'));

    await tap(tester, find.textContaining('(latest)'));
    final older = BackupFile.tryParse(drive.files.first.name)!.label;
    await tap(tester, find.text(older).last);
    await tap(tester, find.text('Restore from Backup'));
    await tap(tester, find.text('Continue'));
    await waitFor(tester, find.textContaining('Restored:'));
    expect(written(), ['Monday']);

    // The next start does not ask whether to fetch Tuesday's again.
    await tester.runAsync(() async {
      service.driveForTesting = DriveBackups(account);
      await service.syncWithDrive();
    });
    expect(service.uploadsBlocked, isFalse);
    expect(drive.uploads.single, contains('Monday'));
  });

  testWidgets('a list from before the last upload', (tester) async {
    drive.add(backupWith('Monday', changed: monday), created: monday);
    await tester.runAsync(() async {
      await signedIn();
      await Hive.box<dynamic>(
        'settings',
      ).put('lastModified', monday.toIso8601String());
    });
    await open(tester);
    await waitFor(tester, find.textContaining('(latest)'));
    // Another part of the app uploads while the page shows Monday as latest.
    await tester.runAsync(service.uploadNow);

    await tap(tester, find.text('Restore from Backup'));
    await tap(tester, find.text('Continue'));
    await waitFor(tester, find.textContaining('Restored:'));
    await tester.runAsync(service.syncWithDrive);
    expect(written(), ['Monday']);
    expect(drive.uploads.last, contains('Monday'));
  });

  testWidgets('an upload from the page is the latest in the list', (
    tester,
  ) async {
    drive.add(backupWith('Monday', changed: monday), created: monday);
    await tester.runAsync(() async {
      await signedIn();
      await Hive.box<dynamic>(
        'settings',
      ).put('lastModified', monday.toIso8601String());
    });
    await open(tester);
    await waitFor(tester, find.textContaining('(latest)'));
    await tap(tester, find.text('Upload to Google Drive (Manual)'));
    await waitFor(tester, find.textContaining('Backed up to Google Drive'));
    final newest = BackupFile.tryParse(drive.files.last.name)!.label;
    await waitFor(tester, find.text('$newest (latest)'));
  });

  testWidgets('sync turned on in an empty app uploads nothing', (tester) async {
    drive.add(backupWith('Monday', changed: monday), created: monday);
    await tester.runAsync(() async {
      await signedIn();
      await entries().clear();
      await Hive.box<dynamic>('settings').putAll({
        'lastModified': monday.toIso8601String(),
        'syncEnabled': false,
      });
    });
    await open(tester);
    await tap(tester, find.byType(Switch));
    await waitFor(tester, find.textContaining('(latest)'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    expect(service.syncEnabled, isTrue);
    expect(drive.uploads, isEmpty);
  });

  testWidgets('"Clear all" stops when its backup cannot be made', (
    tester,
  ) async {
    await open(tester);
    // A file stands where the folder of backups would be.
    await tester.runAsync(() async {
      final folder = Directory('${files.path}/backups');
      if (await folder.exists()) await folder.delete(recursive: true);
      await File(folder.path).writeAsString('');
    });
    await tap(tester, find.text('Clear All Data'));
    await tap(tester, find.text('Clear All Data').last);
    await waitFor(tester, find.byType(SnackBar));
    expect(written(), ['Mine']);
  });

  testWidgets('a list that cannot be read is no empty list', (tester) async {
    drive.error = const SocketException('Failed host lookup');
    await tester.runAsync(signedIn);
    await open(tester);
    await waitFor(tester, find.textContaining('No connection to Google Drive'));
    expect(find.textContaining('SocketException'), findsNothing);
  });

  testWidgets('a backup that is gone is said to be gone', (tester) async {
    drive.add(backupWith('Drive', changed: monday), created: monday);
    await tester.runAsync(signedIn);
    await open(tester);
    await waitFor(tester, find.textContaining('(latest)'));
    drive
      ..files.clear()
      ..contents.clear();
    await tap(tester, find.text('Restore from Backup'));
    await tap(tester, find.text('Continue'));
    await waitFor(tester, find.text('This backup is no longer there'));
    expect(written(), ['Mine']);
  });

  testWidgets('a local backup is made, listed and brought back', (
    tester,
  ) async {
    await open(tester);
    await waitFor(tester, find.text('No backups available'));
    await tap(tester, find.text('Create Local Backup'));
    await waitFor(tester, find.textContaining('(latest)'));

    await tester.runAsync(() => entries().clear());
    await tap(tester, find.text('Restore from Backup'));
    await tap(tester, find.text('Continue'));
    await waitFor(tester, find.textContaining('Restored:'));
    expect(written(), ['Mine']);
  });
}
