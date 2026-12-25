# Shared backbone — area rules

The cross-cutting infrastructure every tool depends on: Drive/local
backup, restore, app switching, settings, localization, help. See
[architecture.md §3–§6](../../docs/architecture.md).

## Single sources of truth — don't fork them
- **Export:** [`sync_payload_builder.dart`](services/sync_payload_builder.dart)
  (`productId 'twelve-steps'`, `schemaVersion '8.0'`) is the only place the
  payload is built. It
  reads **every** box unguarded — keep its box list in sync with
  `main.dart`'s open set.
- **Clear all:** `BackupRestoreService.clearAllData()` is the only one, on
  every platform. A new data box is cleared there too.
- **Import/restore:** [`backup_restore_service.dart`](services/backup_restore_service.dart)
  is the only restore path. Validates permissively, takes a safety
  backup, then applies **atomically**: decode every section → pre-flight
  (every target box open, else `RestorePreflightException` before the first
  `clear()`) → snapshot each affected box → clear+rewrite each box
  **present in the payload** → **roll every box back automatically if any
  write throws**. Imports I Am defs **before** entries, runs
  `migrateOrderValues` + `migrateSortOrders` + `rescheduleAll` (wrapped,
  non-fatal), fires `DataRefreshService`. Unreadable records are skipped
  and counted in `RestoreCounts.skippedRecords`, never fatal.
  `RestoreResult.rollbackFailed` is the one outcome where data may be
  mixed — surface it distinctly. Don't add a write outside the journalled
  phase; put a new box in `_sectionBoxNames` **and** `_journalFor`.

## Before a store release
**Run `bash scripts/verify-cross-app-recovery.sh` — it must exit 0** ([ADR-0006](../../docs/decisions/ADR-0006-shared-data-with-emotional-sobriety.md)). Fixtures on both sides are not enough; it builds a live
payload from `SyncPayloadBuilder` and runs it through Emotional Sobriety's own
`BackupValidator`. Any change in this folder to export, restore, or a shared
model is exactly what it exists to catch.

## Importing another product's backup
- New files must carry exact origin and schema markers. Current native is
  `twelve-steps` `8.0`; `emotional-sobriety` `1.0` is the only compatibility
  origin. A product-less file is legacy native only when it contains a
  Twelve Steps-only fingerprint; shared-only product-less JSON is ambiguous
  and must fail closed.
- Compatibility is accepted **only** with
  `RestoreIntent.manualJsonImport`, behind `confirmForeignImport` naming every
  dataset and count, and with a canonical-backup scheduler. Drive, local, and
  startup restore paths keep `RestoreIntent.nativeRestore`.
- Sections the other product lacks stay **absent** from the translated
  payload, not empty, so importing it keeps this device's gratitude,
  amends, reflections and reminders.
- After the five shared sections commit, schedule through
  `AllAppsDriveService.scheduleUploadFromBox()` so the next backup is rebuilt
  from Hive with `product: twelve-steps` plus all retained native sections.
- Normalize, don't reject: pairs beyond the five-active cap are
  **archived**, a second randomized reading loses only its source ID.

## Components (`widgets/`)
- **One component per kind** [ADR-0012]; the list is in
  [architecture.md](../../docs/architecture.md). Extend one here instead of
  building a second in a page.
- **`askToConfirm` returns null when nobody answered.** Test for `== true`, and
  take the messenger and texts before the question.
- **A button is pale; a fill means something:** `AppButton(color:)` takes only
  `goodColor`, `warnColor` or `badColor`. The button that saves says "Save".
- **Colours and edges come from `utils/app_theme.dart`:** `goodColor`,
  `warnColor`, `badColor`, `pagePadding`, `belowAddButton`.
- **`ReadingText` changes only what is drawn,** never the stored text.

## Drive / sync rules
- **`AllAppsDriveService` is the only way to Drive**, `DriveBackups` the only
  code that talks to it, and `MobileGoogleAuthService` the app's only
  `GoogleSignIn`. Scope is `drive.appdata` only.
- **Backups are UTF-8** (`utf8.encode`); keep the `decodeBackupBytes`
  Latin-1 fallback. Never `String.codeUnits`.
- **Never auto-overwrite local data.** Newer data in Drive blocks uploads, and
  the person answers `showNewerDataPrompt`.
- **Never upload without an answer from Drive.** `checkDrive()` throws when it
  could not ask; do not turn that into "nothing newer".
- **A failure is thrown, never an empty list or a false.** Taking one for "there
  is nothing" has lost uploads and hidden errors.
- `unsentChanges` is the only record of what Drive lacks. It is cleared by an
  upload that reached Drive, a fetch and "Clear all", nothing else.
- `lastModified` moves only when Drive has the data, a backup from Drive is in
  place or the person chose this device's data. A file or a local backup proves
  nothing about Drive.
  `sync_clocks.dart` holds the only comparison of the two times.
- **A restore says where its data was** (`RestoredFrom`), and
  `restoreFromPayload` tells Drive's side itself, while uploads wait.
- `scheduleUploadFromBox` waits 1000 ms and always schedules a local backup
  too, also when signed out. Names and retention are in `backup_file.dart`, for
  Drive and the device alike.

## Gotchas
- `AppEntry` (typeId 2) has a registered adapter but is **never** boxed;
  the selected app is a plain `String` under `selected_app_id`.
- Only `en` + `da` are populated in
  [localizations.dart](localizations.dart); `t()` falls back en → key. The
  two maps must define the **same key set** —
  `test/localized_dates_test.dart` fails on any key present in one only.
- **Dates don't go through `t()`.** Use
  [utils/date_formats.dart](utils/date_formats.dart), which passes the active
  locale to `intl`; a bare `DateFormat.yMMMMd()` renders English inside the
  Danish UI.
- `desktop_oauth_config.dart` holds an OAuth client **secret** — treat
  as sensitive. It is git-ignored and only the `.template` is tracked;
  neither the client id nor the secret goes into Git.
