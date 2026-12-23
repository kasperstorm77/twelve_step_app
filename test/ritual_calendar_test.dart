import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:twelvestepsapp/evening_ritual/pages/evening_ritual_home.dart';
import 'package:twelvestepsapp/morning_ritual/pages/morning_ritual_home.dart';

import 'support/hive_test_harness.dart';

/// The week calendar on top of both rituals, on the real pages.
///
/// `table_calendar` draws its own header buttons with the Material library
/// that ships inside Flutter, and on Android those need an ancestor of that
/// same library. The app's own widgets come from `material_ui`, so the header
/// has to be the app's own; this fails when it is not.
void main() {
  // Once for the file: `ReflectionService` keeps the box it opened first.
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
      await Future<void>.delayed(const Duration(milliseconds: 50));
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

  for (final MapEntry(key: name, value: page) in pages.entries) {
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
}
