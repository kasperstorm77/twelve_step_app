import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/agnosticism/models/barrier_power_pair.dart';
import 'package:twelvestepsapp/agnosticism/pages/pair_form_page.dart';
import 'package:twelvestepsapp/app/app_module.dart';
import 'package:twelvestepsapp/fourth_step/models/i_am_definition.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/shared/services/backup_restore_service.dart';
import 'package:twelvestepsapp/shared/services/locale_provider.dart';
import 'package:twelvestepsapp/shared/services/sync_payload_builder.dart';
import 'package:twelvestepsapp/shared/widgets/restore_result_message.dart';

import 'support/hive_test_harness.dart';
import 'support/tool_page.dart';

/// Hive numbers records anew after a restore. An entry that was open for
/// editing must not be saved over the one that has its old number now.
void main() {
  setUp(openAllBoxes);
  tearDown(closeAllBoxes);

  Box<InventoryEntry> entries() => Hive.box<InventoryEntry>('entries');
  InventoryEntry entry(String text, int order) =>
      InventoryEntry(text, null, null, null, null, id: text, order: order);

  testWidgets('a restore closes the entry that is being edited', (
    tester,
  ) async {
    late Map<String, dynamic> backup;
    await tester.runAsync(() async {
      await entries().add(entry('Restored one', 1));
      await entries().add(entry('Restored two', 2));
      backup = SyncPayloadBuilder.buildPayload();
      await entries().clear();
      await entries().add(entry('Old', 1));
    });

    await tester.pumpWidget(
      ModularApp(
        module: AppModule(),
        child: Builder(
          builder: (context) =>
              MaterialApp.router(routerConfig: Modular.routerConfig),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entries'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit).first);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Old'), findsOneWidget);

    await tester.runAsync(() async {
      final result = await BackupRestoreService.restoreFromPayload(
        backup,
        createSafetyBackup: false,
      );
      expect(result.success, isTrue);
    });
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'Old'), findsNothing);
    expect(find.text('Save Changes'), findsNothing);
    expect(entries().values.map((e) => e.safeResentment), [
      'Restored one',
      'Restored two',
    ]);
  });

  testWidgets('the language of the backup is on the screen at once', (
    tester,
  ) async {
    await tester.pumpWidget(
      ModularApp(
        module: AppModule(),
        child: Builder(
          builder: (context) =>
              MaterialApp.router(routerConfig: Modular.routerConfig),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final locale = Modular.get<LocaleProvider>();
    var told = 0;
    locale.addListener(() => told++);
    await tester.runAsync(() async {
      final backup = SyncPayloadBuilder.buildPayload();
      (backup['appSettings'] as Map)['language'] = 'da';
      final result = await BackupRestoreService.restoreFromPayload(
        backup,
        createSafetyBackup: false,
      );
      expect(result.success, isTrue);
    });
    await tester.pumpAndSettle();
    expect(locale.locale, const Locale('da'));
    expect(told, 1);
  });

  testWidgets('the message after a restore is in the restored language', (
    tester,
  ) async {
    await tester.pumpWidget(
      ModularApp(
        module: AppModule(),
        child: Builder(
          builder: (context) => ListenableBuilder(
            listenable: Modular.get<LocaleProvider>(),
            builder: (context, _) => MaterialApp.router(
              locale: Modular.get<LocaleProvider>().locale,
              supportedLocales: const [Locale('en'), Locale('da')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              routerConfig: Modular.routerConfig,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final messenger = ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold).first),
    );
    await tester.runAsync(() async {
      final backup = SyncPayloadBuilder.buildPayload();
      (backup['appSettings'] as Map)['language'] = 'da';
      final result = await BackupRestoreService.restoreFromPayload(
        backup,
        createSafetyBackup: false,
      );
      showRestoreResult(messenger, result);
    });
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Gendannet:'), findsOneWidget);
    expect(find.textContaining('Restored:'), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  group('a question that stays open over a restore', () {
    Box<IAmDefinition> definitions() =>
        Hive.box<IAmDefinition>('i_am_definitions');
    List<(String, String)> stored() =>
        definitions().values.map((d) => (d.id, d.name)).toList();

    /// Opens the first "I Am" by [icon]; then a restore puts [restored] there.
    Future<void> askAndRestore(
      WidgetTester tester,
      IconData icon,
      List<IAmDefinition> restored, {
      List<Object> entries = const [],
    }) async {
      await tester.runAsync(
        () => definitions().add(IAmDefinition(id: 'a', name: 'Mine')),
      );
      await tester.pumpWidget(
        ModularApp(
          module: AppModule(),
          child: Builder(
            builder: (context) =>
                MaterialApp.router(routerConfig: Modular.routerConfig),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await press(tester, find.byIcon(icon));
      await tester.runAsync(() async {
        final backup = SyncPayloadBuilder.buildPayload();
        backup['iAmDefinitions'] = [
          for (final d in restored) {'id': d.id, 'name': d.name},
        ];
        backup['entries'] = entries;
        final result = await BackupRestoreService.restoreFromPayload(
          backup,
          createSafetyBackup: false,
        );
        expect(result.success, isTrue);
      });
      await tester.pumpAndSettle();
    }

    final other = IAmDefinition(id: 'b', name: 'From the other device');

    testWidgets('saves its own "I Am"', (tester) async {
      await askAndRestore(tester, Icons.edit, [
        other,
        IAmDefinition(id: 'a', name: 'Older'),
      ]);
      await press(tester, find.text('Save Changes'));
      expect(stored(), [('b', other.name), ('a', 'Mine')]);
    });

    testWidgets('saves one that is gone as it was', (tester) async {
      await askAndRestore(tester, Icons.edit, [other]);
      await press(tester, find.text('Save Changes'));
      expect(stored(), [('b', other.name), ('a', 'Mine')]);
    });

    testWidgets('deletes no other "I Am"', (tester) async {
      await askAndRestore(tester, Icons.delete, [other]);
      await press(tester, find.text('Delete I Am').last);
      expect(stored(), [('b', other.name)]);
    });

    testWidgets('says why it keeps one that is in use now', (tester) async {
      await askAndRestore(
        tester,
        Icons.delete,
        [IAmDefinition(id: 'a', name: 'Mine')],
        entries: [
          {
            'id': 'entry',
            'resentment': 'Someone',
            'iAmIds': ['a'],
          },
        ],
      );
      await press(tester, find.text('Delete I Am').last);
      expect(stored(), [('a', 'Mine')]);
      expect(find.textContaining('Cannot delete'), findsOneWidget);
    });
  });

  for (final editing in [true, false]) {
    testWidgets('a pair without a place on the paper goes to the archive, '
        '${editing ? 'edited' : 'new'}', (tester) async {
      final pairs = Hive.box<BarrierPowerPair>('agnosticism_pairs');
      BarrierPowerPair pair(String id) => BarrierPowerPair(
        id: id,
        barrier: 'Barrier $id',
        power: 'Power $id',
        connectedFear: 'Fear $id',
        createdAt: DateTime(2026),
      );
      final mine = pair('mine');
      await tester.runAsync(() => pairs.put(mine.id, mine));
      await showPage(
        tester,
        PairFormPage(box: pairs, editingPair: editing ? mine : null),
      );
      for (final (index, text) in const ['One', 'Two', 'Three'].indexed) {
        await tester.enterText(find.byType(TextFormField).at(index), text);
      }
      await tester.runAsync(() async {
        await pairs.clear();
        for (final id in 'abcde'.split('')) {
          await pairs.put(id, pair(id));
        }
      });
      await press(tester, find.byType(FilledButton));
      expect(pairs, hasLength(6));
      final saved = pairs.values.singleWhere((pair) => pair.barrier == 'One');
      expect(saved.isArchived, isTrue);
      expect((saved.connectedFear, saved.power), ('Two', 'Three'));
    });
  }
}
