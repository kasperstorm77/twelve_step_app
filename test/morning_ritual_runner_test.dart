import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:twelvestepsapp/morning_ritual/models/morning_ritual_entry.dart';
import 'package:twelvestepsapp/morning_ritual/models/ritual_item.dart';
import 'package:twelvestepsapp/morning_ritual/pages/morning_ritual_today_tab.dart';
import 'package:twelvestepsapp/morning_ritual/services/morning_randomizer_source.dart';
import 'package:twelvestepsapp/shared/widgets/app_card.dart';

import 'support/contrast.dart';
import 'support/hive_test_harness.dart';

/// Drives the real Today-tab runner.
///
/// The selection semantics of a reading — start draws,
/// previous / start-over / resume do **not** redraw, complete and skip
/// snapshot what was shown — live in this widget, so proving them means
/// pumping the widget rather than calling the service.
///
/// **Every interaction goes through [act].** A `testWidgets` body runs inside
/// a fake-async zone, and the runner writes to Hive on each step (draft saves,
/// the finished entry). Those futures resolve on the real event loop, which
/// the fake zone never advances, so a plain `tester.tap` leaves a write
/// permanently in flight — and Hive's per-box lock then deadlocks teardown.
/// `runAsync` steps outside the fake zone so the write actually lands.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory supportDir;

  /// Plugin channels the runner touches. Without these the alarm and
  /// wake-lock calls raise MissingPluginException after the test completes.
  void mockPlugins() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in const ['flutter_ringtone_player', 'vibration']) {
      messenger.setMockMethodCallHandler(
        MethodChannel(name),
        (call) async => null,
      );
    }
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => supportDir.path,
    );
    // wakelock_plus is a Pigeon API, so it speaks over BasicMessageChannels
    // rather than a MethodChannel. A Pigeon reply for a void call is a
    // one-element list holding the result.
    const pigeon = StandardMessageCodec();
    for (final method in const ['toggle', 'isEnabled']) {
      messenger.setMockMessageHandler(
        'dev.flutter.pigeon.wakelock_plus_platform_interface.'
        'WakelockPlusApi.$method',
        (message) async => pigeon.encodeMessage(<Object?>[
          method == 'isEnabled' ? false : null,
        ]),
      );
    }
  }

  /// A Just for Today reading followed by an ordinary prayer.
  Future<void> seedDefaultItems() async {
    final box = Hive.box<RitualItem>('morning_ritual_items');
    await box.clear();
    await box.put(
      'jft',
      RitualItem(
        id: 'jft',
        name: 'Just for Today',
        type: RitualItemType.prayer,
        // If this ever reaches the screen, the draw was not used.
        prayerText: 'PLACEHOLDER-NEVER-SHOWN',
        sortOrder: 0,
        randomizerSourceId: MorningRandomizerContract.justForTodaySourceId,
      ),
    );
    await box.put(
      'third-step',
      RitualItem(
        id: 'third-step',
        name: '3rd Step Prayer',
        type: RitualItemType.prayer,
        prayerText: 'God, I offer myself to Thee',
        sortOrder: 1,
      ),
    );
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mr_runner_');
    supportDir = await Directory.systemTemp.createTemp('mr_runner_support_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(9)) {
      Hive.registerAdapter(RitualItemTypeAdapter());
      Hive.registerAdapter(RitualItemAdapter());
      Hive.registerAdapter(RitualItemStatusAdapter());
      Hive.registerAdapter(RitualItemRecordAdapter());
      Hive.registerAdapter(MorningRitualEntryAdapter());
    }
    await Hive.openBox<RitualItem>('morning_ritual_items');
    await Hive.openBox<MorningRitualEntry>('morning_ritual_entries');
    await Hive.openBox<dynamic>('settings');
    MorningRandomizerSource.resetForTest();
    await MorningRandomizerSource.ensureLoaded();
    mockPlugins();
    await seedDefaultItems();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await tempDir.delete(recursive: true);
    await supportDir.delete(recursive: true);
  });

  /// Run [body] outside the fake-async zone, let its Hive writes land, then
  /// rebuild. See the note at the top of the file.
  ///
  /// The interaction MUST stay inside `runAsync`. Moving the tap into the fake
  /// zone — to make gesture recognisers resolve on framework timers — instead
  /// reproduces the deadlock this file was built to avoid: the Hive write goes
  /// in flight, the fake zone never pumps the real event loop, and the suite
  /// hangs rather than fails. Measured: a full ten minutes before it was
  /// killed. Don't "fix" the ordering here without reading
  /// docs/research/hive-widget-tests.md first.
  Future<void> act(WidgetTester tester, Future<void> Function() body) async {
    await tester.runAsync(() async {
      await body();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await writesDone([
        Hive.box<RitualItem>('morning_ritual_items'),
        Hive.box<MorningRitualEntry>('morning_ritual_entries'),
        Hive.box('settings'),
      ]);
    });
    await tester.pumpAndSettle();
  }

  /// Runs the button of type [button] labelled [label].
  ///
  /// Not with `tester.tap`: a tap is recognised on the test's fake clock, which
  /// stands still in here, so now and then it arrived and the button did
  /// nothing. The button still has to be on the screen, enabled and in reach.
  VoidCallback pressOf(String label, [Type button = ButtonStyleButton]) {
    final text = find.text(label);
    final match = button == ButtonStyleButton
        ? find.ancestor(of: text, matching: find.bySubtype<ButtonStyleButton>())
        : find.widgetWithText(button, label);
    expect(match.hitTestable(), findsOneWidget);
    return (match.evaluate().single.widget as ButtonStyleButton).onPressed!;
  }

  Future<void> press(
    WidgetTester tester,
    String label, [
    Type button = ButtonStyleButton,
  ]) async {
    await tester.ensureVisible(find.text(label).last);
    await tester.pumpAndSettle();
    // Not `=> …()`: that would wait for the button's own work, and "Start
    // Over" waits for an answer to its dialog.
    await act(tester, () async {
      pressOf(label, button)();
    });
  }

  Future<void> pumpRunner(WidgetTester tester, {String locale = 'en'}) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('da')],
        // Mirror AppWidget: without these, Danish has no MaterialLocalizations
        // and the framework throws.
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: MorningRitualTodayTab(selectedDate: DateTime.now()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The catalog reading currently on screen, whichever option was drawn.
  String shownReading([String localeCode = 'en']) {
    final matches = MorningRandomizerSource.optionsFor(
      MorningRandomizerContract.justForTodaySourceId,
      localeCode,
    ).where((o) => find.text(o.text).evaluate().isNotEmpty).toList();
    expect(
      matches,
      hasLength(1),
      reason: 'exactly one catalog reading should be on screen',
    );
    return matches.single.text;
  }

  RitualItemRecord recordFor(String itemId) => Hive.box<MorningRitualEntry>(
    'morning_ritual_entries',
  ).values.single.items.firstWhere((r) => r.ritualItemId == itemId);

  testWidgets('starting the ritual draws a reading, not the prayer text', (
    tester,
  ) async {
    await pumpRunner(tester);
    await press(tester, 'Start Ritual');

    expect(find.text('Just for Today'), findsOneWidget);
    expect(find.text('PLACEHOLDER-NEVER-SHOWN'), findsNothing);
    shownReading();
  });

  testWidgets('previous shows the same reading, not a new draw', (
    tester,
  ) async {
    await pumpRunner(tester);
    await press(tester, 'Start Ritual');
    final first = shownReading();

    await press(tester, 'Complete');
    expect(find.text('God, I offer myself to Thee'), findsOneWidget);

    await press(tester, 'Previous');
    expect(
      shownReading(),
      first,
      reason: 'stepping back must not redraw the day\'s reading',
    );
  });

  testWidgets('start over keeps the day\'s reading', (tester) async {
    await pumpRunner(tester);
    await press(tester, 'Start Ritual');
    final first = shownReading();

    // The page's Start Over is an OutlinedButton; the confirmation dialog's is
    // an ElevatedButton with the same label.
    await press(tester, 'Complete');
    await press(tester, 'Start Over', OutlinedButton);
    expectReadable(
      tester.widget(find.widgetWithText(ElevatedButton, 'Start Over')),
    );
    await press(tester, 'Start Over', ElevatedButton);

    expect(
      shownReading(),
      first,
      reason: 'restarting the ritual is still the same day',
    );
  });

  testWidgets('resuming after leaving the screen shows the same reading', (
    tester,
  ) async {
    await pumpRunner(tester);
    await press(tester, 'Start Ritual');
    final first = shownReading();

    // Navigate away, then come back to a fresh widget reading the draft.
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpAndSettle();
    await pumpRunner(tester);

    expect(
      shownReading(),
      first,
      reason: 'the device-local draft carries the draw across a rebuild',
    );
  });

  testWidgets('completing snapshots exactly what was on screen', (
    tester,
  ) async {
    await pumpRunner(tester);
    await press(tester, 'Start Ritual');
    final shown = shownReading();

    await press(tester, 'Complete');
    await press(tester, 'Complete');

    final reading = recordFor('jft');
    expect(reading.status, RitualItemStatus.completed);
    expect(reading.selectedContentId, isNotNull);
    expect(reading.selectedContentText, shown);

    // A static item snapshots nothing — both fields stay null.
    final plain = recordFor('third-step');
    expect(plain.selectedContentId, isNull);
    expect(plain.selectedContentText, isNull);
  });

  testWidgets('leaving while the finished ritual is saved', (tester) async {
    final started = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MorningRitualTodayTab(
            selectedDate: DateTime.now(),
            onRitualStartedChanged: started.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(started, [false], reason: 'the page is told the state at the start');
    started.clear();
    await press(tester, 'Start Ritual');
    await press(tester, 'Complete');

    await tester.ensureVisible(find.text('Complete'));
    await tester.pumpAndSettle();
    await act(tester, () async {
      pressOf('Complete')();
      // The entry is still being written when the screen closes.
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    });

    expect(tester.takeException(), isNull);
    expect(started, [true, false], reason: 'the page learns that it ended');
    expect(recordFor('jft').status, RitualItemStatus.completed);
  });

  for (final (name, open, answer) in const [
    ('Start Over', 'Start Over', 'Start Over'),
    ('finishing a timer early', 'Complete', 'Yes'),
  ]) {
    testWidgets('$name: the page closed behind the question', (tester) async {
      await tester.runAsync(() async {
        final items = Hive.box<RitualItem>('morning_ritual_items');
        await items.clear();
        await items.put(
          'timer',
          RitualItem(
            id: 'timer',
            name: 'Meditation',
            type: RitualItemType.timer,
            durationSeconds: 600,
            sortOrder: 0,
          ),
        );
      });
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: shown,
              builder: (_, visible, _) => visible
                  ? MorningRitualTodayTab(selectedDate: DateTime.now())
                  : const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await press(tester, 'Start Ritual');
      await press(tester, open);
      await act(tester, () async => shown.value = false);
      await press(tester, answer, ElevatedButton);

      expect(tester.takeException(), isNull);
      expect(Hive.box<MorningRitualEntry>('morning_ritual_entries'), isEmpty);
    });
  }

  testWidgets('the buttons of a running ritual are readable', (tester) async {
    await pumpRunner(tester);
    await press(tester, 'Start Ritual');
    for (final label in const ['Complete', 'Skip']) {
      final button = find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expectReadable(tester.widget(button));
    }
  });

  testWidgets('a pasted prayer has even lines from the left', (tester) async {
    await tester.runAsync(() async {
      final box = Hive.box<RitualItem>('morning_ritual_items');
      await box.clear();
      await box.put(
        'pasted',
        RitualItem(
          id: 'pasted',
          name: 'Pasted',
          type: RitualItemType.prayer,
          prayerText:
              'The rain that falls on the\nroof tonight is the same\n'
              'rain that feeds the field.',
          sortOrder: 0,
        ),
      );
    });
    await pumpRunner(tester);
    await press(tester, 'Start Ritual');

    final text = tester.widget<Text>(find.textContaining('The rain'));
    expect(
      text.data,
      'The rain that falls on the roof tonight is the same '
      'rain that feeds the field.',
    );
    expect(text.textAlign, TextAlign.start);
  });

  /// The card with the day's reading: the practice's name above the text.
  Finder readingCard(String text) => find.ancestor(
    of: find.text(text),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is AppCard &&
          widget.key == const ValueKey('reading-of-the-day'),
    ),
  );

  testWidgets('skipping still records the reading that was offered', (
    tester,
  ) async {
    await pumpRunner(tester);
    await press(tester, 'Start Ritual');
    final shown = shownReading();

    await press(tester, 'Skip');
    await press(tester, 'Complete');

    final reading = recordFor('jft');
    expect(reading.status, RitualItemStatus.skipped);
    expect(reading.selectedContentText, shown);
  });

  testWidgets('the finished day shows the reading it recorded', (tester) async {
    await pumpRunner(tester);
    await press(tester, 'Start Ritual');
    final shown = shownReading();
    await press(tester, 'Complete');
    await press(tester, 'Complete');

    // The completed view replaces the runner for the same day. The reading
    // stands in full on its own card, and not once more in the list.
    expect(find.text(shown), findsOneWidget);
    expect(readingCard(shown), findsOneWidget);
  });

  testWidgets('a skipped reading stays to be read', (tester) async {
    await pumpRunner(tester);
    await press(tester, 'Start Ritual');
    final shown = shownReading();
    await press(tester, 'Skip');
    await press(tester, 'Complete');

    expect(readingCard(shown), findsOneWidget);
  });

  for (final (name, status, deleted) in [
    ('a missed step', RitualItemStatus.missed, false),
    ('a practice that was deleted', RitualItemStatus.completed, true),
  ]) {
    testWidgets('$name has no card of its own', (tester) async {
      const text = 'What was read';
      await tester.runAsync(() async {
        if (deleted) {
          await Hive.box<RitualItem>('morning_ritual_items').delete('jft');
        }
        final today = DateTime.now();
        await Hive.box<MorningRitualEntry>('morning_ritual_entries').put(
          'today',
          MorningRitualEntry(
            id: 'today',
            date: DateTime(today.year, today.month, today.day),
            items: [
              RitualItemRecord(
                ritualItemId: 'jft',
                ritualItemName: 'Just for Today',
                status: status,
                selectedContentId: 'gone-from-the-catalog',
                selectedContentText: text,
              ),
            ],
          ),
        );
      });
      await pumpRunner(tester);

      expect(find.text(text), findsOneWidget, reason: 'the list keeps it');
      expect(readingCard(text), findsNothing);
    });
  }

  testWidgets('a Danish ritual draws and records Danish text', (tester) async {
    await pumpRunner(tester, locale: 'da');
    await press(tester, 'Start Ritual');

    final danish = shownReading('da');
    expect(
      MorningRandomizerSource.optionsFor(
        MorningRandomizerContract.justForTodaySourceId,
        'en',
      ).every((o) => o.text != danish),
      isTrue,
      reason: 'a Danish ritual must not show English copy',
    );

    await press(tester, 'Fuldfør');
    await press(tester, 'Fuldfør');
    expect(recordFor('jft').selectedContentText, danish);
  });

  testWidgets('a finished reading follows the language after a restart', (
    tester,
  ) async {
    const source = MorningRandomizerContract.justForTodaySourceId;
    final english = MorningRandomizerSource.optionsFor(source, 'en').first;
    final danish = MorningRandomizerSource.textForOption(
      source,
      english.id,
      'da',
    )!;
    await tester.runAsync(() async {
      await Hive.box<MorningRitualEntry>('morning_ritual_entries').put(
        'today',
        MorningRitualEntry(
          id: 'today',
          date: DateTime.now(),
          items: [
            RitualItemRecord(
              ritualItemId: 'jft',
              ritualItemName: 'Just for Today',
              status: RitualItemStatus.completed,
              selectedContentId: english.id,
              selectedContentText: english.text,
            ),
          ],
        ),
      );
    });
    // A restarted app has not read the catalogue yet.
    MorningRandomizerSource.resetForTest();
    await act(tester, () => pumpRunner(tester, locale: 'da'));

    expect(readingCard(danish), findsOneWidget);
  });

  testWidgets('a ritual with no randomized item behaves exactly as before', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final box = Hive.box<RitualItem>('morning_ritual_items');
      await box.clear();
      await box.put(
        'third-step',
        RitualItem(
          id: 'third-step',
          name: '3rd Step Prayer',
          type: RitualItemType.prayer,
          prayerText: 'God, I offer myself to Thee',
          sortOrder: 0,
        ),
      );
    });
    await pumpRunner(tester);

    await press(tester, 'Start Ritual');
    expect(find.text('God, I offer myself to Thee'), findsOneWidget);

    await press(tester, 'Complete');
    final record = recordFor('third-step');
    expect(record.selectedContentId, isNull);
    expect(record.selectedContentText, isNull);
  });

  testWidgets('an unknown reading source falls back to the prayer text', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final box = Hive.box<RitualItem>('morning_ritual_items');
      await box.clear();
      await box.put(
        'future',
        RitualItem(
          id: 'future',
          name: 'From a later release',
          type: RitualItemType.prayer,
          prayerText: 'Fallback text',
          sortOrder: 0,
          randomizerSourceId: 'a_source_this_build_does_not_ship',
        ),
      );
    });
    await pumpRunner(tester);

    await press(tester, 'Start Ritual');
    expect(find.text('Fallback text'), findsOneWidget);
  });
}
