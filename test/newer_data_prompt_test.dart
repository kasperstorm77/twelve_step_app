import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:twelvestepsapp/fourth_step/models/i_am_definition.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/shared/localizations.dart';
import 'package:twelvestepsapp/shared/services/all_apps_drive_service.dart';
import 'package:twelvestepsapp/shared/services/backup_restore_service.dart';
import 'package:twelvestepsapp/shared/services/local_backup_service.dart';
import 'package:twelvestepsapp/shared/services/sync_payload_builder.dart';
import 'package:twelvestepsapp/shared/widgets/newer_data_prompt.dart';
import 'package:twelvestepsapp/shared/widgets/sync_status.dart';

import 'support/fake_drive.dart';
import 'support/hive_test_harness.dart';

/// The question at start-up when Drive has newer data, with the real restore.
///
/// A fetch that fails has to say so, and the older data on the device must not
/// be uploaded as the newest.
void main() {
  late Directory files;
  final drive = AllAppsDriveService.instance;

  setUp(() async {
    await openAllBoxes();
    files = await Directory.systemTemp.createTemp('newer_data_');
    PathProviderPlatform.instance = TemporaryPaths(files.path);
    LocalBackupService.instance.resetLegacyMigrationForTesting();
    await Hive.box<IAmDefinition>(
      'i_am_definitions',
    ).add(IAmDefinition(id: 'local', name: 'Local'));
    await Hive.box<InventoryEntry>(
      'entries',
    ).add(InventoryEntry('Local', null, null, null, null, id: 'local'));
    drive.blockUploads();
  });

  tearDown(() async {
    BackupRestoreService.afterSectionWriteForTest = null;
    drive.unblockUploads();
    await closeAllBoxes();
    await files.delete(recursive: true);
  });

  /// The local data as another device would have uploaded it, with one change.
  String newerBackup() {
    final payload = SyncPayloadBuilder.buildPayload();
    (payload['iAmDefinitions'] as List).first['id'] = 'from-drive';
    return jsonEncode(payload);
  }

  /// Shows the question, answers it with [answer], and returns what the
  /// person then reads.
  Future<List<String>> ask(
    WidgetTester tester, {
    required String answer,
    String language = 'en',
    String? content,
    Future<bool> Function(
          BuildContext, {
          Future<String?> Function() downloadNewest,
        })
        question =
        showNewerDataPrompt,
    void Function(bool)? onDone,
    Future<void> Function(BuildContext page)? beforeAnswer,
  }) async {
    late BuildContext page;
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        supportedLocales: const [Locale('en'), Locale('da')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: Builder(
            builder: (context) {
              page = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    // The restore writes to Hive, so it has to start on the real clock.
    late Future<bool> done;
    await tester.runAsync(() async {
      done = question(page, downloadNewest: () async => content);
    });
    await tester.pumpAndSettle();
    if (beforeAnswer != null) {
      await beforeAnswer(page);
    }
    await tester.runAsync(() async {
      await tester.tap(find.text(t(page, answer)));
      final result = await done;
      onDone?.call(result);
    });

    final read = <String>[];
    for (var second = 0; second < 8; second++) {
      await tester.pump(const Duration(seconds: 1));
      for (final text in tester.widgetList<Text>(
        find.descendant(of: find.byType(SnackBar), matching: find.byType(Text)),
      )) {
        if (!read.contains(text.data)) read.add(text.data!);
      }
    }
    return read;
  }

  String iAm() => Hive.box<IAmDefinition>('i_am_definitions').values.single.id;

  int safetyBackups() => files
      .listSync(recursive: true)
      .where((file) => file.path.endsWith('.json'))
      .length;

  for (final (language, failed, incomplete, success) in const [
    ('en', 'Fetch failed', 'could not be put back in full', 'Restored:'),
    ('da', 'Hentning fejlede', 'kunne ikke sættes helt tilbage', 'Gendannet:'),
  ]) {
    testWidgets('$language: a file that cannot be restored', (tester) async {
      BackupRestoreService.afterSectionWriteForTest = (section) async {
        if (section == 'entries') throw StateError('the disk is full');
      };

      final read = await ask(
        tester,
        answer: 'fetch',
        language: language,
        content: newerBackup(),
      );

      expect(read, contains(startsWith(failed)));
      expect(read, isNot(contains(startsWith(success))));
      expect(read, isNot(contains(contains(incomplete))));
      expect(iAm(), 'local');
      expect(drive.uploadsBlocked, isTrue);
      expect(safetyBackups(), 1);
    });

    testWidgets('$language: a restore that could not be undone', (
      tester,
    ) async {
      BackupRestoreService.afterSectionWriteForTest = (section) async {
        if (section == 'entries') {
          await Hive.box<IAmDefinition>('i_am_definitions').close();
          throw StateError('the disk is full');
        }
      };

      final read = await ask(
        tester,
        answer: 'fetch',
        language: language,
        content: newerBackup(),
      );

      expect(read, contains(contains(incomplete)));
      expect(read, isNot(contains(startsWith(success))));
      expect(drive.uploadsBlocked, isTrue);
      expect(safetyBackups(), 1);
    });
  }

  for (final (what, content) in const [
    ('nothing could be downloaded', null),
    ('the file is not a backup', 'not json'),
  ]) {
    testWidgets('$what: says so and keeps uploads blocked', (tester) async {
      final read = await ask(tester, answer: 'fetch', content: content);

      expect(read, contains(startsWith('Fetch failed')));
      expect(iAm(), 'local');
      expect(drive.uploadsBlocked, isTrue);
    });
  }

  testWidgets('a fetch that works replaces the data and frees uploads', (
    tester,
  ) async {
    final read = await ask(tester, answer: 'fetch', content: newerBackup());

    expect(read, contains(startsWith('Restored:')));
    expect(iAm(), 'from-drive');
    expect(drive.uploadsBlocked, isFalse);
  });

  testWidgets('keeping the local data frees uploads', (tester) async {
    await ask(tester, answer: 'keep_local', content: newerBackup());

    expect(iAm(), 'local');
    expect(drive.uploadsBlocked, isFalse);
  });

  // "Backup to Drive", the refresh button, the sync switch and an import.
  for (final (what, answer, works, goesAhead) in const [
    ('a fetch that fails', 'fetch', false, false),
    ('a fetch that works', 'fetch', true, false),
    ('keeping the local data', 'keep_local', true, true),
  ]) {
    testWidgets('an upload by hand while blocked asks first: $what', (
      tester,
    ) async {
      bool? allowed;
      await ask(
        tester,
        answer: answer,
        content: works ? newerBackup() : null,
        question: mayUploadNow,
        onDone: (result) => allowed = result,
      );
      expect(allowed, goesAhead);
    });
  }

  testWidgets('the back button is no answer', (tester) async {
    await ask(
      tester,
      answer: 'keep_local',
      beforeAnswer: (page) async {
        // Asked for twice, it is there once.
        unawaited(showNewerDataPrompt(page));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Newer Data Available'), findsOneWidget);
        expect(drive.uploadsBlocked, isTrue);
      },
    );
    expect(drive.uploadsBlocked, isFalse);
  });

  testWidgets('the status line follows when uploads are free again', (
    tester,
  ) async {
    await tester.runAsync(
      () => Hive.box<dynamic>('settings').put('syncEnabled', true),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SyncStatus(onRefresh: () {})),
      ),
    );
    expect(find.text('Newer Data Available'), findsOneWidget);

    drive.unblockUploads();
    await tester.pump();
    await tester.pump();
    expect(find.text('Newer Data Available'), findsNothing);
  });
}
