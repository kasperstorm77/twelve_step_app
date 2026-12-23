# Core / bootstrap — area rules

App shell wiring. This folder holds `app_module.dart` (Flutter Modular
DI + the `/` route) and `app_widget.dart` (root `MaterialApp.router`).
The bootstrap itself lives in [lib/main.dart](../main.dart). See
[architecture.md §6](../../docs/architecture.md).

## main.dart bootstrap rules
- **Register all 17 Hive adapters BEFORE opening any box.** The frozen
  typeId map is in [architecture.md §2.1](../../docs/architecture.md);
  next free id is 17.
- **Keep the open-box set in sync with `SyncPayloadBuilder`** — it reads
  every box unguarded, so a box it expects but `main.dart` didn't open
  throws at upload.
- **Every data box opens with the delete-and-recreate-on-corruption
  fallback;** the `settings` box has none (corrupt `settings` = startup
  throws). Don't add a fallback to `settings`.

## app_widget rules
- **Morning-ritual force-load runs in two places** — `main.dart` at
  startup (after Drive sync, so restored settings win) and
  `AppWidget.didChangeAppLifecycleState` on resume — both guarded
  once-per-day. Keep both.
- The post-frame **"Newer Data Available"** dialog appears when
  `AllAppsDriveService.uploadsBlocked`. `shared/widgets/newer_data_prompt.dart`
  owns it, for the start and for an upload by hand in Data Management:
  *Keep Local* unblocks uploads, *Fetch* unblocks them only after a restore
  that succeeded. Never unblock on a failure: the older data on the device
  would become the newest backup.
- The dialog's context comes from `Modular.routerDelegate.navigatorKey`,
  not from the widget, which sits above the navigator.
- `AppHomePage` wraps `AppRouter` in a `ValueListenableBuilder` on
  `DataRefreshService.revision` so a restore rebuilds the whole tree.
- **`ThemeData.appBarTheme.systemOverlayStyle` must stay
  [`appSystemOverlayStyle`](../shared/utils/system_ui.dart)**, whose three bar
  colours are null. Flutter calls Android's deprecated `setStatusBarColor` /
  `setNavigationBarColor` / `setNavigationBarDividerColor` for each non-null
  colour, and Material's AppBar default supplies one if the theme doesn't.
  `targetSdk` 36 means edge-to-edge is forced, so a new `Scaffold` body needs
  `SafeArea(top: false, ...)`.
