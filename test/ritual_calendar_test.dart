import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:twelvestepsapp/evening_ritual/models/reflection_entry.dart';
import 'package:twelvestepsapp/evening_ritual/pages/evening_ritual_home.dart';
import 'package:twelvestepsapp/evening_ritual/pages/evening_ritual_list_tab.dart';
import 'package:twelvestepsapp/morning_ritual/models/morning_ritual_entry.dart';
import 'package:twelvestepsapp/morning_ritual/pages/morning_ritual_home.dart';

import 'support/hive_test_harness.dart';

/// The calendar on top of both rituals, on the real pages.
///
/// `table_calendar` draws its own header buttons with the Material library
/// that ships inside Flutter, and on Android those need an ancestor of that
/// same library. The app's own widgets come from `material_ui`, so the header
/// has to be the app's own; this fails when it is not.
void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    // Morning Ritual stops its alarm and lets the screen sleep when it closes.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        const MethodChannel('flutter_ringtone_player'),
        (_) async => null,
      )
      ..setMockMessageHandler(
        'dev.flutter.pigeon.wakelock_plus_platform_interface.'
        'WakelockPlusApi.toggle',
        (_) async =>
            const StandardMessageCodec().encodeMessage(<Object?>[null]),
      );
    await openAllBoxes();
  });
  tearDownAll(closeAllBoxes);

  /// The pages read and write boxes while they build and when a day is picked,
  /// so every step runs outside the fake clock.
  Future<void> act(WidgetTester tester, Future<void> Function() body) async {
    await tester.runAsync(() async {
      await body();
      // A page writes while it is drawn, so it is drawn on the real clock too.
      for (var round = 0; round < 3; round++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pumpAndSettle();
      }
      await writesDone([
        Hive.box<ReflectionEntry>('reflections_box'),
        Hive.box<MorningRitualEntry>('morning_ritual_entries'),
      ]);
    });
    await tester.pumpAndSettle();
    // A page animation started above also ends on the real clock; until it
    // does, the calendar ignores taps.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  final phones = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  final pages = <String, Widget Function()>{
    'Morning Ritual': () => const MorningRitualHome(),
    'Evening Ritual': () => const EveningRitualHome(),
  };

  TableCalendar<dynamic> calendar(WidgetTester tester) =>
      tester.widget<TableCalendar<dynamic>>(
        find.byWidgetPredicate((w) => w is TableCalendar),
      );

  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets('$name: a month open when the phone is turned on its side', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(375, 667)
        ..devicePixelRatio = 1
        ..padding = const FakeViewPadding(top: 24)
        ..viewPadding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.reset);
      await act(tester, () => tester.pumpWidget(MaterialApp(home: page())));
      await act(tester, () => tester.tap(find.text('Month')));
      expect(calendar(tester).calendarFormat, CalendarFormat.month);

      tester.view.physicalSize = const Size(667, 375);
      await act(tester, () async {});
      expect(tester.takeException(), isNull);
      expect(calendar(tester).calendarFormat, CalendarFormat.week);
      expect(find.text('Month'), findsNothing);
      expect(find.text('Week'), findsNothing);
    });

    for (final (language, month, week) in const [
      ('en', 'Month', 'Week'),
      ('da', 'Måned', 'Uge'),
    ]) {
      testWidgets('$name, $language: a month fits a small phone', (
        tester,
      ) async {
        // The smallest phone the stores still serve, with its status bar.
        tester.view
          ..physicalSize = const Size(320, 568)
          ..devicePixelRatio = 1
          ..padding = const FakeViewPadding(top: 20)
          ..viewPadding = const FakeViewPadding(top: 20);
        addTearDown(tester.view.reset);
        await act(
          tester,
          () => tester.pumpWidget(
            MaterialApp(
              locale: Locale(language),
              supportedLocales: const [Locale('en'), Locale('da')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: page(),
            ),
          ),
        );
        expect(calendar(tester).calendarFormat, CalendarFormat.week);

        await act(tester, () => tester.tap(find.text(month)));
        expect(calendar(tester).calendarFormat, CalendarFormat.month);
        expect(tester.takeException(), isNull);
        expect(find.text('15').hitTestable(), findsOneWidget);

        // August 2026 needs six rows, and a past day has its own page below.
        for (var i = 0; i < 40; i++) {
          final shown = calendar(tester).focusedDay;
          if (shown.year == 2026 && shown.month == 8) break;
          final forward = shown.isBefore(DateTime(2026, 8));
          await act(
            tester,
            () => tester.tap(
              find.byIcon(forward ? Icons.chevron_right : Icons.chevron_left),
            ),
          );
        }
        expect(calendar(tester).focusedDay.month, 8);
        await act(tester, () => tester.tap(find.text('15').hitTestable()));
        expect(
          calendar(tester).selectedDayPredicate!(DateTime(2026, 8, 15)),
          isTrue,
        );
        expect(tester.takeException(), isNull);

        // The month closed; open it over the past day's page too.
        expect(calendar(tester).calendarFormat, CalendarFormat.week);
        await act(tester, () => tester.tap(find.text(month)));
        expect(calendar(tester).calendarFormat, CalendarFormat.month);
        expect(tester.takeException(), isNull);

        await act(tester, () => tester.tap(find.text(week)));
        expect(calendar(tester).calendarFormat, CalendarFormat.week);
        expect(find.text('15').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, variant: phones);
    }

    testWidgets('$name: the arrows move a week, and a day can be picked', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(900, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await act(tester, () => tester.pumpWidget(MaterialApp(home: page())));
      expect(tester.takeException(), isNull);

      DateTime focused() => tester
          .widget<TableCalendar<dynamic>>(
            find.byWidgetPredicate((w) => w is TableCalendar),
          )
          .focusedDay;
      final start = focused();

      await act(tester, () => tester.tap(find.byIcon(Icons.chevron_right)));
      expect(focused().isAfter(start), isTrue);

      await act(tester, () => tester.tap(find.byIcon(Icons.chevron_left)));
      await act(tester, () => tester.tap(find.byIcon(Icons.chevron_left)));
      final earlier = focused();
      expect(earlier.isBefore(start), isTrue);

      await act(
        tester,
        () => tester.tap(find.text('${earlier.day}').hitTestable().first),
      );
      final calendar = tester.widget<TableCalendar<dynamic>>(
        find.byWidgetPredicate((w) => w is TableCalendar),
      );
      expect(calendar.selectedDayPredicate!(earlier), isTrue);
      expect(tester.takeException(), isNull);
    }, variant: phones);
  }

  testWidgets('Evening Ritual: the calendar shows a day picked in History', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(900, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await act(
      tester,
      () => tester.pumpWidget(const MaterialApp(home: EveningRitualHome())),
    );
    final tabs = tester.widget<TabBar>(find.byType(TabBar)).controller!;
    await act(tester, () async => tabs.animateTo(1, duration: Duration.zero));
    final history = tester.widget<EveningRitualListTab>(
      find.byType(EveningRitualListTab),
    );
    await act(
      tester,
      () async => history.onDateSelected(DateTime(2026, 8, 15)),
    );

    expect(isSameDay(calendar(tester).focusedDay, DateTime(2026, 8, 15)), true);
  });

  group('Evening Ritual left open overnight', () {
    final yesterday = DateTime(2026, 12, 22, 22, 15);
    final today = DateTime(2026, 12, 23, 21, 30);

    /// Opens the page yesterday, lets [before] happen, and returns to the app
    /// today.
    Future<TableCalendar<dynamic>> comeBack(
      WidgetTester tester, {
      Future<void> Function()? before,
    }) async {
      tester.view
        ..physicalSize = const Size(900, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var now = yesterday;
      await act(
        tester,
        () => tester.pumpWidget(
          MaterialApp(home: EveningRitualHome(now: () => now)),
        ),
      );
      if (before != null) await act(tester, before);
      now = today;
      await act(tester, () async {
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
      return calendar(tester);
    }

    testWidgets('moves on to today', (tester) async {
      final shown = await comeBack(tester);
      expect(shown.selectedDayPredicate!(today), isTrue);
      expect(isSameDay(shown.focusedDay, today), isTrue);
    });

    testWidgets('keeps a day the person picked', (tester) async {
      final shown = await comeBack(
        tester,
        before: () => tester.tap(find.text('21').hitTestable().first),
      );
      expect(shown.selectedDayPredicate!(DateTime(2026, 12, 21)), isTrue);
    });
  });
}
