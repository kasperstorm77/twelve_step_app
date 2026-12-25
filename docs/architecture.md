# Architecture

12 Steps App is a Flutter app: six recovery tools and a reminders module that share one offline-first Hive store and one optional backup file. There is no backend. Every tool keeps its data on the device; the only cloud part is a JSON backup in the app's own private folder of the person's Google Drive. Without a Google account the whole app works.

This document describes what the app does and the rules every change keeps. How it is set up and distributed is in [deployment.md](deployment.md), why it is so in [decisions/](#10-decisions).

## 1. The tools

Each tool lives in `lib/<area>/` with `models/`, `services/` and `pages/`, owns its boxes, and sends every change through its own service. Every screen's app bar has four actions: app switcher, help, settings (Data Management) and the EN/DA language popup.

### 1.1 4th Step Inventory (`lib/fourth_step/`)

Inventory entries in four categories (resentment, fear, harms, sexual harms) with five fields: who or what, why, what it affects, my part, shortcomings. The category decides the field labels and tooltips. An entry can carry one or more reusable "I Am" definitions; a definition in use cannot be deleted.

Three tabs. Form. Entries: a text filter on the first field from two characters, category chips, drag to reorder, normal or compact cards. Settings: "I Am" definitions, compact view, CSV export in the order of the list, with `;` separators, a UTF-8 byte order mark, and an apostrophe before text a spreadsheet would run as a formula.

Unsaved text is kept while the page is closed, until the app stops. An edit whose entry is gone is saved as a new entry.

### 1.2 8th Step Amends (`lib/eighth_step/`)

One `Person` per amend, in one of three willingness columns, Yes, No or Maybe, with notes and an "amends done" flag. The screen is a drag-and-drop board. `sortOrder` leaves gaps of 1000 and the column is renumbered when neighbours meet. `PersonEditDialog` adds and edits.

### 1.3 Morning Ritual (`lib/morning_ritual/`)

An ordered list of ritual items: *timer* (a countdown that rings at the end) and *prayer* (a text to read). The Today tab runs them one by one and records each as completed or skipped; the finished day becomes one `MorningRitualEntry`. History and a week/month calendar show past days. A prayer reads from the left; line breaks that came along from a pasted column are left out on the screen, and the stored text stays as it was written.

- **Timer.** The time left is read from the clock, so it is right after the app was away; and the phone rings for one that ends while the app is away: when the app is hidden, [`timer_alarm.dart`](../lib/morning_ritual/services/timer_alarm.dart) leaves the end with it, for a receiver of our own on Android and as a one-time notification on iOS, and the app takes it back when it is opened [ADR-0011]. What the phone could not ring, the app rings then. Stop puts back the full time, Pause keeps it. The timer goes on behind History and Settings. The screen is kept awake only while a timer counts. The end plays the sound named by `soundId` (default, notification, alarm, ringtone), chosen in [`alarm_sound.dart`](../lib/morning_ritual/services/alarm_sound.dart), and vibrates three times, each only if the item allows it. The sound ends after half a minute at the latest. Desktop plays the system alert, and the item editor says so.
- **Draft.** A ritual in progress is kept in the `settings` box on this device only. It survives leaving the page and a restart on the same day. Steps are known by item id, so items can be moved or deleted during a ritual.
- **Auto-load.** If enabled, the app opens Morning Ritual once per calendar day inside a time window (default 05:00 to 09:00, start included, end excluded). `main.dart` decides after the Drive check, `AppWidget` again on resume.
- **Day change.** A ritual belongs to the day it was started on. When the app comes back on a new day, an unfinished one is dropped, without ringing, if the app was away for an hour or more and its timer no longer runs, and the calendar moves to today if the page chose the day itself ([`selected_day_rollover.dart`](../lib/shared/utils/selected_day_rollover.dart)).

**Just for Today.** A prayer item may name a reading source in `randomizerSourceId` instead of carrying its own text. The editor offers Timer, Prayer and Just for Today, but the third is stored as a prayer with `randomizerSourceId: just_for_today`. Its ten readings, in English and Danish, are data in [`morning_randomizer_v1.json`](../assets/content/morning_randomizer_v1.json), generated from the Emotional Sobriety catalogue ([assets/content/README.md](../assets/content/README.md)).

- One reading is drawn when the day's ritual starts and held in the draft; resume, previous and start over show the same one.
- The completed or skipped record stores `selectedContentId` and `selectedContentText`, both or neither. Other items and missed days store neither.
- A finished day shows its reading in full on a card of its own, done or skipped, as long as the item exists.
- History shows a known reading in the current language and otherwise the stored text.
- An unknown source is kept and falls back to the item's own text. A source is never blank, and only a prayer has one: changing the item to a timer clears it.
- At most one item has a source, and `sortOrder` over all items is unique and contiguous from zero. Delete, reorder, startup and restore all keep it so.

### 1.4 Evening Ritual (`lib/evening_ritual/`)

A nightly review: reflection entries of ten fixed types with optional detail, and one "thinking focus" slider per day (self to others, stored 0–10) kept as a reflection entry with `thinkingFocus` set. The Form tab has a week/month calendar; today can be edited, past days are read-only. On resume the calendar moves to today by the same rule as in Morning Ritual. An entry belongs to the day it was begun: an open form stays on that day until it is saved or cancelled, and then the page moves to today. Unsaved text is kept while another tool is open, and after a restore; the page then opens on the day it belongs to. Opening the page stores the middle of the slider for today, which alone does not count as data to back up. The List tab groups by date and can delete a day.

### 1.5 Gratitude (`lib/gratitude/`)

Entries with two required fields, "Gratitude towards" and "Grateful for". The Today tab holds the form and today's entries; the history is grouped by day. An entry can be edited and deleted only on the day it was made. Unsaved text is kept as in the 4th Step.

### 1.6 Agnosticism (`lib/agnosticism/`)

Pairs of a *barrier* and a *power*, with the *connected fear* that holds the barrier in place. A paper with up to five active pairs flips between the barrier side (with the fear under each barrier) and the power side, by button or a 40 px swipe. Active pairs are archived, never deleted; the Archive tab restores a pair when there is room, or deletes it for good. An empty connected fear means "not recorded yet" and is kept as it is.

### 1.7 Notifications (`lib/notifications/`)

Reminders, daily or on chosen weekdays, each with sound, vibration and an on/off switch, registered with the operating system through `flutter_local_notifications` in the device's time zone. Alarms are inexact, so a reminder may arrive some minutes late. The phone keeps its own schedule, so each start of the app and each finished restore makes it match the list: a reminder that is not in the list is cancelled, and the others are registered again without taking unread ones out of the shade. The same happens when the app comes back in another time zone. Reminders count in calendar days, so the hour holds when the clock changes. All seven weekdays are registered as one daily reminder. Vibration can be chosen on Android only; on iOS the device decides. A restore that rolls back does not touch the schedule.

### 1.8 The shell (`lib/main.dart`, `lib/app/`, `lib/shared/`)

Start-up, routing, the app switcher, Data Management (sign-in, backups, sync switch and status, the link to the privacy policy, and General Settings with the auto-load window), help, localization, and the backup engine.

The app has one name, **12 Steps App**, in [`appDisplayName`](../lib/shared/app_identity.dart); the Android label, `CFBundleDisplayName` and the window title are equal to it in both languages. In the stores it is "12 Steps App" in English and "12 Trins App" in Danish. No text the public can read names the fellowship. [`naming_rule_test.dart`](../test/naming_rule_test.dart) checks both.

**System bars.** `appBarTheme.systemOverlayStyle` is [`appSystemOverlayStyle`](../lib/shared/utils/system_ui.dart), whose three bar colours are null: Flutter calls an API that Android 15 deprecates for each colour that is set, and Material sets one when the theme does not. Android 15 draws edge to edge, so every `Scaffold` body has `SafeArea(top: false, …)`.

**Material.** Widgets come from the `material_ui` package. `flutter_modular` still builds the home page as a route of Flutter's own Material library, so [`appPageTransitions`](../lib/shared/utils/page_transitions.dart) says how it moves when a page opens over it.

**Components.** What looks or works alike is one widget, used by every tool [ADR-0012]:

| File in `lib/shared/widgets/` | What it is for |
| --- | --- |
| [`tool_page.dart`](../lib/shared/widgets/tool_page.dart) | the frame of a tool's home page: title, four actions, tabs, safe area |
| [`reading_text.dart`](../lib/shared/widgets/reading_text.dart) | a prayer or a reading, in full or as a note |
| [`empty_state.dart`](../lib/shared/widgets/empty_state.dart) | a page or list with nothing in it |
| [`app_dialogs.dart`](../lib/shared/widgets/app_dialogs.dart) | a question with two answers, a message, and the window that changes one thing |
| [`app_buttons.dart`](../lib/shared/widgets/app_buttons.dart) | every button with words on it, the round + of a page with a list, and the small round one beside a field |
| [`app_card.dart`](../lib/shared/widgets/app_card.dart) | the frame around one thing on a page |
| [`app_fields.dart`](../lib/shared/widgets/app_fields.dart) | a field to write in, a list to choose from, a switch |
| [`toggle_box.dart`](../lib/shared/widgets/toggle_box.dart) | a row of boxes that are on or off |
| [`notice.dart`](../lib/shared/widgets/notice.dart) | the short message at the bottom of the screen |
| [`status_box.dart`](../lib/shared/widgets/status_box.dart) | a note on the page, such as the state of the backup |
| [`labelled_text.dart`](../lib/shared/widgets/labelled_text.dart) | the title of a section, and a small heading, alone or above a value |
| [`fitted_text.dart`](../lib/shared/widgets/fitted_text.dart) | a text that gets smaller instead of being cut or broken within a word |
| [`row_buttons.dart`](../lib/shared/widgets/row_buttons.dart) | the pencil, the bin and the drag handle on a card |
| [`badges.dart`](../lib/shared/widgets/badges.dart) | the date on a history card, and a count |
| [`day_header.dart`](../lib/shared/widgets/day_header.dart) | the day a page is about, on top of it |
| [`day_card.dart`](../lib/shared/widgets/day_card.dart) | a day in the history of both rituals |
| [`show_more_link.dart`](../lib/shared/widgets/show_more_link.dart) | opens and closes the rest of a card |
| [`day_calendar.dart`](../lib/shared/widgets/day_calendar.dart) | the calendar of both rituals |

The colours for good, warning and bad, the edge of a page and the room below its last card are in [`app_theme.dart`](../lib/shared/utils/app_theme.dart).

## 2. Storage

### 2.1 Hive type ids

All 17 adapters are registered in `main.dart` before a box opens. A changed or reused id corrupts data on people's devices. The next free id is **17**.

| Id | Type | Area |
| --- | --- | --- |
| 0 | `InventoryEntry` | fourth_step |
| 1 | `IAmDefinition` | fourth_step |
| 2 | `AppEntry` (registered, never stored) | shared |
| 3 | `Person` | eighth_step |
| 4 | `ColumnType` | eighth_step |
| 5 | `ReflectionEntry` | evening_ritual |
| 6 | `ReflectionType` | evening_ritual |
| 7 | `GratitudeEntry` | gratitude |
| 8 | `BarrierPowerPair` | agnosticism |
| 9 | `RitualItemType` | morning_ritual |
| 10 | `RitualItem` | morning_ritual |
| 11 | `RitualItemStatus` | morning_ritual |
| 12 | `RitualItemRecord` | morning_ritual |
| 13 | `MorningRitualEntry` | morning_ritual |
| 14 | `InventoryCategory` | fourth_step |
| 15 | `NotificationScheduleType` | notifications |
| 16 | `AppNotification` | notifications |

`HiveField` numbers are fixed; a new field gets the next number and a decoder that accepts its absence. Enums are stored by position in Hive, and `ReflectionType`, `RitualItemType`, `RitualItemStatus` and `NotificationScheduleType` in JSON too, so a new value goes last. An unknown value reads as the first one.

### 2.2 Boxes

| Box | Holds | Opened by |
| --- | --- | --- |
| `entries` | `InventoryEntry` | `main.dart` |
| `i_am_definitions` | `IAmDefinition` | `main.dart` |
| `people_box` | `Person` | `main.dart` |
| `reflections_box` | `ReflectionEntry` | `main.dart` |
| `gratitude_box` | `GratitudeEntry` | `main.dart` |
| `agnosticism_pairs` | `BarrierPowerPair` | `main.dart` |
| `morning_ritual_items` | `RitualItem` | `main.dart` |
| `morning_ritual_entries` | `MorningRitualEntry` | `main.dart` |
| `notifications_box` | `AppNotification` | `main.dart` |
| `settings` | preferences, sync state, the ritual draft | `main.dart` |
| `windows_google_credentials` | desktop sign-in tokens | the desktop sign-in |

A data box that cannot be read is deleted and created empty, so the app starts; a backup brings the data back. `settings` has no such fallback: start-up stops when it is corrupt.

### 2.3 From a change to a backup

A service writes its box and calls `AllAppsDriveService.scheduleUploadFromBox()`. The call schedules a local backup, notes in `settings` that Drive lacks something (`unsentChanges`), and schedules an upload when sync is on and uploads are not blocked. Each waits 1000 ms, so quick edits become one backup. The note stays until Drive has the change, so a change made without a connection, signed out or with sync off is sent later: at the next change, when the app comes back or at the next start. A change made while an upload runs is sent by another one right after it.

## 3. Backup and restore

### 3.1 The file

[`SyncPayloadBuilder`](../lib/shared/services/sync_payload_builder.dart) builds the payload for Drive, local backups and JSON export alike. It reads every box unguarded, so a box it reads must be opened in `main.dart`.

| Key | Content |
| --- | --- |
| `product`, `version` | `twelve-steps`, `8.0` |
| `exportDate`, `lastModified` | UTC instants |
| `iAmDefinitions`, `entries` | 4th Step |
| `people` | 8th Step |
| `reflections` | Evening Ritual |
| `gratitude` | Gratitude |
| `agnosticism` | Agnosticism |
| `morningRitualItems`, `morningRitualEntries` | Morning Ritual |
| `notifications` | Reminders |
| `appSettings` | `morningRitualAutoLoadEnabled`, `morningRitualStartTime`, `morningRitualEndTime`, `fourthStepCompactViewEnabled`, optional `language` and `selectedAppId` |

Keys are only ever added. Restore also reads `gratitudeEntries` for `gratitude` and `agnosticismPapers` for `agnosticism`; neither is written. Files are UTF-8; reading falls back to Latin-1.

### 3.2 Dated backups

Every upload creates a new file in Drive's `appDataFolder`, named `twelve_steps_backup_YYYY-MM-DD_HH-MM-SS.json`. Mobile, desktop and local backups use the same name, because listing, clean-up and the conflict check read the date from it.

| Kept | Drive | Local |
| --- | --- | --- |
| Today | all | all |
| Previous 7 days | newest per day | newest per day |
| Previous 12 months | newest per month | none |

Clean-up runs after an upload, never while listing.

### 3.3 Which side is newer

`lastModified` in `settings` is the local clock; the `lastModified` inside the newest Drive backup is the remote one, read from the start of the file. [`compareSyncClocks`](../lib/shared/services/sync_clocks.dart) gives one verdict for both directions:

- **Remote newer:** uploads are blocked and [`AppWidget`](../lib/app/app_widget.dart) shows "Newer Data Available", at start-up, when the app comes back, or at the next change after a missing connection. [`showNewerDataPrompt`](../lib/shared/widgets/newer_data_prompt.dart) handles the answer; the back button is none. *Fetch* restores the newest backup and then frees uploads; if it fails, the person is told, uploads stay blocked, and the next start asks again. *Keep Local* makes this device's data the newest backup, and is not asked again. An upload the person starts in Data Management asks the same question first.
- **Local newer:** the data is marked as unsent, unless the app is empty. This also covers changes from a version without that mark, and a Drive that was emptied.

`lastModified` in `settings` is the newest data in Drive that this device has seen; it moves when an upload has reached Drive, when a backup from Drive is in place and when the person keeps this device's data. A local backup or a JSON file does not move it: the device may never have seen what else Drive holds. Drive is asked before the first upload after each opening of the app and after an upload that failed, and nothing is uploaded without its answer. An app without data uploads only when the person presses the upload button, so deleting the very last entry by hand is not sent. `uploadStartedAt` holds the time in an upload that was started, so a file that arrived without the app hearing of it is known as its own. The newest backup is the one Drive received last, whatever its name says.

`syncWithDrive()` runs after the first screen is shown, so a poor connection keeps nobody waiting. `resume()` does the same when the app comes back, and `flushPendingUpload()` when it leaves the foreground. [`SyncStatus`](../lib/shared/widgets/sync_status.dart) in Data Management shows whether sync is off or blocked and how the last upload went. Nothing overwrites local data without the person asking.

### 3.4 Local backups

[`LocalBackupService`](../lib/shared/services/local_backup_service.dart) writes the same payload to a `backups/` folder after every change, signed in or not. One backup is written at a time. On phones the folder is in the app's documents directory; on desktop in the application support directory, because the documents directory there is the person's own. Files an older desktop build left in `~/Documents/backups/` are moved once.

### 3.5 Restore points

[Data Management](../lib/shared/pages/data_management_tab.dart) is one page for phones and desktop. It lists Drive backups when signed in and local backups when not. A restore from there, a *Fetch*, and a JSON import first try to take a safety backup; "Clear All Data" does nothing when that fails. After the newest Drive backup is restored there is nothing to send. An older one becomes the newest backup, also when it was the latest until an upload the list did not show yet. A local one or a JSON file is sent like any change, after Drive has been asked.

### 3.6 Restore and import

[`BackupRestoreService`](../lib/shared/services/backup_restore_service.dart) is the only way data comes in. It checks the origin, then applies the file as one unit:

1. **Decode** every section. An unreadable record is skipped and counted in `RestoreCounts.skippedRecords`.
2. **Pre-flight.** Every target box is open and has a journal, or the restore is refused with nothing changed.
3. **Snapshot** every affected box, keys and values.
4. **Write.** Each section in the file replaces its box; a section the file lacks leaves its box alone. "I Am" definitions go before entries. Sort orders are repaired. If a write throws, every box is put back.

No upload runs during a restore: one under way ends first, and one asked for meanwhile waits. After success Drive's side is noted ([3.5](#35-restore-points)), the phone's reminders are made to match the list, and `DataRefreshService` rebuilds the screens, which keep what was being written on them; a failure to register reminders is not a failed restore. `RestoreResult.rollbackFailed` is the one outcome where data may be mixed; it points at the safety backup.

**Origin.** A native file is exactly `twelve-steps` / `8.0`, or has no `product` and at least one key only this app writes: `people`, `reflections`, `gratitude`, `gratitudeEntries`, `notifications` or `appSettings`. Anything else is refused before a safety backup or a write.

**Clear all.** `BackupRestoreService.clearAllData()` empties all nine data boxes, cancels the reminders, forgets a morning ritual in progress and drops the backups and uploads that were not sent, on this device only. Settings and the backups in Drive stay.

### 3.7 Emotional Sobriety

The sibling app shares five sections: `iAmDefinitions`, `entries`, `agnosticism` (there `agnosticismPairs`), `morningRitualItems` and `morningRitualEntries`. People move them as a JSON file; neither app can see the other's Drive folder. That app refuses a whole file for one unknown key, one instant without a zone, a gap in `sortOrder` or a second reading source. The shared rules:

- A field in a shared record is added in both apps in the same change.
- Instants are written in UTC and read tolerantly. The ritual `date` stays a local calendar day.
- `connectedFear` is always written; an empty one is kept.
- The reading ids and texts equal that app's catalogue. The asset is generated, never edited by hand.

An `emotional-sobriety` / `1.0` file is accepted only as a manual JSON import, with all five sections, after a dialog that names each dataset and its count. The five sections replace theirs here; everything else stays. More than five active pairs: the rest are archived. A second reading source: the item becomes an ordinary prayer. Then one new backup is made from the boxes under `product: twelve-steps`.

[`shared_json_parity_test.dart`](../test/shared_json_parity_test.dart) pins the record shapes, and `scripts/verify-cross-app-recovery.sh` proves both directions against the sibling checkout.

### 3.8 First sign-in

Signing in turns sync on. When that account's Drive holds data this device has not seen, the question of [3.3](#33-which-side-is-newer) comes; otherwise the device's data is sent. `syncAccount` in `settings` remembers the account, so another one is treated as new. A computer cannot tell accounts apart, and an installation updated while signed out has none remembered; both are asked once more when they sign in.

## 4. Google sign-in

The Drive scope is `drive.appdata`: the app sees only its own folder. Both kinds of sign-in are a [`DriveAccount`](../lib/shared/services/google_drive/drive_account.dart); [`DriveBackups`](../lib/shared/services/google_drive/drive_backups.dart) does the rest for both. A request that fails with an error [`drive_auth_errors.dart`](../lib/shared/services/google_drive/drive_auth_errors.dart) recognizes gets a new token and one more try. Each request ends after a minute.

### 4.1 Phones

[`MobileGoogleAuthService`](../lib/shared/services/google_drive/mobile_google_auth_service.dart) uses `google_sign_in` with `drive.appdata`, on Android also `email`. It is the only instance; the button and the silent sign-in share it. A person can sign in without the tick for Drive on Google's page: the app then asks once more, and without it nobody is signed in and the message names the box.

### 4.2 Desktop

Windows, macOS and Linux use [`WindowsGoogleAuthService`](../lib/shared/services/google_drive/windows_google_auth_service.dart). The app opens a server on a random port of `127.0.0.1`, sends the person to Google's consent page in the browser, receives the code there, exchanges it for tokens, stores them in `windows_google_credentials` and closes the server.

## 5. Localization

English and Danish. Every text is in [`localizations.dart`](../lib/shared/localizations.dart) and read with `t(context, 'key')`, which falls back to English and then to the key. Both maps have the same keys. [`LocaleProvider`](../lib/shared/services/locale_provider.dart) holds the choice; a restore brings the language of its backup. Keys start with their area: `agnosticism_`, `gratitude_`, `morning_ritual_`, `evening_ritual_`, `reflection_type_`, `eighth_step_`, `category_`, `notifications_`, `app_`, `help_`.

Dates go through [`date_formats.dart`](../lib/shared/utils/date_formats.dart), because `DateFormat` is English unless given a locale. The calendar of both rituals is [`DayCalendar`](../lib/shared/widgets/day_calendar.dart), which gives `TableCalendar` the language and draws its header. It shows a week; its button opens the month, and picking a day closes it. With too little height, as on a phone on its side, there is only the week. A text with a number puts the number after a label ("Entries: 1"), so it reads right at any count.

"12 Steps App" and "Just for Today" are names and are the same in both languages on every screen.

## 6. Start and routing

```
main.dart   Hive, 17 adapters, boxes, reminders, migrations, auto-load decision;
            after the first screen: silent sign-in, clock check, upload
 → AppWidget   MaterialApp, locale, resume hooks, "Newer Data Available"
 → AppRouter   the selected tool, rebuilt under ValueKey(appId)
 → a tool      change → its service → AllAppsDriveService
                 → local backup, and Drive when allowed
```

[`AppSwitcherService`](../lib/shared/services/app_switcher_service.dart) keeps the selected tool in `settings` under `selected_app_id`; an unknown id opens the 4th Step. The ids are in `AvailableApps` ([`app_entry.dart`](../lib/shared/models/app_entry.dart)).

## 7. What the app leaves out

No server and no Firebase, no Drive scope beyond `drive.appdata`, no web build, no `MANAGE_EXTERNAL_STORAGE`, no exact alarms for reminders, no billing, no automatic merge between devices, no languages beyond English and Danish. The records in [section 10](#10-decisions) say why.

## 8. Layers

| Layer | Location | Owns | May call |
| --- | --- | --- | --- |
| Start-up | `lib/main.dart`, `lib/app/` | adapters, boxes, migrations, start-up sync, routing | everything below |
| Pages | `lib/<area>/pages/`, `lib/shared/pages/` | widgets, dialogs, what is on screen | the area's services, shared services |
| Area services | `lib/<area>/services/` | every write to the area's boxes, `lastModified`, order, the upload trigger | own boxes and models, shared services |
| Shared services | `lib/shared/services/` | sync, backup, restore, settings, locale, help | models, boxes, Drive; restore also calls the area services that repair order and register reminders |
| Drive | `lib/shared/services/google_drive/` | transport and sign-in per platform | the network and the platform |

- A page reads boxes and never writes one. Data Management goes through the shared services.
- One area never calls another area's service; what two areas need lives in `lib/shared/`.
- Drive is reached through `AllAppsDriveService` only.

## 9. Adding a tool

1. An id in `AvailableApps` and its `getAll()`, and a case in `AppRouter`.
2. `lib/<area>/` with models, services, pages built from the shared components on a `ToolPage`, an `AGENTS.md` and its `CLAUDE.md` relay.
3. Type ids from the next free one, the adapters and the box in `main.dart` with the recovery fallback, and the box in `test/support/hive_test_harness.dart`.
4. A new key in `SyncPayloadBuilder`, and in `BackupRestoreService` the import plus the box in `_sectionBoxNames` and `_journalFor`.
5. Every change through the service to `scheduleUploadFromBox`.
6. English and Danish texts, a case in `AppHelpService`, and this document.

## 10. Decisions

| Record | Decision |
| --- | --- |
| [ADR-0001](decisions/ADR-0001-no-backend.md) | No backend; one backup file in the person's own Drive |
| [ADR-0002](decisions/ADR-0002-restore-asks-upload-does-not.md) | A restore asks first, an upload does not |
| [ADR-0003](decisions/ADR-0003-one-way-out-one-way-in.md) | One export path, one all-or-nothing import path |
| [ADR-0004](decisions/ADR-0004-dated-backups.md) | Dated backups with a retention, mirrored on the device |
| [ADR-0005](decisions/ADR-0005-unreadable-box-is-recreated.md) | An unreadable box is recreated empty |
| [ADR-0006](decisions/ADR-0006-shared-data-with-emotional-sobriety.md) | Five sections shared with Emotional Sobriety, proven both ways before a release |
| [ADR-0007](decisions/ADR-0007-loopback-sign-in-on-desktop.md) | Loopback sign-in on desktop, no web build |
| [ADR-0008](decisions/ADR-0008-inexact-reminders.md) | Reminders are inexact |
| [ADR-0009](decisions/ADR-0009-one-name-and-no-fellowship.md) | One app name, a Danish one in the stores, and the fellowship is never named |
| [ADR-0010](decisions/ADR-0010-play-production-is-a-promotion.md) | Play production is a promotion of an uploaded build |
| [ADR-0011](decisions/ADR-0011-ritual-timer-on-a-locked-phone.md) | The phone rings the ritual timer when the app is away |
| [ADR-0012](decisions/ADR-0012-one-component-per-kind.md) | One component per kind, used by every screen |

Smaller decisions of the owner are in [owner-orders.md](decisions/owner-orders.md).
