import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/morning_ritual/models/morning_ritual_entry.dart';
import 'package:twelvestepsapp/morning_ritual/models/ritual_item.dart';
import 'package:twelvestepsapp/morning_ritual/pages/morning_ritual_history_tab.dart';
import 'package:twelvestepsapp/morning_ritual/pages/morning_ritual_home.dart';
import 'package:twelvestepsapp/morning_ritual/pages/morning_ritual_today_tab.dart';
import 'package:twelvestepsapp/morning_ritual/services/morning_ritual_service.dart';
import 'package:twelvestepsapp/shared/widgets/day_calendar.dart';

import 'support/hive_test_harness.dart';

/// The whole Morning Ritual page: midnight, the tabs around a running ritual,
/// the timer against the clock, and what is let go when it stops.
///
/// Presses that write to Hive run inside `runAsync`, see
/// `morning_ritual_runner_test.dart`. The timer's own buttons do not write, so
/// they run on the fake clock, which then drives the ticks.
void main() {
  late DateTime now;
  late bool awake;
  late int alarms;
  late List<String> vibration;

  RitualItem prayer(String id, int order) => RitualItem(
    id: id,
    name: 'Prayer $id',
    type: RitualItemType.prayer,
    prayerText: 'Text $id',
    sortOrder: order,
  );
  RitualItem timer(int order) => RitualItem(
    id: 'timer',
    name: 'Meditation',
    type: RitualItemType.timer,
    durationSeconds: 600,
    sortOrder: order,
  );

  Box<RitualItem> items() => Hive.box<RitualItem>('morning_ritual_items');
  Box<MorningRitualEntry> entries() =>
      Hive.box<MorningRitualEntry>('morning_ritual_entries');

  setUpAll(initializeDateFormatting);
  setUp(() async {
    now = DateTime(2026, 12, 22, 7);
    awake = false;
    alarms = 0;
    vibration = [];
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        const MethodChannel('flutter_ringtone_player'),
        (_) async => null,
      )
      ..setMockMethodCallHandler(const MethodChannel('vibration'), (
        call,
      ) async {
        vibration.add(call.method);
        return call.method == 'hasVibrator' ? true : null;
      })
      // The tests run on a desktop, where the alarm is the system's alert.
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemSound.play' &&
            call.arguments == 'SystemSoundType.alert') {
          alarms++;
        }
        return null;
      })
      ..setMockMessageHandler(
        'dev.flutter.pigeon.wakelock_plus_platform_interface.'
        'WakelockPlusApi.toggle',
        (message) async {
          // The message ends with the one bool it carries: 1 is true.
          awake = message!.getUint8(message.lengthInBytes - 1) == 1;
          return const StandardMessageCodec().encodeMessage(<Object?>[null]);
        },
      );
    await openAllBoxes();
  });
  tearDown(closeAllBoxes);

  Future<void> act(WidgetTester tester, Future<void> Function() body) async {
    await tester.runAsync(() async {
      await body();
      // The page writes while it is drawn too, for instance a draft it drops,
      // so it has to settle in here.
      for (var round = 0; round < 3; round++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pumpAndSettle();
      }
      await writesDone([items(), entries(), Hive.box<dynamic>('settings')]);
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  VoidCallback? actionOf(WidgetTester tester, String label) => tester
      .widget<ButtonStyleButton>(
        find
            .ancestor(
              of: find.text(label),
              matching: find.bySubtype<ButtonStyleButton>(),
            )
            .hitTestable(),
      )
      .onPressed;

  Future<void> press(WidgetTester tester, String label) =>
      act(tester, () async {
        // Not `=> …()`: that would wait for an answer to the question it asks.
        actionOf(tester, label)!();
      });

  /// For the timer's buttons, which must get their ticks from the fake clock.
  Future<void> pressTimer(WidgetTester tester, String label) async {
    actionOf(tester, label)!();
    await tester.pump();
  }

  /// Lets [time] pass while the app was suspended: one tick, not many.
  Future<void> pass(WidgetTester tester, Duration time) async {
    now = now.add(time);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
  }

  Future<void> open(WidgetTester tester, List<RitualItem> ritual) async {
    tester.view
      ..physicalSize = const Size(900, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      for (final item in ritual) {
        await items().put(item.id, item);
      }
    });
    await act(
      tester,
      () => tester.pumpWidget(
        MaterialApp(home: MorningRitualHome(now: () => now)),
      ),
    );
  }

  Future<void> close(WidgetTester tester) =>
      act(tester, () => tester.pumpWidget(const MaterialApp()));

  /// The app is left now, and comes back [at] that time.
  Future<void> comeBack(WidgetTester tester, {required DateTime at}) =>
      act(tester, () async {
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        now = at;
        for (final state in [
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
      });

  Future<void> goToTab(WidgetTester tester, int index) => act(
    tester,
    () async => tester
        .widget<TabBar>(find.byType(TabBar))
        .controller!
        .animateTo(index, duration: Duration.zero),
  );

  final calendar = find.byType(DayCalendar);
  DateTime shownDay(WidgetTester tester) => tester
      .widget<MorningRitualTodayTab>(find.byType(MorningRitualTodayTab))
      .selectedDate;
  Iterable<(String, RitualItemStatus)> record() => entries().values.single.items
      .map((record) => (record.ritualItemId, record.status));

  const completed = RitualItemStatus.completed;
  const skipped = RitualItemStatus.skipped;

  group('midnight', () {
    setUp(() => now = DateTime(2026, 12, 22, 23, 58));

    testWidgets('an open ritual is finished on the day it started', (
      tester,
    ) async {
      await open(tester, [prayer('a', 0), prayer('b', 1), prayer('c', 2)]);
      await press(tester, 'Start Ritual');
      await press(tester, 'Complete');
      now = DateTime(2026, 12, 23, 0, 3);
      await press(tester, 'Complete');
      expect(find.text('Text c'), findsOneWidget);
      await press(tester, 'Complete');

      expect(entries().values.single.date.day, 22);
      expect(record(), [('a', completed), ('b', completed), ('c', completed)]);
      expect(calendar, findsOneWidget);
    });

    testWidgets('coming back the next day drops it and shows today', (
      tester,
    ) async {
      await open(tester, [prayer('a', 0), prayer('b', 1)]);
      await press(tester, 'Start Ritual');
      await press(tester, 'Complete');
      await comeBack(tester, at: DateTime(2026, 12, 23, 7));

      expect(shownDay(tester).day, 23);
      expect(calendar, findsOneWidget);
      expect(find.text('Start Ritual'), findsOneWidget);
      await press(tester, 'Start Ritual');
      expect(find.text('Text a'), findsOneWidget);
      expect(entries(), isEmpty);
    });

    testWidgets('a glance at something else keeps it', (tester) async {
      await open(tester, [prayer('a', 0), prayer('b', 1)]);
      await press(tester, 'Start Ritual');
      await press(tester, 'Complete');
      now = DateTime(2026, 12, 23, 0, 1);
      // The notification shade: the app is not left.
      await act(tester, () async {
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      });
      expect(find.text('Text b'), findsOneWidget);
      // A message is answered.
      await comeBack(tester, at: DateTime(2026, 12, 23, 0, 6));
      expect(find.text('Text b'), findsOneWidget);
      await press(tester, 'Complete');
      expect(entries().values.single.date.day, 22);
      expect(record(), [('a', completed), ('b', completed)]);
    });

    testWidgets('coming back while the timer runs keeps it', (tester) async {
      await open(tester, [timer(0)]);
      await press(tester, 'Start Ritual');
      await pressTimer(tester, 'Start');
      await comeBack(tester, at: DateTime(2026, 12, 23, 0, 3));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('05:00'), findsOneWidget);
      expect(awake, isTrue);

      await comeBack(tester, at: DateTime(2026, 12, 23, 7));
      expect(shownDay(tester).day, 23, reason: 'that timer is over');
      expect(awake, isFalse);
      await close(tester);
    });

    testWidgets('Start on a page left open since yesterday starts today', (
      tester,
    ) async {
      await open(tester, [prayer('a', 0)]);
      now = DateTime(2026, 12, 23, 0, 3);
      await press(tester, 'Start Ritual');
      expect(shownDay(tester).day, 23);
      await press(tester, 'Start Ritual');
      await press(tester, 'Complete');
      expect(entries().values.single.date.day, 23);
    });

    testWidgets('today picked by hand still moves on the next day', (
      tester,
    ) async {
      await open(tester, [prayer('a', 0)]);
      final days = tester.widget<DayCalendar>(calendar);
      now = DateTime(2026, 12, 23, 0, 3);
      await act(tester, () async => days.onDaySelected(now, now));
      await comeBack(tester, at: DateTime(2026, 12, 24, 7));
      expect(shownDay(tester).day, 24);
    });
  });

  group('the other tabs', () {
    testWidgets('a past day from History has its calendar', (tester) async {
      await open(tester, [prayer('a', 0), prayer('b', 1)]);
      await press(tester, 'Start Ritual');
      await press(tester, 'Complete');
      expect(calendar, findsNothing);
      await goToTab(tester, 1);
      await act(
        tester,
        () async => tester
            .widget<MorningRitualHistoryTab>(
              find.byType(MorningRitualHistoryTab),
            )
            .onDateSelected!(DateTime(2026, 12, 10)),
      );
      expect(shownDay(tester).day, 10);
      final days = tester.widget<DayCalendar>(calendar);

      await act(tester, () async => days.onDaySelected(now, now));
      expect(find.text('Text b'), findsOneWidget, reason: 'the ritual goes on');
      expect(calendar, findsNothing);
    });

    testWidgets('a new order repeats and skips no step', (tester) async {
      await open(tester, [prayer('a', 0), prayer('b', 1), prayer('c', 2)]);
      await press(tester, 'Start Ritual');
      await press(tester, 'Complete');
      await goToTab(tester, 2);
      await act(tester, () => MorningRitualService.reorderRitualItems(0, 1));
      await goToTab(tester, 0);

      expect(find.text('Text b'), findsOneWidget);
      await press(tester, 'Complete');
      await press(tester, 'Previous');
      expect(find.text('Text b'), findsOneWidget);
      await press(tester, 'Skip');
      await press(tester, 'Complete');
      expect(record(), [('a', completed), ('b', skipped), ('c', completed)]);
    });

    testWidgets('a deleted step that was done skips none', (tester) async {
      await open(tester, [prayer('a', 0), prayer('b', 1), prayer('c', 2)]);
      await press(tester, 'Start Ritual');
      await press(tester, 'Complete');
      await goToTab(tester, 2);
      await act(tester, () => MorningRitualService.deleteRitualItem('a'));
      await goToTab(tester, 0);
      expect(find.text('Text b'), findsOneWidget);
      expect(find.text('Previous'), findsNothing);

      // The same after the page was closed.
      await close(tester);
      await open(tester, const []);
      expect(find.text('Text b'), findsOneWidget);
    });

    testWidgets('with no step left the ritual is finished', (tester) async {
      await open(tester, [prayer('a', 0), prayer('b', 1)]);
      await press(tester, 'Start Ritual');
      await press(tester, 'Complete');
      await goToTab(tester, 2);
      await act(tester, () => MorningRitualService.deleteRitualItem('b'));
      expect(entries(), isEmpty, reason: 'another step may still be added');
      await goToTab(tester, 0);
      expect(record(), [('a', completed)]);
      expect(calendar, findsOneWidget);
    });

    testWidgets('with every item deleted there is no ritual', (tester) async {
      await open(tester, [prayer('a', 0), prayer('b', 1)]);
      await press(tester, 'Start Ritual');
      await press(tester, 'Complete');
      await goToTab(tester, 2);
      await act(tester, () async => items().clear());
      await goToTab(tester, 0);
      expect(entries(), isEmpty);
      expect(calendar, findsOneWidget);
      expect(find.text('Start Ritual'), findsOneWidget);
    });

    testWidgets('the timer goes on behind them', (tester) async {
      await open(tester, [timer(0)]);
      await press(tester, 'Start Ritual');
      await pressTimer(tester, 'Start');
      await goToTab(tester, 2);
      await pass(tester, const Duration(minutes: 1));
      expect(awake, isTrue);
      await goToTab(tester, 0);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('09:00'), findsOneWidget);
      await close(tester);
    });

    testWidgets('a finished day deleted in History can be done again', (
      tester,
    ) async {
      await open(tester, [prayer('a', 0)]);
      await press(tester, 'Start Ritual');
      await press(tester, 'Complete');
      await goToTab(tester, 1);
      await act(
        tester,
        () => MorningRitualService.deleteEntry(entries().values.single.id),
      );
      await goToTab(tester, 0);
      expect(find.text('Start Ritual'), findsOneWidget);
    });

    testWidgets('deleting the last day in History says so', (tester) async {
      await open(tester, [prayer('a', 0)]);
      await press(tester, 'Start Ritual');
      await press(tester, 'Complete');
      // The next message would wait behind the one about the finished ritual.
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .clearSnackBars();
      await goToTab(tester, 1);
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();
      final delete = tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Delete'))
          .onPressed!;
      await act(tester, () async {
        delete();
        // The list is drawn anew before the write is done.
        await Future<void>.microtask(() {});
        await tester.pump();
      });
      expect(tester.takeException(), isNull);
      expect(find.text('Entry deleted'), findsOneWidget);
    });
  });

  group('the timer', () {
    testWidgets('follows the clock while the app is away', (tester) async {
      await open(tester, [timer(0), prayer('b', 1)]);
      await press(tester, 'Start Ritual');
      await pressTimer(tester, 'Start');
      await pass(tester, const Duration(minutes: 4));
      expect(find.text('06:00'), findsOneWidget);

      await press(tester, 'Complete');
      await press(tester, 'Yes');
      await press(tester, 'Complete');
      final done = entries().values.single.items.first;
      expect(done.status, skipped);
      expect(done.actualDurationSeconds, 240);
      expect(awake, isFalse);
    });

    testWidgets('rings once when the app comes back after its end', (
      tester,
    ) async {
      await open(tester, [timer(0), prayer('b', 1)]);
      await press(tester, 'Start Ritual');
      await pressTimer(tester, 'Start');
      expect(awake, isTrue);
      await pass(tester, const Duration(minutes: 25));
      expect(find.text('00:00'), findsOneWidget);
      expect(alarms, 1);
      expect(awake, isFalse);
      expect(actionOf(tester, 'Start'), isNull, reason: 'nothing left to run');
      await pass(tester, const Duration(seconds: 5));
      expect(alarms, 1);

      await press(tester, 'Complete');
      await press(tester, 'Complete');
      final done = entries().values.single.items.first;
      expect(done.status, completed);
      expect(done.actualDurationSeconds, 600);
    });

    testWidgets('goes on when the clock is set back', (tester) async {
      await open(tester, [timer(0)]);
      await press(tester, 'Start Ritual');
      await pressTimer(tester, 'Start');
      await pass(tester, const Duration(minutes: 1));
      await pass(tester, const Duration(hours: -1));
      expect(find.text('09:00'), findsOneWidget);
      await pass(tester, const Duration(minutes: 4));
      expect(find.text('05:00'), findsOneWidget);
      await pass(tester, const Duration(minutes: 5));
      expect(alarms, 1);
      expect(awake, isFalse);
      await close(tester);
    });

    testWidgets('Pause keeps the time and Stop puts it back', (tester) async {
      await open(tester, [timer(0)]);
      await press(tester, 'Start Ritual');
      await pressTimer(tester, 'Start');
      await pass(tester, const Duration(minutes: 1));
      await pressTimer(tester, 'Pause');
      await pass(tester, const Duration(minutes: 1));
      expect(find.text('09:00'), findsOneWidget);
      expect(awake, isFalse);

      await pressTimer(tester, 'Resume');
      await pass(tester, const Duration(minutes: 1));
      expect(find.text('08:00'), findsOneWidget);
      expect(awake, isTrue);

      await pressTimer(tester, 'Stop');
      expect(find.text('10:00'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
      expect(awake, isFalse);
    });

    for (final (name, leave) in <(String, Future<void> Function(WidgetTester))>[
      ('Skip', (tester) => press(tester, 'Skip')),
      ('Previous', (tester) => press(tester, 'Previous')),
      ('closing the page', close),
    ]) {
      testWidgets('$name lets the screen sleep and ends it', (tester) async {
        await open(tester, [prayer('a', 0), timer(1), prayer('b', 2)]);
        await press(tester, 'Start Ritual');
        await press(tester, 'Complete');
        await pressTimer(tester, 'Start');
        await pass(tester, const Duration(seconds: 1));
        expect(awake, isTrue);
        await leave(tester);
        expect(awake, isFalse);
        await pass(tester, const Duration(minutes: 20));
        expect(alarms, 0);
        await close(tester);
      });

      testWidgets('$name ends the vibration', (tester) async {
        await open(tester, [prayer('a', 0), timer(1), prayer('b', 2)]);
        await press(tester, 'Start Ritual');
        await press(tester, 'Complete');
        await pressTimer(tester, 'Start');
        await pass(tester, const Duration(minutes: 10));
        expect(vibration, contains('vibrate'));
        await leave(tester);
        expect(vibration, contains('cancel'));
        vibration.clear();
        await tester.pump(const Duration(seconds: 3));
        expect(vibration, isNot(contains('vibrate')));
        await close(tester);
      });
    }
  });
}
