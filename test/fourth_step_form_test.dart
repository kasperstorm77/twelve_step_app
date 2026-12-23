import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:twelvestepsapp/fourth_step/models/i_am_definition.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/fourth_step/pages/fourth_step_home.dart';
import 'package:twelvestepsapp/fourth_step/services/inventory_service.dart';
import 'package:twelvestepsapp/shared/utils/unsaved_drafts.dart';

import 'support/hive_test_harness.dart';
import 'support/tool_page.dart';

/// Keeps what the page asks the system's save window to write.
class _SaveWindow
    with MockPlatformInterfaceMixin
    implements FilePickerPlatform {
  List<int>? bytes;

  @override
  dynamic noSuchMethod(Invocation call) {
    if (call.memberName != #saveFile) return super.noSuchMethod(call);
    bytes = call.namedArguments[#bytes] as List<int>;
    return Future<Uri?>.value(Uri.file('/tmp/export.csv'));
  }
}

/// The 4th Step form keeps what the person wrote, and saves it in the right
/// place.
void main() {
  setUp(() async {
    UnsavedDrafts.clear();
    await openAllBoxes();
  });
  tearDown(closeAllBoxes);

  Box<InventoryEntry> entries() => Hive.box<InventoryEntry>('entries');
  Box<IAmDefinition> iAms() => Hive.box<IAmDefinition>('i_am_definitions');

  InventoryEntry entry(
    String text,
    int order, {
    String? part,
    List<String>? iAmIds,
    InventoryCategory? category,
  }) => InventoryEntry(
    text,
    null,
    null,
    part,
    null,
    id: 'id of $text',
    order: order,
    iAmIds: iAmIds,
    category: category,
  );

  List<String> shown() =>
      InventoryService().getAllEntries().map((e) => e.safeResentment).toList();

  Future<void> seed(WidgetTester tester, List<InventoryEntry> all) =>
      tester.runAsync(() => entries().addAll(all));

  final firstField = find.byType(TextField).first;
  String firstText(WidgetTester tester) =>
      tester.widget<TextField>(firstField).controller!.text;

  Future<void> openTab(WidgetTester tester, String name) async {
    await tester.tap(find.widgetWithText(Tab, name));
    await tester.pumpAndSettle();
  }

  /// Opens the entry in row [row] of the list for editing.
  Future<void> edit(WidgetTester tester, int row) async {
    await openTab(tester, 'Entries');
    await press(tester, find.byIcon(Icons.edit).at(row));
  }

  testWidgets('a record that took the number of the edited one is not '
      'overwritten', (tester) async {
    await seed(tester, [entry('Mine', 1)]);
    await showPage(tester, const ModularInventoryHome());
    await edit(tester, 0);
    await tester.enterText(firstField, 'Mine, longer');
    await act(tester, () async {
      await entries().clear();
      await entries().add(entry('Another', 1));
    });

    await press(tester, find.text('Save Changes'));

    expect(shown(), ['Mine, longer', 'Another']);
  });

  testWidgets('an edit keeps its place, its id and its number', (tester) async {
    await seed(tester, [entry('Old', 1), entry('New', 2)]);
    await showPage(tester, const ModularInventoryHome());
    await edit(tester, 1);
    await tester.enterText(firstField, 'Old, edited');

    await press(tester, find.text('Save Changes'));

    expect(shown(), ['New', 'Old, edited']);
    expect(entries().get(0)!.id, 'id of Old');
  });

  for (final compact in [false, true]) {
    testWidgets('deleting the edited entry closes the edit '
        '(compact: $compact)', (tester) async {
      await tester.runAsync(
        () => Hive.box<dynamic>(
          'settings',
        ).put('fourth_step_compact_view_enabled', compact),
      );
      await seed(tester, [entry('One', 1), entry('Two', 2)]);
      await showPage(tester, const ModularInventoryHome());
      await edit(tester, 0);
      await openTab(tester, 'Entries');

      await press(tester, find.byIcon(Icons.delete).first);
      await press(tester, find.widgetWithText(TextButton, 'Delete'));

      expect(shown(), ['One']);
      expect(find.byIcon(Icons.delete), findsOneWidget, reason: 'same tab');
      await openTab(tester, 'Form');
      expect(firstText(tester), isEmpty);
      expect(find.text('Save Changes'), findsNothing);
    });
  }

  testWidgets('deleting another entry leaves the edit open', (tester) async {
    await seed(tester, [entry('One', 1), entry('Two', 2)]);
    await showPage(tester, const ModularInventoryHome());
    await edit(tester, 0);
    await openTab(tester, 'Entries');
    await press(tester, find.byIcon(Icons.delete).last);
    await press(tester, find.widgetWithText(TextButton, 'Delete'));
    await openTab(tester, 'Form');

    expect(firstText(tester), 'Two');
    expect(find.text('Save Changes'), findsOneWidget);
  });

  group('text that is not saved', () {
    testWidgets('is there again after the page was closed', (tester) async {
      await tester.runAsync(
        () => iAms().add(IAmDefinition(id: 'boss', name: 'A boss')),
      );
      await showPage(tester, const ModularInventoryHome(key: ValueKey(1)));
      await tester.enterText(firstField, 'Half a thought');
      await press(tester, find.byIcon(Icons.person_add_outlined));
      await press(tester, find.text('A boss'));
      await tester.tap(find.byType(DropdownButtonFormField<InventoryCategory>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fear').last);
      await tester.pumpAndSettle();

      // The same place in the tree, as after a restore: the new page opens
      // before the old one is disposed.
      await showPage(tester, const ModularInventoryHome(key: ValueKey(2)));

      expect(firstText(tester), 'Half a thought');
      await press(tester, find.text('Add Entry'));
      expect(entries().values.single.safeResentment, 'Half a thought');
      expect(entries().values.single.effectiveIAmIds, ['boss']);
      expect(entries().values.single.category, InventoryCategory.fear);

      await showPage(tester, const ModularInventoryHome(key: ValueKey(3)));
      expect(firstText(tester), isEmpty, reason: 'it was saved');
    });

    testWidgets('of an edit goes on in the same entry', (tester) async {
      await seed(tester, [entry('One', 1), entry('Two', 2)]);
      await showPage(tester, const ModularInventoryHome());
      await edit(tester, 1);
      await tester.enterText(firstField, 'One, edited');
      await showPage(tester, const SizedBox());
      await tester.runAsync(() async {
        // As a restore: other numbers, the same ids.
        await entries().clear();
        await entries().addAll([
          entry('Zero', 1),
          entry('Two', 3),
          entry('One', 2),
        ]);
      });
      await showPage(tester, const ModularInventoryHome());

      expect(firstText(tester), 'One, edited');
      await press(tester, find.text('Save Changes'));
      expect(shown(), ['Two', 'One, edited', 'Zero']);
    });

    testWidgets('of an edit becomes a new entry when the old one is gone', (
      tester,
    ) async {
      await seed(tester, [entry('One', 1)]);
      await showPage(tester, const ModularInventoryHome());
      await edit(tester, 0);
      await tester.enterText(firstField, 'One, edited');
      await showPage(tester, const SizedBox());
      await tester.runAsync(entries().clear);
      await showPage(tester, const ModularInventoryHome());

      expect(firstText(tester), 'One, edited');
      await press(tester, find.text('Add Entry'));
      expect(shown(), ['One, edited']);
      expect(entries().values.single.order, 1);
    });

    testWidgets('does not come back after "Clear all"', (tester) async {
      await showPage(tester, const ModularInventoryHome(key: ValueKey(1)));
      await tester.enterText(firstField, 'Gone');
      UnsavedDrafts.clear();
      await showPage(tester, const ModularInventoryHome(key: ValueKey(2)));

      expect(firstText(tester), isEmpty);
    });

    testWidgets('is not replaced by an entry before the person says so', (
      tester,
    ) async {
      await seed(tester, [entry('Saved', 1)]);
      await showPage(tester, const ModularInventoryHome());
      await tester.enterText(firstField, 'Not saved');

      await edit(tester, 0);
      expect(find.text('You have unsaved changes'), findsOneWidget);
      await press(tester, find.text('Cancel'));
      await openTab(tester, 'Form');
      expect(firstText(tester), 'Not saved');

      await edit(tester, 0);
      await press(tester, find.text('Discard'));
      expect(firstText(tester), 'Saved');
      expect(find.text('Save Changes'), findsOneWidget);
    });
  });

  testWidgets('an empty form cannot be saved', (tester) async {
    await showPage(tester, const ModularInventoryHome());
    expect(actionOf(find.text('Add Entry')), isNull);

    await tester.enterText(firstField, '   ');
    await tester.pump();
    expect(actionOf(find.text('Add Entry')), isNull);

    await tester.enterText(find.byType(TextField).last, 'A shortcoming');
    await tester.pump();
    expect(actionOf(find.text('Add Entry')), isNotNull);
  });

  testWidgets('the X on an "I Am" removes that one, and a deleted "I Am" is '
      'not saved', (tester) async {
    await tester.runAsync(
      () => iAms().addAll([
        IAmDefinition(id: 'a', name: 'First'),
        IAmDefinition(id: 'b', name: 'Second'),
      ]),
    );
    await seed(tester, [
      entry('Entry', 1, iAmIds: ['deleted', 'a', 'b']),
    ]);
    await showPage(tester, const ModularInventoryHome());
    await edit(tester, 0);

    await press(tester, find.byIcon(Icons.clear).first);
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);

    await press(tester, find.text('Save Changes'));
    expect(entries().values.single.effectiveIAmIds, ['b']);
  });

  testWidgets('a tap beside the "I Am" dialog does not throw its text away', (
    tester,
  ) async {
    await showPage(tester, const ModularInventoryHome());
    await press(tester, find.byIcon(Icons.person_add_outlined));
    await press(tester, find.text('Add I Am'));
    await tester.enterText(find.byType(TextField).at(5), 'A friend');
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('A friend'), findsOneWidget);

    await press(tester, find.text('Save Changes'));
    expect(iAms().values.single.name, 'A friend');
    expect(find.text('A friend'), findsOneWidget, reason: 'chosen at once');
  });

  testWidgets('an "I Am" is edited and added in Settings', (tester) async {
    await tester.runAsync(
      () => iAms().add(IAmDefinition(id: 'a', name: 'First')),
    );
    await showPage(tester, const ModularInventoryHome());
    await openTab(tester, 'Settings');
    await press(tester, find.byIcon(Icons.edit));
    await tester.enterText(find.byType(TextField).first, 'Renamed');
    await press(tester, find.text('Save Changes'));
    expect(iAms().values.single.id, 'a');
    expect(iAms().values.single.name, 'Renamed');

    await press(tester, find.text('Add I Am'));
    await tester.enterText(find.byType(TextField).first, 'Second');
    await tester.enterText(find.byType(TextField).last, 'Why');
    await press(tester, find.text('Save Changes'));
    expect(iAms().values.map((d) => (d.name, d.reasonToExist)), [
      ('Renamed', null),
      ('Second', 'Why'),
    ]);
  });

  testWidgets('the CSV export has the order of the list, and no text that a '
      'spreadsheet runs as a formula', (tester) async {
    final window = _SaveWindow();
    FilePickerPlatform.instance = window;
    await seed(tester, [
      entry('oldest', 1, part: '- lied to "him"; twice'),
      entry('newest', 3, part: '=1+1'),
      entry('middle', 2, part: 'plain - text'),
    ]);
    await showPage(tester, const ModularInventoryHome());
    await openTab(tester, 'Settings');
    await press(tester, find.text('Export to CSV'));

    expect(window.bytes!.take(3), [0xEF, 0xBB, 0xBF]);
    final rows = const LineSplitter().convert(utf8.decode(window.bytes!));
    expect(rows.skip(1), [
      '3;Resentments;newest;;;;"\'=1+1";',
      '2;Resentments;middle;;;;plain - text;',
      '1;Resentments;oldest;;;;"\'- lied to ""him""; twice";',
    ]);
  });
}
