# Android system bars

Play flags `setStatusBarColor`, `setNavigationBarColor` and `setNavigationBarDividerColor`, which Android 15 deprecates. The calls are in Flutter's `PlatformPlugin`, but it makes each one only when the Dart style carries that colour. Without `AppBarTheme.systemOverlayStyle`, Material's `AppBar` fills in a status bar colour, so every screen triggers the call.

One style with all three colours null removes the calls. Icon brightness goes another way (`WindowInsetsControllerCompat`) and stays set. With `targetSdk` 35 or higher, Android 15 draws edge to edge regardless, so each `Scaffold` body needs its own bottom inset.

Sources: [Android 15 behaviour changes](https://developer.android.com/about/versions/15/behavior-changes-15), [`system_ui.dart`](../../lib/shared/utils/system_ui.dart); [`edge_to_edge_test.dart`](../../test/edge_to_edge_test.dart) fails if Flutter's default changes.
