import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/gratitude/models/gratitude_entry.dart';
import 'package:twelvestepsapp/gratitude/pages/gratitude_home.dart';
import 'package:twelvestepsapp/shared/models/app_entry.dart';
import 'package:twelvestepsapp/shared/utils/unsaved_drafts.dart';

import 'support/hive_test_harness.dart';
import 'support/tool_page.dart';

/// Writes a record as the first version of the tool did, before the second
/// text existed.
class _FirstVersionAdapter extends TypeAdapter<GratitudeEntry> {
  @override
  int get typeId => 7;

  @override
  GratitudeEntry read(BinaryReader reader) => throw UnimplementedError();

  @override
  void write(BinaryWriter writer, GratitudeEntry obj) => writer
    ..writeByte(3)
    ..writeByte(0)
    ..write(obj.date)
    ..writeByte(1)
    ..write(obj.gratitudeTowards)
    ..writeByte(2)
    ..write(obj.createdAt);
}

/// The Gratitude form keeps what the person wrote, on the real page and box.
void main() {
  setUp(() async {
    UnsavedDrafts.clear();
    await openAllBoxes();
  });
  tearDown(closeAllBoxes);

  Box<GratitudeEntry> box() => Hive.box<GratitudeEntry>('gratitude_box');
  List<(String, String)> stored() =>
      box().values.map((e) => (e.gratitudeTowards, e.gratefulFor)).toList();

  final createdAt = DateTime.now();
  GratitudeEntry entry(String towards, String gratefulFor, {int minute = 0}) =>
      GratitudeEntry(
        date: createdAt,
        gratitudeTowards: towards,
        createdAt: createdAt.add(Duration(minutes: minute)),
        gratefulFor: gratefulFor,
      );

  final towards = find.byType(TextField).first;
  final gratefulFor = find.byType(TextField).last;
  String text(WidgetTester tester, Finder field) =>
      tester.widget<TextField>(field).controller!.text;

  Future<void> openEntry(WidgetTester tester, String name) =>
      press(tester, find.text(name));

  Future<void> startWriting(WidgetTester tester) async {
    await tester.tap(towards, warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  testWidgets('an edit is still open after a look at the history', (
    tester,
  ) async {
    await tester.runAsync(() => box().add(entry('Mother', 'the call')));
    await showPage(tester, const GratitudeHome());
    await openEntry(tester, 'Mother');
    await tester.enterText(gratefulFor, 'the long call');
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Today'));
    await tester.pumpAndSettle();

    expect(text(tester, gratefulFor), 'the long call');
    await press(tester, find.text('Update'));
    expect(stored(), [('Mother', 'the long call')]);
  });

  testWidgets('text that is not saved is there again after the page was '
      'closed', (tester) async {
    await showPage(tester, const GratitudeHome(key: ValueKey(1)));
    await startWriting(tester);
    await tester.enterText(towards, 'Mother');
    await showPage(tester, const GratitudeHome(key: ValueKey(2)));

    expect(text(tester, towards), 'Mother');
    await tester.enterText(gratefulFor, 'the call');
    await press(tester, find.text('Add'));
    expect(stored(), [('Mother', 'the call')]);

    await showPage(tester, const GratitudeHome(key: ValueKey(3)));
    expect(text(tester, towards), isEmpty, reason: 'it was saved');
  });

  testWidgets('an unsaved edit goes on in the same entry after a restore', (
    tester,
  ) async {
    await tester.runAsync(() => box().add(entry('Mother', 'the call')));
    await showPage(tester, const GratitudeHome(key: ValueKey(1)));
    await openEntry(tester, 'Mother');
    await tester.enterText(gratefulFor, 'the long call');
    await tester.runAsync(() async {
      await box().clear();
      await box().add(entry('Father', 'the car', minute: 1));
      await box().add(entry('Mother', 'the call'));
    });
    await showPage(tester, const GratitudeHome(key: ValueKey(2)));

    await press(tester, find.text('Update'));
    expect(stored(), [('Father', 'the car'), ('Mother', 'the long call')]);
  });

  testWidgets('an edit of an entry that is gone is saved as a new one', (
    tester,
  ) async {
    await tester.runAsync(() => box().add(entry('Mother', 'the call')));
    await showPage(tester, const GratitudeHome(key: ValueKey(1)));
    await openEntry(tester, 'Mother');
    await tester.enterText(gratefulFor, 'the long call');
    await tester.runAsync(box().clear);

    await press(tester, find.text('Update'));
    expect(stored(), [('Mother', 'the long call')]);
  });

  testWidgets('today is a new day when the app comes back after midnight', (
    tester,
  ) async {
    await tester.runAsync(() => box().add(entry('Mother', 'the call')));
    var now = DateTime.now();
    await showPage(tester, GratitudeHome(now: () => now));
    expect(find.text('Mother'), findsOneWidget);

    now = now.add(const Duration(days: 1));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Mother'), findsNothing);
    expect(find.text('No gratitude entries for today'), findsOneWidget);
  });

  /// Scrolls the page until [target] can be tapped.
  Future<void> drag(WidgetTester tester, Finder target) =>
      tester.scrollUntilVisible(
        target,
        40,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );

  for (final keyboard in [0.0, 200.0]) {
    testWidgets('the form can be used on a phone on its side '
        '(keyboard: $keyboard)', (tester) async {
      await tester.runAsync(() => box().add(entry('Mother', 'the call')));
      await showPage(tester, const GratitudeHome(), size: const Size(800, 360));
      if (keyboard > 0) {
        await startWriting(tester);
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();
        await tester.enterText(towards, 'Father');
        await tester.enterText(gratefulFor, 'the car');
        // The page first scrolls to the text being written.
        await tester.pumpAndSettle();
        await press(tester, find.text('Add'));
        expect(stored(), hasLength(2));
      }
      // An overflow is reported as an exception.
      expect(tester.takeException(), isNull);
      await drag(tester, find.text('Mother'));
    });
  }

  testWidgets('an edit from an earlier day is saved as a new entry', (
    tester,
  ) async {
    final before = DateTime.now().subtract(const Duration(days: 1));
    await tester.runAsync(
      () => box().add(
        GratitudeEntry(
          date: before,
          gratitudeTowards: 'Mother',
          createdAt: before,
          gratefulFor: 'the call',
        ),
      ),
    );
    UnsavedDrafts.keep(AvailableApps.gratitude, (
      createdAt: before,
      towards: 'Mother',
      gratefulFor: 'the long call',
    ), generation: UnsavedDrafts.generation);
    await showPage(tester, const GratitudeHome());
    await press(tester, find.byType(ElevatedButton));
    expect(stored(), [('Mother', 'the call'), ('Mother', 'the long call')]);
  });

  for (final changed in [false, true]) {
    testWidgets('deleting the entry that is open closes the form, '
        '${changed ? 'and keeps what was changed' : 'unchanged'}', (
      tester,
    ) async {
      await tester.runAsync(() => box().add(entry('Mother', 'the call')));
      await showPage(tester, const GratitudeHome());
      await openEntry(tester, 'Mother');
      if (changed) await tester.enterText(gratefulFor, 'the long call');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      await press(tester, find.byIcon(Icons.delete_outline));
      await press(tester, find.text('Delete'));
      await tester.tap(find.widgetWithText(Tab, 'Today'));
      await tester.pumpAndSettle();

      expect(stored(), isEmpty);
      expect(find.text('Edit Gratitude'), findsNothing);
      expect(text(tester, gratefulFor), changed ? 'the long call' : '');
    });
  }

  testWidgets('an entry is deleted from today and from the history', (
    tester,
  ) async {
    await tester.runAsync(
      () => box().addAll([
        entry('Mother', 'the call'),
        entry('Father', 'the car', minute: 1),
      ]),
    );
    await showPage(tester, const GratitudeHome());
    await press(tester, find.byIcon(Icons.delete_outline).first);
    await press(tester, find.text('Delete'));
    expect(stored(), [('Mother', 'the call')]);

    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    await press(tester, find.byIcon(Icons.delete_outline));
    await press(tester, find.text('Delete'));
    expect(stored(), isEmpty);
  });

  test('a record from before the second text can still be read', () async {
    await box().close();
    Hive.registerAdapter(_FirstVersionAdapter(), override: true);
    final old = await Hive.openBox<GratitudeEntry>('gratitude_box');
    await old.add(entry('Mother', ''));
    await old.close();
    Hive.registerAdapter(GratitudeEntryAdapter(), override: true);

    // As main.dart opens it, less the wiping of a box that throws.
    final opened = await Hive.openBox<GratitudeEntry>('gratitude_box');
    expect(opened.values.single.gratitudeTowards, 'Mother');
    expect(opened.values.single.gratefulFor, isEmpty);
  });

  testWidgets('Add waits for both texts', (tester) async {
    await showPage(tester, const GratitudeHome());
    await startWriting(tester);
    await tester.enterText(towards, 'Mother');
    await tester.pump();
    expect(actionOf(find.text('Add')), isNull);

    await tester.enterText(gratefulFor, 'the call');
    await tester.pump();
    expect(actionOf(find.text('Add')), isNotNull);
  });
}
