import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:twelvestepsapp/eighth_step/models/person.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/shared/pages/data_management_tab_mobile.dart'
    as phone;
import 'package:twelvestepsapp/shared/pages/data_management_tab_windows.dart'
    as desktop;

import 'support/hive_test_harness.dart';

/// Keeps what the page asks the system's save window to write.
class _SaveWindow
    with MockPlatformInterfaceMixin
    implements FilePickerPlatform {
  final files = <String>[];

  @override
  dynamic noSuchMethod(Invocation call) {
    if (call.memberName != #saveFile) return super.noSuchMethod(call);
    files.add(utf8.decode(call.namedArguments[#bytes] as List<int>));
    return Future<Uri?>.value(Uri.file('/tmp/backup.json'));
  }
}

/// "Export to JSON" on the real page, on phones and on desktop.
void main() {
  late _SaveWindow window;

  setUpAll(initializeDateFormatting);

  setUp(() async {
    window = _SaveWindow();
    FilePickerPlatform.instance = window;
    await openAllBoxes();
  });

  tearDown(closeAllBoxes);

  Future<void> export(WidgetTester tester, Widget page) async {
    tester.view
      ..physicalSize = const Size(900, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    await tester.runAsync(
      () => tester.pumpWidget(MaterialApp(home: Scaffold(body: page))),
    );
    await settle();
    await tester.runAsync(() => tester.tap(find.text('Export to JSON')));
    await settle();
  }

  Box<InventoryEntry> entries() => Hive.box<InventoryEntry>('entries');
  final pages = <String, Widget Function()>{
    'phones': () => phone.DataManagementTab(box: entries()),
    'desktop': () => desktop.DataManagementTab(box: entries()),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets('$name: an empty 4th Step does not stop the export', (
      tester,
    ) async {
      await tester.runAsync(
        () => Hive.box<Person>(
          'people_box',
        ).add(Person.create(name: 'Søren Ærø', column: ColumnType.yes)),
      );
      expect(entries().isEmpty, isTrue);

      await export(tester, page());

      expect(window.files, hasLength(1));
      final file = json.decode(window.files.single) as Map<String, dynamic>;
      expect(file['entries'], isEmpty);
      expect((file['people'] as List).single['name'], 'Søren Ærø');
    });
  }
}
