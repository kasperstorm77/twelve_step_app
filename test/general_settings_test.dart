import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/shared/pages/data_management_page.dart';

import 'support/hive_test_harness.dart';

void main() {
  setUpAll(initializeDateFormatting);
  setUp(openAllBoxes);
  tearDown(closeAllBoxes);

  testWidgets('leaving while the settings are saved', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: GeneralSettingsTab())),
    );
    tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged!(true);
    await tester.pump();
    final save = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    await tester.runAsync(() async {
      save.onPressed!();
      // The settings are still being written when the page closes.
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await writesDone([Hive.box<dynamic>('settings')]);
      // The local backup waits a second and needs the boxes.
      await Future<void>.delayed(const Duration(milliseconds: 1400));
    });

    expect(tester.takeException(), isNull);
    expect(Hive.box<dynamic>('settings').values, contains(true));
  });
}
