import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/eighth_step/models/person.dart';
import 'package:twelvestepsapp/eighth_step/pages/eighth_step_home.dart';

import 'support/hive_test_harness.dart';
import 'support/tool_page.dart';

/// The 8th Step board and its dialog, on the real page and box.
void main() {
  setUp(openAllBoxes);
  tearDown(closeAllBoxes);

  Box<Person> people() => Hive.box<Person>('people_box');

  List<String> column(ColumnType column) =>
      (people().values.where((p) => p.column == column).toList()
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)))
          .map((p) => p.name)
          .toList();

  /// The box sorts its records by id. [ids] are chosen against the order on the
  /// board, so that nothing is right by accident.
  Future<void> seed(
    WidgetTester tester,
    List<(String id, String name, int order)> ids, [
    ColumnType column = ColumnType.yes,
  ]) => tester.runAsync(() async {
    for (final (id, name, order) in ids) {
      await people().put(
        id,
        Person(internalId: id, name: name, column: column, sortOrder: order),
      );
    }
  });

  /// Drags the card of [name] to just above, or below, the card of [target].
  Future<void> drag(
    WidgetTester tester,
    String name,
    String target, {
    bool below = false,
  }) async {
    Finder card(String name) =>
        find.ancestor(of: find.text(name), matching: find.byType(PersonCard));
    // The board measures from the top left corner of the dragged card.
    final from = tester.getTopLeft(card(name)) + const Offset(20, 10);
    final to =
        tester.getTopLeft(card(target)) +
        Offset(20, below ? tester.getSize(card(target)).height * 0.9 : 5) +
        const Offset(0, 5);
    await act(tester, () async {
      final gesture = await tester.startGesture(from);
      for (var step = 1; step <= 10; step++) {
        await gesture.moveTo(Offset.lerp(from, to, step / 10)!);
        await tester.pump();
      }
      await gesture.up();
    });
  }

  testWidgets('a card dropped between two others lands there, also when their '
      'numbers leave no room', (tester) async {
    await seed(tester, [('c', 'One', 1), ('b', 'Two', 2), ('d', 'Three', 3)]);
    await seed(tester, [('a', 'Moved', 1)], ColumnType.no);
    await showPage(tester, const EighthStepHome());

    await drag(tester, 'Moved', 'Two');

    expect(column(ColumnType.yes), ['One', 'Moved', 'Two', 'Three']);
    expect(column(ColumnType.no), isEmpty);
    final numbers = people().values.map((p) => p.sortOrder).toSet();
    expect(numbers, {1000, 2000, 3000, 4000}, reason: 'room for the next');
  });

  testWidgets('a card moved down its own column lands where it was dropped', (
    tester,
  ) async {
    await seed(tester, [('a', 'One', 1), ('b', 'Two', 2), ('c', 'Three', 3)]);
    await showPage(tester, const EighthStepHome());

    await drag(tester, 'One', 'Two', below: true);

    expect(column(ColumnType.yes), ['Two', 'One', 'Three']);
  });

  testWidgets('a name of only spaces is not a name', (tester) async {
    await showPage(tester, const EighthStepHome());
    await press(tester, find.byIcon(Icons.add));
    await tester.enterText(find.byType(TextFormField).first, '   ');
    await press(tester, find.text('Save'));
    expect(people().values, isEmpty);
    expect(find.text('Name is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, ' Jens ');
    await press(tester, find.text('Save'));
    expect(people().values.single.name, 'Jens');
  });

  testWidgets('a new person keeps the answer to "amends done"', (tester) async {
    await showPage(tester, const EighthStepHome());
    await press(tester, find.byIcon(Icons.add));
    await tester.enterText(find.byType(TextFormField).first, 'Jens');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Yes'));
    await press(tester, find.text('Save'));

    expect(people().values.single.amendsDone, isTrue);
  });

  testWidgets('a tap beside the dialog does not throw its text away', (
    tester,
  ) async {
    await showPage(tester, const EighthStepHome());
    await press(tester, find.byIcon(Icons.add));
    await tester.enterText(find.byType(TextFormField).first, 'Jens');
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.text('Jens'), findsOneWidget);
  });

  testWidgets('a person is edited and deleted', (tester) async {
    await seed(tester, [('a', 'One', 1), ('b', 'Two', 2)]);
    await showPage(tester, const EighthStepHome());
    await press(tester, find.byIcon(Icons.visibility).first);
    await tester.enterText(find.byType(TextFormField).first, 'First');
    await press(tester, find.text('Save'));
    expect(column(ColumnType.yes), ['First', 'Two']);

    await press(tester, find.byIcon(Icons.visibility).first);
    await press(tester, find.text('Delete'));
    await press(tester, find.text('Delete'));
    expect(column(ColumnType.yes), ['Two']);
  });
}
