# History: the other tools

## Rules

#### Reminders
- DO: keep a channel for reminders with sound and one without. Android fixes a channel's sound when it is made.
- DO: compare the phone's schedule with the list, not only add to it. Reminders that a restore had replaced kept ringing and could not be seen or deleted.
- DO: guard `cancel()`. After a reinstall the plugin's stored list is stale and the call throws.

#### 8th Step
- DO NOT: bring back a second list of people beside the board. It was unreachable code.

#### App switcher
- DO: let the pages listen to `selectedAppNotifier`. Callbacks per tool were replaced by it.

## Done, newest first

2026-12-23 | reorder-coverage | Agnosticism's archive, restore, delete and limit of five are tested on the real box; the drag tests hold the 4th Step | -
2026-12-23 | evening-day-rollover | Evening Ritual moves on to today when the app comes back, unless a day was picked or an entry is being written; a day opened from History shows its week in the calendar | -
2026-12-23 | filtered-reorder | Dragging an entry in a filtered 4th Step list moves that entry; the hidden ones keep their order | -
2026-12-23 | restore-keeps-old-reminders | After a restore, and at each start, the phone rings only the reminders in the list; a restore that rolls back leaves the schedule alone; tried on a Samsung and an iPhone | -
2026-08-07 | 8th Step | The unreachable list was removed and the dialog got its own file | 458a2cb
2026-01-18 | 4th Step | The CSV export opens correctly in a Danish Excel: semicolons and a byte order mark | c1e15fe
2025-12-27 | reminders | Reminders with their own sound and vibration, part of the backup | 4a0755b, b4dcbfc, 64bb184
2025-12-18 | 4th Step | An entry can carry several "I Am" definitions, and entries can be filtered | 676d16e, 8004c38
