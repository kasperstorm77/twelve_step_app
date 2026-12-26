import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:twelvestepsapp/eighth_step/models/person.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/shared/pages/data_management_tab.dart';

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

/// "Export to JSON", and the question before an import, on the real page.
void main() {
  late _SaveWindow window;

  setUpAll(initializeDateFormatting);

  setUp(() async {
    window = _SaveWindow();
    FilePickerPlatform.instance = window;
    await openAllBoxes();
  });

  tearDown(closeAllBoxes);

  Future<void> tapButton(
    WidgetTester tester,
    String label, {
    String locale = 'en',
  }) async {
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
      () => tester.pumpWidget(
        MaterialApp(
          locale: Locale(locale),
          supportedLocales: const [Locale('en'), Locale('da')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const Scaffold(body: DataManagementTab()),
        ),
      ),
    );
    await settle();
    await tester.runAsync(() => tester.tap(find.text(label)));
    await settle();
  }

  Box<InventoryEntry> entries() => Hive.box<InventoryEntry>('entries');
  testWidgets('an empty 4th Step does not stop the export', (tester) async {
    await tester.runAsync(
      () => Hive.box<Person>(
        'people_box',
      ).add(Person(name: 'Søren Ærø', column: ColumnType.yes)),
    );
    expect(entries().isEmpty, isTrue);

    await tapButton(tester, 'Export to JSON');

    expect(window.files, hasLength(1));
    final file = json.decode(window.files.single) as Map<String, dynamic>;
    expect(file['entries'], isEmpty);
    expect((file['people'] as List).single['name'], 'Søren Ærø');
  });

  test('the Mac lets the app use the files a person picks', () {
    // Without it, export and import ended in an error before a window opened.
    for (final build in ['DebugProfile', 'Release']) {
      expect(
        File('macos/Runner/$build.entitlements').readAsStringSync(),
        matches(
          r'com\.apple\.security\.files\.user-selected\.read-write</key>\s*<true/>',
        ),
        reason: build,
      );
    }
  });

  for (final (locale, button, replaced) in [
    ('en', 'Import from JSON', 'REPLACE your current data in every tool'),
    ('da', 'Importer fra JSON', 'ERSTATTE dine nuværende data i alle de'),
  ]) {
    testWidgets('$locale: the question tells what is replaced', (tester) async {
      await tapButton(tester, button, locale: locale);

      final question = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining(replaced),
      );
      expect(question, findsOneWidget);
      final text = tester.widget<Text>(question).data!;
      expect(text, isNot(contains('Google Drive')));
      expect(text, isNot(contains('I Am')));
    });
  }
}
