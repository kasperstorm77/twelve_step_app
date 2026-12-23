import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:twelvestepsapp/fourth_step/models/inventory_entry.dart';
import 'package:twelvestepsapp/fourth_step/pages/list_tab.dart';
import 'package:twelvestepsapp/fourth_step/services/inventory_service.dart';
import 'package:twelvestepsapp/morning_ritual/models/ritual_item.dart';
import 'package:twelvestepsapp/morning_ritual/pages/morning_ritual_settings_tab.dart';
import 'package:twelvestepsapp/morning_ritual/services/morning_ritual_service.dart';

import 'support/hive_test_harness.dart';

/// A row dragged by its handle is stored where it was dropped.
///
/// The list reports the new index and the service writes the order. If both,
/// or neither, allow for the row that left its old place, a row dragged down
/// lands one place off while a row dragged up is still right, so both
/// directions are tried, on the real pages and real boxes.
void main() {
  setUp(openAllBoxes);
  tearDown(closeAllBoxes);

  /// Taps and drags write to Hive, so they run outside the fake clock.
  Future<void> act(WidgetTester tester, Future<void> Function() body) async {
    await tester.runAsync(() async {
      await body();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await writesDone([
        Hive.box<InventoryEntry>('entries'),
        Hive.box<RitualItem>('morning_ritual_items'),
      ]);
    });
    await tester.pumpAndSettle();
  }

  /// A screen that shows all four rows; a list that scrolls moves the target.
  void useTallScreen(WidgetTester tester) {
    tester.view
      ..physicalSize = const Size(800, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Drags the handle of row [from] onto row [to].
  Future<void> dragRow(WidgetTester tester, int from, int to) async {
    final handles = find.byType(ReorderableDragStartListener);
    final start = tester.getCenter(handles.at(from));
    final rowHeight =
        tester.getCenter(handles.at(1)).dy - tester.getCenter(handles.at(0)).dy;
    // A little past the target row, so the drop is not on the border.
    final distance = (to - from) * rowHeight + (to > from ? 8 : -8);
    await act(tester, () async {
      final gesture = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 50));
      for (var step = 1; step <= 10; step++) {
        await gesture.moveTo(start + Offset(0, distance * step / 10));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();
    });
  }

  const moves = <(int, int, List<String>)>[
    (0, 1, ['b', 'a', 'c', 'd']),
    (0, 3, ['b', 'c', 'd', 'a']),
    (1, 2, ['a', 'c', 'b', 'd']),
    (2, 1, ['a', 'c', 'b', 'd']),
    (3, 0, ['d', 'a', 'b', 'c']),
  ];

  for (final (from, to, expected) in moves) {
    testWidgets('Morning Ritual: row $from dragged to $to', (tester) async {
      useTallScreen(tester);
      await tester.runAsync(() async {
        for (final (i, id) in ['a', 'b', 'c', 'd'].indexed) {
          await MorningRitualService.ritualItemsBox.put(
            id,
            RitualItem(
              id: id,
              name: id,
              type: RitualItemType.prayer,
              prayerText: 'text for $id',
              sortOrder: i,
            ),
          );
        }
      });
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: MorningRitualSettingsTab())),
      );
      await tester.pumpAndSettle();

      await dragRow(tester, from, to);

      expect(
        MorningRitualService.getActiveRitualItems().map((i) => i.id).toList(),
        expected,
      );
    });

    testWidgets('4th Step: row $from dragged to $to', (tester) async {
      useTallScreen(tester);
      final box = Hive.box<InventoryEntry>('entries');
      await tester.runAsync(() async {
        for (final (i, name) in ['a', 'b', 'c', 'd'].indexed) {
          // Higher order is shown first.
          await box.add(
            InventoryEntry(name, 'reason', '', '', '', order: 4 - i),
          );
        }
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListTab(box: box, onEdit: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await dragRow(tester, from, to);

      expect(
        InventoryService().getAllEntries().map((e) => e.resentment).toList(),
        expected,
      );
    });
  }

  // Shown: a, c, e. Hidden between them: b, d.
  const filteredMoves = <(int, int, List<String>)>[
    (0, 1, ['b', 'c', 'a', 'd', 'e']),
    (0, 2, ['b', 'c', 'd', 'e', 'a']),
    (2, 1, ['a', 'b', 'e', 'c', 'd']),
    (2, 0, ['e', 'a', 'b', 'c', 'd']),
  ];

  for (final (from, to, expected) in filteredMoves) {
    testWidgets('4th Step, filtered: row $from dragged to $to', (tester) async {
      useTallScreen(tester);
      final box = Hive.box<InventoryEntry>('entries');
      await tester.runAsync(() async {
        for (final (i, name) in ['a', 'b', 'c', 'd', 'e'].indexed) {
          await box.add(
            InventoryEntry(
              name,
              'reason',
              '',
              '',
              '',
              order: 5 - i,
              category: i.isEven
                  ? InventoryCategory.resentment
                  : InventoryCategory.fear,
            ),
          );
        }
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListTab(box: box, onEdit: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // The chips only draw an icon, and the rows draw the same one.
      await act(
        tester,
        () => tester.tap(find.byIcon(Icons.warning_amber).first),
      );
      expect(find.byType(ReorderableDragStartListener), findsNWidgets(3));

      await dragRow(tester, from, to);

      expect(
        InventoryService().getAllEntries().map((e) => e.resentment).toList(),
        expected,
      );
    });
  }
}
