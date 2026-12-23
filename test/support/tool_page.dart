import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/agnosticism/models/barrier_power_pair.dart';
import 'package:twelvestepsapp/eighth_step/models/person.dart';
import 'package:twelvestepsapp/fourth_step/models/i_am_definition.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/gratitude/models/gratitude_entry.dart';

import 'hive_test_harness.dart';

/// Draws the home page of one tool, as the app router does.
Future<void> showPage(
  WidgetTester tester,
  Widget page, {
  Size size = const Size(800, 1600),
  String locale = 'en',
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      supportedLocales: const [Locale('en'), Locale('da')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: page,
    ),
  );
  await tester.pumpAndSettle();
}

/// Runs [body] on the real clock and waits for the writes it starts.
/// Why: docs/research/hive-widget-tests.md.
Future<void> act(WidgetTester tester, Future<void> Function() body) async {
  await tester.runAsync(() async {
    await body();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await writesDone([
      Hive.box<InventoryEntry>('entries'),
      Hive.box<IAmDefinition>('i_am_definitions'),
      Hive.box<Person>('people_box'),
      Hive.box<GratitudeEntry>('gratitude_box'),
      Hive.box<BarrierPowerPair>('agnosticism_pairs'),
    ]);
  });
  await tester.pumpAndSettle();
}

/// Runs the action of the button that [target] is, or is in. The button must be
/// on the screen, in reach and enabled.
Future<void> press(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  final action = actionOf(target);
  expect(action, isNotNull, reason: '$target is disabled');
  // Not `=> action()`: that waits for the button's own work, and a deletion
  // waits for an answer to its question.
  await act(tester, () async {
    action!();
  });
}

/// The action of the button around [target], or null when it is disabled.
VoidCallback? actionOf(Finder target) {
  expect(target.hitTestable(), findsOneWidget);
  // A Material button also draws a detector of its own, so buttons go first.
  final around = [target.evaluate().single];
  around.single.visitAncestorElements((e) {
    around.add(e);
    return true;
  });
  final widgets = around.map((e) => e.widget);
  for (final widget in widgets) {
    if (widget is ButtonStyleButton) return widget.onPressed;
    if (widget is IconButton) return widget.onPressed;
    if (widget is ListTile) return widget.onTap;
  }
  return widgets.whereType<GestureDetector>().firstOrNull?.onTap;
}
