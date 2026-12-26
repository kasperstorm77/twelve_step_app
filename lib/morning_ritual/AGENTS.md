# Morning Ritual — area rules

A daily ritual runner: ordered `RitualItem` definitions (timer / prayer)
executed in the Today tab with countdown, wake-lock, and alarm; finished
days saved as `MorningRitualEntry`. See
[architecture.md §1.3](../../docs/architecture.md).

## Frozen
- **Type IDs:** `RitualItemType`=9, `RitualItem`=10,
  `RitualItemStatus`=11, `RitualItemRecord`=12, `MorningRitualEntry`=13.
  Boxes: `morning_ritual_items`, `morning_ritual_entries`.
- **Enum ordinal order:** timer=0/prayer=1; completed=0/skipped=1/missed=2.
  Append only.
- **`RitualItem` later fields are additive:** `lastModified`=7,
  `vibrateEnabled`=8, `soundEnabled`=9, `soundId`=10, and nullable
  `randomizerSourceId`=11. Never renumber; add new fields at index 12+.
- **`RitualItemRecord` portable snapshots are append-only:** nullable
  `selectedContentId`=5 and nullable `selectedContentText`=6. The two values
  must both be present or both be absent. Never renumber; add at index 7+.
- **JSON keys:** `morningRitualItems`, `morningRitualEntries` (no alias);
  auto-load window in `appSettings.morningRitualAutoLoadEnabled` /
  `morningRitualStartTime` / `morningRitualEndTime` (`HH:MM:SS`).

## Rules
- **The in-progress draft is device-local and NOT synced.** It lives in
  the `settings` box under `morning_ritual_progress`; only finished
  `MorningRitualEntry` records sync. `_resetRitual` must not clear the
  draft: finishing does, and a ritual with no items left. `loadProgress`
  discards a previous day's draft. [test/morning_ritual_progress_test.dart](../../test/morning_ritual_progress_test.dart)
  guards this — keep it green.
- **A ritual belongs to the day it was started on** and is saved there, also
  when it is finished after midnight. When the app comes back on a new day after
  an hour or more and no timer runs, `dropRitualOfEarlierDay` ends it without
  ringing. A look at the notifications or a message does not.
- **Steps are known by item id, never by position:** Settings can move and
  delete them in the middle of a ritual. The next step is the first item
  without a record. The Today tab takes changes over when the person returns to
  it, not while the box changes: a restore empties the box for a moment.
- **The Today tab stays alive behind the other tabs,** or a look at History
  would end the timer. It tells the page after every change of day whether a
  ritual runs; the page hides the calendar by that.
- **Auto-load fires at most once per calendar day** (`morning_ritual_last_forced_date`).
  Window is inclusive of start, exclusive of end. It runs in two places
  (main.dart after Drive sync, and `AppWidget` on resume) — keep both.
- **The calendar selection follows the clock on resume.** `MorningRitualHome`
  seeds `_selectedDay` from `DateTime.now()` once and lives for the app's
  lifetime, so on `AppLifecycleState.resumed` it runs
  `lib/shared/utils/selected_day_rollover.dart`, as Evening Ritual does: move to today only if the selection
  is still the auto-set one (never a day the user picked; today picked by hand
  counts as auto-set) and no ritual is running.
  [test/selected_day_rollover_test.dart](../../test/selected_day_rollover_test.dart)
  guards the rule.
- **Early-completing a running timer records `skipped`**, not
  `completed`. Wake-lock is held **only** while a timer actively counts: every
  way out of a running timer goes through `_releaseTimer`.
- **The time left comes from the clock** (`_timerEnd`), not from counted ticks:
  they stop while the phone sleeps. Stop puts back the full time, Pause keeps it.
- **While the app is hidden, the phone rings** (`services/timer_alarm.dart`,
  `_handedOver`). The ticks may go on, but must not ring too. On resume
  `_takeBack` rings only what the phone did not. On Android the ring is
  `TimerAlarm.kt`, not a notification sound, which a phone on silent keeps
  back. `_readClock` ends a timer with `_stopCounting`, not `_releaseTimer`,
  which would take the alarm away just before it rings.
- **The timer-end alarm ends after 30 seconds** (`_alarmEnd`, `LONGEST`):
  `looping: false` does not end the many alarm sounds that repeat by
  themselves. Never cut it shorter. Before that `_stopAlarm()` silences it and
  the vibration when the user advances (complete/skip/previous/start over) or
  leaves the page (`dispose`).
- **`soundId` selects the sound**, resolved by `services/alarm_sound.dart`
  (default / notification / alarm / ringtone). Only the alarm choice passes
  `asAlarm: true` — routing the quiet options through the alarm stream would
  play them at full alarm volume. An unknown id falls back to the alarm, never
  to silence.
- **Randomized readings ("Just for Today").** A prayer may name a reading
  source in `randomizerSourceId`; options come from
  `assets/content/morning_randomizer_v1.json` (**data, not Dart literals**),
  whose ten option IDs and `en`/`da` text are generated from Emotional
  Sobriety's Workshop catalog and are a cross-app contract. Regenerate that
  file from theirs; never retype it. One option is drawn when the ritual
  starts, held in the draft under `randomizerSelections`, and snapshotted into
  the record. **Resume, previous and start over must not redraw** — only a
  *missing* draw is made. A source ID must be non-blank and `prayer`-only;
  changing such a definition to `timer` clears it. An unknown source ID is
  preserved and falls back to `prayerText`.
- **The editor's third kind is presentation-only.** Show Timer, Prayer and
  `Just for Today`, but persist the last one as `prayer=1` plus
  `randomizerSourceId: just_for_today`. Never add it to `RitualItemType`.
- **Two definition-set invariants the other app enforces on the whole file:**
  at most **one** `randomizerSourceId` item, and `sortOrder` unique and
  **contiguous from zero** across *all* definitions. A gap makes Emotional
  Sobriety refuse the entire backup, not just Morning. Delete compacts,
  reorder numbers inactive items after active ones, and
  `migrateSortOrders()` repairs on-disk sets at startup and after restore —
  keep all three.
- History re-resolves a known option ID into the current language and
  otherwise shows the stored snapshot. The snapshot wins: it is what the
  person actually read and may have come from the other app.
- `ritualItemsBox`/`entriesBox` resolve per call and are **not** cached in
  statics — a cached handle goes stale after main.dart's
  delete-and-recreate corruption recovery.

- `flutter_ringtone_player` supports Android and iOS only. On a computer
  `DesktopAlarm` plays `assets/sounds/timer.wav` (made by
  `tool/make_timer_sound.dart`) with what the system comes with, and the item
  editor says that the choice is for phones and tablets.

## Testing these screens
Every step of the runner writes to Hive, so a plain `tester.tap` hangs the
test. The `tests` skill has the way around it. The timer's own buttons write
nothing: press them on the fake clock, or its ticks need real seconds
([test/morning_ritual_home_test.dart](../../test/morning_ritual_home_test.dart)).
