# Widget tests that write to Hive

The body of `testWidgets` runs on a fake clock. Hive's writes finish on the real event loop, which the fake clock never runs, so a plain `tester.tap` that causes a write leaves it open. Hive's lock per box then blocks the tear-down, and the test hangs instead of failing.

- Open boxes in `setUp`, and run every tap and every seed write inside `tester.runAsync`. The `act` helper in [`morning_ritual_runner_test.dart`](../../test/morning_ritual_runner_test.dart) does it.
- Inside `runAsync` the framework's own timers stand still, and a tap is recognized with such a timer. A tap can therefore arrive without `onPressed` running. This is why the "start over" test fails now and then.
- A page animation started inside `runAsync` ends on the real clock. Until one more turn of `runAsync`, the scrolled list ignores taps.
- A `.last` finder throws when nothing matches, so it cannot ask whether something is there yet.
- A Danish screen needs the `GlobalMaterialLocalizations` delegates and `initializeDateFormatting()`.

What was tried against the failing test: [history/morning-ritual.md](../history/morning-ritual.md).

Sources: [`WidgetTester.runAsync`](https://api.flutter.dev/flutter/flutter_test/WidgetTester/runAsync.html), measured in this repository.
