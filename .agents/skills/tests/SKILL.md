---
name: tests
description: How to run, choose and write tests in this Flutter repository, with the traps that make a test hang, flake or pass for the wrong reason. Use it before writing or changing any test, when a test hangs, times out or fails only sometimes, when fixing a bug (the failing test comes first), and before calling a change done.
---

# Tests

## Run

| When | Command |
| --- | --- |
| While working | `flutter test test/<file>_test.dart` |
| Before a change is done | `flutter analyze`, then `flutter test` |
| Export, restore, a shared record or the reading catalogue changed | also `bash scripts/verify-cross-app-recovery.sh` |
| Documents, history or memory changed | `python3 scripts/check-docs.py` |

Every one ends with exit 0. When a test fails only sometimes, find the cause; never loosen its assertion.

## Which test guards what

| Touched | Test |
| --- | --- |
| Export, restore, box set | `backup_round_trip`, `cross_app_data_safety` |
| Shared records, zoned times | `shared_json_parity`, `emotional_sobriety_import`, `cross_app_export_fixture` |
| Which side is newer, uploads | `sync_clock_catchup`, `no_auto_overwrite`, `upload_outcome` |
| Drive: dead tokens, the newest backup, what is kept | `drive_backups`, `drive_auth_error`, `drive_crud_decode` |
| Local backup folder | `local_backup_directory` |
| Newer data at start-up, the status line | `newer_data_prompt` |
| Data Management: sign-in, restore, lists | `data_management` |
| "Clear All Data", reminders after a restore | `clear_all`, `restore_reminders` |
| When a reminder rings, its channel, time zones | `reminder_schedule` |
| Text that is not saved when a restore or a switch comes, and text that is finished | `restore_while_editing`, `draft_after_restore` |
| 4th Step form, drafts, CSV | `fourth_step_form` |
| 8th Step board and dialog | `eighth_step_board` |
| Gratitude form, drafts, new day | `gratitude_form` |
| Agnosticism's paper and archive | `agnosticism_flip` |
| Morning Ritual | the `morning_ritual_*` and `morning_randomizer*` files |
| Evening Ritual, midnight | `evening_ritual_form`, `ritual_calendar` |
| Order in the 4th Step and Agnosticism | `reorder_by_drag`, `agnosticism_order` |
| The privacy policy link | `privacy_policy_link` |
| "Export to JSON" and the question before an import | `json_export` |
| Both rituals' calendar and day change | `ritual_calendar`, `selected_day_rollover` |
| Texts, dates, both languages | `localized_dates`, `counted_texts`, `naming_rule` |
| Shared components, copies of them, the lines of a prayer | `shared_components` |
| Cut, pale or broken texts and uneven cards, on every page. A new page or window goes into `test/support/all_pages.dart` | `readable_pages` |
| The store pictures and their invented entries. `STORE_PICTURES=<folder>` also writes the files | `store_pictures` |
| Screen edges, system bars | `edge_to_edge` |
| Dragging rows, the calendar, page transitions | `reorder_by_drag`, `ritual_calendar`, `page_transition` |

## Write

1. **Through the real path.** Use the real service on a real box in a temporary folder; [`hive_test_harness.dart`](../../../test/support/hive_test_harness.dart) opens the same boxes as `main.dart`. A stubbed service hides the fault in the service.
2. **See it fail first.** For a bug, the test fails before the fix. For existing behaviour, empty the function once and watch the test go red.
3. **Enough data to reach the code.** Order needs three rows and a middle one moved: with one row the move is impossible and the test proves nothing.
4. **Data from a real run.** Files from the other app are captured from its own builder. Values written by hand once let both suites pass while every real transfer failed.
5. **Never change someone's settings or data, or the assertion, to get green.** Find out which is wrong, the check or the code.

## Widget tests that write to Hive

The test body runs on a fake clock; Hive's writes need the real one. A plain `tester.tap` that causes a write therefore hangs the tear-down.

- Open boxes in `setUp`, and run every press and seed write inside `tester.runAsync`. Copy the `act` and `press` helpers from `test/morning_ritual_runner_test.dart`: `press` runs the button's action, because a tap now and then does nothing in there. After a press that saves, wait with `writesDone` from the harness, not for a fixed time.
- Draw Danish screens with the `GlobalMaterialLocalizations` delegates and `initializeDateFormatting()`.
- Mock the channels for sound, vibration and keeping the screen awake; the same test shows how.

Why, and what does not help: `docs/research/hive-widget-tests.md`.
