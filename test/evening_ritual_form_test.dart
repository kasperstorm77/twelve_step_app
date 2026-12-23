import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/evening_ritual/models/reflection_entry.dart';
import 'package:twelvestepsapp/evening_ritual/pages/evening_ritual_form_tab.dart';
import 'package:twelvestepsapp/evening_ritual/pages/evening_ritual_home.dart';
import 'package:twelvestepsapp/evening_ritual/pages/evening_ritual_list_tab.dart';
import 'package:twelvestepsapp/evening_ritual/services/reflection_service.dart';
import 'package:twelvestepsapp/shared/utils/unsaved_drafts.dart';
import 'package:twelvestepsapp/shared/widgets/day_calendar.dart';

import 'support/hive_test_harness.dart';

/// The Evening Ritual page around a form that is open: midnight, the List tab,
/// another day, and another tool. What was typed is only lost when the person
/// saves or cancels it.
void main() {
  late DateTime now;

  Box<ReflectionEntry> box() => Hive.box<ReflectionEntry>('reflections_box');

  setUpAll(() async {
    await initializeDateFormatting();
    await openAllBoxes();
  });
  tearDownAll(closeAllBoxes);
  setUp(() async {
    now = DateTime(2026, 12, 22, 23, 55);
    UnsavedDrafts.clear();
    await box().clear();
  });

  /// See `morning_ritual_runner_test.dart` for why this is not a plain tap.
  Future<void> act(WidgetTester tester, Future<void> Function() body) async {
    await tester.runAsync(() async {
      await body();
      // The page writes the slider's first value while it is drawn.
      for (var round = 0; round < 3; round++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pumpAndSettle();
      }
      await writesDone([box()]);
    });
    await tester.pumpAndSettle();
    // On a slow machine a message ends during the step. What it leaves for the
    // real clock must run while the page is still there.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }

  Future<void> open(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(900, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await act(
      tester,
      () => tester.pumpWidget(
        MaterialApp(
          home: EveningRitualHome(key: UniqueKey(), now: () => now),
        ),
      ),
    );
  }

  /// Another tool, or the end of a test.
  Future<void> close(WidgetTester tester) =>
      act(tester, () => tester.pumpWidget(const MaterialApp()));

  Future<void> comeBack(WidgetTester tester) => act(tester, () async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  });

  Future<void> press(WidgetTester tester, IconData icon) => act(
    tester,
    () async {
      final button = find.widgetWithIcon(IconButton, icon).hitTestable().first;
      tester.widget<IconButton>(button).onPressed!();
    },
  );

  Future<void> choose(WidgetTester tester, ReflectionType type) => act(
    tester,
    () async {
      tester
          .widget<DropdownButton<ReflectionType>>(
            find.byWidgetPredicate((w) => w is DropdownButton<ReflectionType>),
          )
          .onChanged!(type);
    },
  );

  Future<void> type(WidgetTester tester, String text) =>
      act(tester, () => tester.enterText(find.byType(TextField), text));

  Future<void> goToTab(WidgetTester tester, int index) => act(
    tester,
    () async => tester
        .widget<TabBar>(find.byType(TabBar))
        .controller!
        .animateTo(index, duration: Duration.zero),
  );

  Future<void> pickInList(WidgetTester tester, DateTime day) async {
    await goToTab(tester, 1);
    await act(
      tester,
      () async => tester
          .widget<EveningRitualListTab>(find.byType(EveningRitualListTab))
          .onDateSelected(day),
    );
  }

  Future<void> seed(
    WidgetTester tester,
    String detail, {
    DateTime? day,
    int? focus,
  }) => act(
    tester,
    () => ReflectionService.addReflection(
      ReflectionEntry(
        date: day ?? now,
        type: focus == null
            ? ReflectionType.resentful
            : ReflectionType.godsForgiveness,
        detail: focus == null ? detail : null,
        thinkingFocus: focus,
      ),
    ),
  );

  final calendar = find.byType(DayCalendar);
  final typed = find.byType(TextField);
  int shownDay(WidgetTester tester) => tester
      .widget<EveningRitualFormTab>(find.byType(EveningRitualFormTab))
      .selectedDate
      .day;
  List<(int, String?)> reflections() => [
    for (final entry in box().values)
      if (entry.thinkingFocus == null) (entry.date.day, entry.detail),
  ];

  group('over midnight', () {
    testWidgets('a new entry stays open and is saved on its own day', (
      tester,
    ) async {
      await seed(tester, 'Earlier');
      await open(tester);
      await choose(tester, ReflectionType.afraid);
      await type(tester, 'Half a thought');
      now = DateTime(2026, 12, 23, 7);
      await comeBack(tester);

      expect(shownDay(tester), 22);
      expect(find.text('Half a thought'), findsOneWidget);
      expect(
        find.byIcon(Icons.edit),
        findsNothing,
        reason: 'what was saved that day cannot be changed any more',
      );
      expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
      expect(find.byIcon(Icons.lock), findsNothing);

      await type(tester, 'A whole thought');
      await press(tester, Icons.add);
      expect(
        reflections(),
        unorderedEquals([(22, 'Earlier'), (22, 'A whole thought')]),
      );
      expect(shownDay(tester), 23, reason: 'then the page moves to today');
      expect(calendar, findsOneWidget);
    });

    testWidgets('a changed entry too', (tester) async {
      await seed(tester, 'Before');
      await open(tester);
      await press(tester, Icons.edit);
      await type(tester, 'After');
      now = DateTime(2026, 12, 23, 7);
      await comeBack(tester);
      expect(find.text('After'), findsOneWidget);
      await press(tester, Icons.check);
      expect(reflections(), [(22, 'After')]);
      expect(shownDay(tester), 23);
    });

    testWidgets('cancel moves on to today as well', (tester) async {
      await open(tester);
      await choose(tester, ReflectionType.afraid);
      now = DateTime(2026, 12, 23, 7);
      await comeBack(tester);
      await press(tester, Icons.close);
      expect(reflections(), isEmpty);
      expect(shownDay(tester), 23);
      expect(calendar, findsOneWidget);
    });

    testWidgets('an entry begun after it belongs to the new day', (
      tester,
    ) async {
      await open(tester);
      now = DateTime(2026, 12, 23, 0, 5);
      await choose(tester, ReflectionType.afraid);
      expect(shownDay(tester), 23);
      expect(calendar, findsNothing);
      await type(tester, 'After midnight');
      await press(tester, Icons.add);
      expect(reflections(), [(23, 'After midnight')]);
    });

    testWidgets('the slider and the edit button leave the old day alone', (
      tester,
    ) async {
      await seed(tester, 'Earlier');
      await open(tester);
      final edit = tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.edit))
          .onPressed!;
      final slider = tester.widget<Slider>(find.byType(Slider));
      now = DateTime(2026, 12, 23, 0, 5);
      await act(tester, () async => slider.onChangeEnd!(10));
      expect(
        box().values
            .where((e) => e.thinkingFocus != null)
            .map((e) => (e.date.day, e.thinkingFocus)),
        unorderedEquals([(22, 5), (23, 5)]),
      );
      expect(shownDay(tester), 23);
      await act(tester, () async => edit());
      expect(typed, findsNothing);
    });
  });

  group('an open form', () {
    testWidgets('waits while another day is looked at', (tester) async {
      await seed(tester, 'Old', day: DateTime(2026, 12, 10));
      await open(tester);
      await choose(tester, ReflectionType.afraid);
      await type(tester, 'Half a thought');
      await pickInList(tester, DateTime(2026, 12, 10));
      expect(shownDay(tester), 10);
      expect(calendar, findsOneWidget);
      expect(typed, findsNothing);
      expect(find.byIcon(Icons.lock), findsOneWidget);

      await pickInList(tester, DateTime(2026, 12, 22));
      expect(find.text('Half a thought'), findsOneWidget);
      expect(calendar, findsNothing);
    });

    testWidgets('survives the List tab without the keyboard', (tester) async {
      await open(tester);
      await choose(tester, ReflectionType.afraid);
      await type(tester, 'Half a thought');
      FocusManager.instance.primaryFocus?.unfocus();
      await goToTab(tester, 1);
      await goToTab(tester, 0);
      expect(find.text('Half a thought'), findsOneWidget);
    });

    testWidgets('closes when its entry is deleted in the List', (tester) async {
      await seed(tester, 'Gone soon');
      await open(tester);
      await press(tester, Icons.edit);
      await goToTab(tester, 1);
      await act(tester, () async {
        for (final entry in box().values.toList()) {
          await ReflectionService.deleteReflection(entry.internalId);
        }
      });
      await goToTab(tester, 0);
      expect(calendar, findsOneWidget);
      expect(find.text('Select reflection type'), findsOneWidget);
    });

    testWidgets('comes back after another tool, on the same day', (
      tester,
    ) async {
      await open(tester);
      await choose(tester, ReflectionType.afraid);
      await type(tester, 'Half a thought');
      await close(tester);
      await open(tester);
      expect(find.text('Half a thought'), findsOneWidget);
      expect(calendar, findsNothing);

      // After a restore the page is replaced by a new one in one step.
      await open(tester);
      expect(find.text('Half a thought'), findsOneWidget);

      // Also the next morning, on the day it was begun.
      await close(tester);
      now = DateTime(2026, 12, 23, 7);
      await open(tester);
      expect(shownDay(tester), 22);
      expect(find.text('Half a thought'), findsOneWidget);
      await press(tester, Icons.add);
      expect(reflections(), [(22, 'Half a thought')]);
      expect(shownDay(tester), 23);
    });

    testWidgets('is not replaced by the pencil of another entry', (
      tester,
    ) async {
      await seed(tester, 'Saved');
      await open(tester);
      await choose(tester, ReflectionType.afraid);
      await type(tester, 'Half a thought');
      final pencil = find.widgetWithIcon(IconButton, Icons.edit);
      expect(tester.widget<IconButton>(pencil).onPressed, isNull);
      await press(tester, Icons.close);
      expect(tester.widget<IconButton>(pencil).onPressed, isNotNull);
    });

    testWidgets('without a change does not undo a restore', (tester) async {
      await seed(tester, 'Old');
      final saved = box().values.singleWhere((e) => e.thinkingFocus == null);
      await open(tester);
      await press(tester, Icons.edit);
      await act(
        tester,
        () => box().put(
          saved.internalId,
          ReflectionEntry(
            internalId: saved.internalId,
            date: saved.date,
            type: saved.type,
            detail: 'Newer',
          ),
        ),
      );
      await open(tester);
      expect(typed, findsNothing);
      expect(find.text('Newer'), findsOneWidget);
    });

    testWidgets('survives a restore that replaces its entry', (tester) async {
      await seed(tester, 'Before');
      final saved = box().values.first;
      await open(tester);
      await press(tester, Icons.edit);
      await type(tester, 'After');
      // A restore writes to the box itself, then the page is replaced.
      await act(tester, () async {
        await box().clear();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await box().put(
          saved.internalId,
          ReflectionEntry(
            internalId: saved.internalId,
            date: saved.date,
            type: saved.type,
            detail: 'Before',
          ),
        );
      });
      await open(tester);
      expect(find.text('After'), findsOneWidget);
      await press(tester, Icons.check);
      expect(reflections(), [(22, 'After')]);

      // The backup may not hold the entry at all.
      await press(tester, Icons.edit);
      await type(tester, 'Only here');
      await act(tester, () => box().clear());
      await open(tester);
      expect(find.text('Only here'), findsOneWidget);
      await press(tester, Icons.add);
      expect(reflections(), [(22, 'Only here')]);
    });

    testWidgets('the question before a delete outlives the page', (
      tester,
    ) async {
      await seed(tester, 'Kept');
      await open(tester);
      await press(tester, Icons.delete);
      now = DateTime(2026, 12, 23, 7);
      await act(
        tester,
        () => tester.pumpWidget(const MaterialApp(home: SizedBox())),
      );
      await act(tester, () async {
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Delete'))
            .onPressed!();
      });
      expect(tester.takeException(), isNull);
    });

    testWidgets('is not kept once it was saved or cleared', (tester) async {
      await open(tester);
      await choose(tester, ReflectionType.afraid);
      await type(tester, 'Saved');
      await act(tester, () async {
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.add))
            .onPressed!();
        // The entry is still being written when the page closes.
        await tester.pumpWidget(const MaterialApp());
      });
      expect(tester.takeException(), isNull);
      expect(reflections(), [(22, 'Saved')]);
      await open(tester);
      expect(typed, findsNothing);

      await choose(tester, ReflectionType.afraid);
      await type(tester, 'Cleared');
      UnsavedDrafts.clear();
      await close(tester);
      await open(tester);
      expect(typed, findsNothing);
    });
  });

  for (final (language, some, only) in const [
    (
      'en',
      'Reflections: 2.',
      'There is only the answer to where your attention was.',
    ),
    (
      'da',
      'Refleksioner: 2.',
      'Der er kun svaret på, hvor din opmærksomhed var.',
    ),
  ]) {
    testWidgets('deleting a day counts its reflections, $language', (
      tester,
    ) async {
      await seed(tester, 'One');
      await seed(tester, 'Two');
      await seed(tester, '', focus: 7);
      await seed(tester, '', day: DateTime(2026, 12, 10), focus: 3);
      await act(
        tester,
        () => tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            supportedLocales: const [Locale('en'), Locale('da')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(body: EveningRitualListTab(onDateSelected: (_) {})),
          ),
        ),
      );
      for (final (index, text) in [(0, some), (1, only)]) {
        await tester.tap(find.byIcon(Icons.delete_outline).at(index));
        await tester.pumpAndSettle();
        expect(find.textContaining(text), findsOneWidget);
        await tester.tapAt(Offset.zero);
        await tester.pumpAndSettle();
      }
    });
  }
}
