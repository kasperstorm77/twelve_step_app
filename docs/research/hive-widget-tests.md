# Widget tests that write to Hive

The body of `testWidgets` runs on a fake clock. Hive's writes finish on the real event loop, which the fake clock never runs, so a plain `tester.tap` that causes a write leaves it open. Hive's lock per box then blocks the tear-down, and the test hangs instead of failing.

- Open boxes in `setUp`, and run every press and every seed write inside `tester.runAsync`. The `act` and `press` helpers in [`morning_ritual_runner_test.dart`](../../test/morning_ritual_runner_test.dart) do it.
- Inside `runAsync` the framework's own timers stand still, and a tap is recognized with such a timer. A tap can therefore arrive without `onPressed` running, about once in six full runs. Running the button's `onPressed` instead is steady; do not await its result, because it can wait for a dialog.
- A fixed wait after a press is too short when the disk is busy: three full runs failed that way while a release build ran beside them. `writesDone` in [`hive_test_harness.dart`](../../test/support/hive_test_harness.dart) queues behind the writes instead.
- A page animation started inside `runAsync` ends on the real clock. Until one more turn of `runAsync`, the scrolled list ignores taps.
- A `.last` finder throws when nothing matches, so it cannot ask whether something is there yet.
- A Danish screen needs the `GlobalMaterialLocalizations` delegates and `initializeDateFormatting()`.

What else was tried: [history/morning-ritual.md](../history/morning-ritual.md).

Sources: [`WidgetTester.runAsync`](https://api.flutter.dev/flutter/flutter_test/WidgetTester/runAsync.html), measured in this repository.
