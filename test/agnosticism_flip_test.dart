import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/agnosticism/models/barrier_power_pair.dart';
import 'package:twelvestepsapp/agnosticism/pages/agnosticism_home.dart';
import 'package:twelvestepsapp/shared/utils/date_formats.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'support/hive_test_harness.dart';
import 'support/tool_page.dart';

/// Turning the paper and going to and from the archive, on the real page.
void main() {
  setUpAll(initializeDateFormatting);
  setUp(openAllBoxes);
  tearDown(closeAllBoxes);

  Future<void> seed(WidgetTester tester, {DateTime? archivedAt}) =>
      tester.runAsync(() async {
        final box = Hive.box<BarrierPowerPair>('agnosticism_pairs');
        await box.put(
          'active',
          BarrierPowerPair(
            id: 'active',
            barrier: 'The barrier',
            power: 'The power',
            createdAt: DateTime(2026, 3, 1),
          ),
        );
        await box.put(
          'archived',
          BarrierPowerPair(
            id: 'archived',
            barrier: 'Old barrier',
            power: 'Old power',
            isArchived: true,
            createdAt: DateTime(2026, 3, 1),
            archivedAt: archivedAt ?? DateTime(2026, 3, 9),
          ),
        );
      });

  Future<void> swipe(WidgetTester tester, double dx) async {
    await tester.dragFrom(const Offset(400, 700), Offset(dx, 0));
    await tester.pumpAndSettle();
  }

  void expectFront() {
    expect(find.text('The barrier'), findsOneWidget);
    expect(find.text('The power'), findsNothing);
  }

  void expectBack() {
    expect(find.text('The power'), findsOneWidget);
    expect(find.text('The barrier'), findsNothing);
  }

  testWidgets('swipes go from the front to the back to the archive, and back '
      'the same way', (tester) async {
    await seed(tester);
    await showPage(tester, const AgnosticismHome());
    expectFront();
    await swipe(tester, -200);
    expectBack();
    await swipe(tester, -200);
    expect(find.text('Old barrier'), findsOneWidget);
    await swipe(tester, 200);
    expectBack();
    await swipe(tester, 200);
    expectFront();
  });

  testWidgets('a swipe from an archive opened by its tab leads to the back, '
      'and the next visit starts on the front', (tester) async {
    await seed(tester);
    await showPage(tester, const AgnosticismHome());
    await tester.tap(find.widgetWithText(Tab, 'Archive'));
    await tester.pumpAndSettle();
    await swipe(tester, 200);
    expectBack();

    await tester.tap(find.widgetWithText(Tab, 'Archive'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Tab).first);
    await tester.pumpAndSettle();
    expectFront();
  });

  testWidgets('the button turns the paper both ways', (tester) async {
    await seed(tester);
    await showPage(tester, const AgnosticismHome());
    await press(tester, find.byIcon(Icons.flip_to_back));
    expectBack();
    await press(tester, find.byIcon(Icons.flip_to_front));
    expectFront();
  });

  for (final locale in ['en', 'da']) {
    testWidgets(
      'the archive writes its date as the rest of the app ($locale)',
      (tester) async {
        final day = DateTime(2026, 3, 9, 12);
        await seed(tester, archivedAt: day);
        await showPage(tester, const AgnosticismHome(), locale: locale);
        await tester.tap(find.byType(Tab).last);
        await tester.pumpAndSettle();

        final context = tester.element(find.text('Old barrier'));
        expect(
          find.textContaining(formatLongDate(context, day)),
          findsOneWidget,
        );
      },
    );
  }
}
