# History: the other tools

## Rules

#### Reminders
- DO: keep a channel for each choice of sound and vibration. Android fixes both when it makes the channel.
- DO NOT: cancel reminders before registering them again at start. It takes unread ones out of the shade.
- DO NOT: trust Android's pending list. It is the plugin's own and outlives alarms that a force stop removed.
- DO: count in calendar days. A day of 24 hours moves the reminder by an hour when the clock changes.
- DO: compare the phone's schedule with the list, not only add to it. Reminders that a restore had replaced kept ringing and could not be seen or deleted.
- DO: guard `cancel()`. After a reinstall the plugin's stored list is stale and the call throws.
- DO: remember that a channel from an older version keeps the vibration it was made with. On an updated phone "Vibrate" may do nothing until the person changes it in Android's settings; making a new channel would undo a choice made there.

#### Forms
- DO: hand a draft over in `deactivate`. After a restore the new page's `initState` runs before the old page's `dispose`, and the text was lost.
- DO: hand over `null` there when nothing is unsaved. A page that another one covers is also deactivated, then put back; its old copy came up again after the text was saved.
- DO: remember an entry by its id. Hive's own numbers go to other entries in a restore, and an edit was saved over the wrong one.
- DO NOT: take an entry that is missing from its box for deleted. A restore empties the box for a moment, and the unsaved change went with it.
- DO: let a dialog or a page on top of a tool find its record by its id when it saves. It stays open over a restore, and an "I Am" was written over another one.

#### 8th Step
- DO NOT: bring back a second list of people beside the board. It was unreachable code.

#### App switcher
- DO: let the pages listen to `selectedAppNotifier`. Callbacks per tool were replaced by it.

## Done, newest first

2026-12-26 | finished-text-came-back | Text that was saved or cancelled no longer stands in the form again after a restore or another tool; in the 4th Step, Evening Ritual and Gratitude. Found in the round of 2.4.3 on the iPhone | -
2026-12-24 | skipped-hour-reminder | A reminder in the hour the clock skips has its own hour again the day after; `flutter_local_notifications` 22.3.3 corrects it. Its own rule, run on 2027-03-28: 18.0.1 stays at 03:30, 22.3.3 goes back to 02:30. On the Samsung a reminder set in 2.4.1 rang after the update, before the app was opened; on the iPhone one rang on time | -
2026-12-23 | evening-test-flake | The tests of the Evening Ritual and of both calendars hold on a busy machine: a step draws the page on the real clock, waits for its writes, and lets a message that ended run its last callback | -
2026-12-23 | evening-past-midnight | An Evening Ritual entry stays open over midnight and is saved on the day it was begun; then the page moves to today | -
2026-12-23 | evening-drafts-kept | Unsaved text in Evening Ritual survives another tool, the List tab, a look at another day, midnight and a restore; the pencils wait while something is typed | -
2026-12-23 | evening-delete-while-editing | Deleting the entry being changed closes the form; the question before a day is deleted counts the reflections and not the slider | -
2026-12-23 | reminder-vibration | Vibration can be switched off per reminder on Android; the switch is not shown on iOS, where the device decides | -
2026-12-23 | reminder-clock-change | A reminder keeps its hour when the clock changes and when the phone is in another time zone | -
2026-12-23 | reminder-unread-stays | Opening the app no longer takes unread reminders away | -
2026-12-23 | reminder-every-day | All seven weekdays count as one reminder, because iOS keeps no more than 64 | -
2026-12-23 | edit-after-restore | An edit is saved to its own entry or, when that is gone, as a new one; in the 4th Step and Gratitude | -
2026-12-23 | drafts-kept | Unsaved text in the 4th Step and Gratitude survives a switch of tool and a restore, not "Clear all"; opening another entry asks first | -
2026-12-23 | open-over-restore | A restore behind an open "I Am" dialog or pair form no longer changes another "I Am" or loses the pair; a pair without room goes to the archive | -
2026-12-23 | gratitude-earlier-day | A gratitude edit finished on a later day is saved as a new entry; yesterday's stays as it was | -
2026-12-23 | delete-while-editing | Deleting the entry in the form empties the form, in the 4th Step and Gratitude; changed text stays in Gratitude | -
2026-12-23 | i-am-by-id | The X in the 4th Step form removes the "I Am" it stands beside, and ids of deleted ones are dropped | -
2026-12-23 | csv-formulas | The CSV has the order of the list and does not let a spreadsheet run a text as a formula | -
2026-12-23 | empty-entry | The 4th Step no longer saves an entry without a word | -
2026-12-23 | gratitude-add | Gratitude's Add waits for both texts; it did nothing, without a word, when one was missing | -
2026-12-23 | reminder-channel-names | The reminder channels in Android's settings are named in the app's language | -
2026-12-23 | board-drop | An 8th Step card lands where it is dropped, and "amends done" is kept when a person is added | -
2026-12-23 | gratitude-landscape | Gratitude's Today fits a phone on its side and moves on to the new day | -
2026-12-23 | gratitude-first-records | Records from the very first builds of Gratitude, without "Grateful for", are read instead of emptying the box | -
2026-12-23 | reorder-coverage | Agnosticism's archive, restore, delete and limit of five are tested on the real box; the drag tests hold the 4th Step | -
2026-12-23 | evening-day-rollover | Evening Ritual moves on to today when the app comes back, unless a day was picked or an entry is being written; a day opened from History shows its week in the calendar | -
2026-12-23 | filtered-reorder | Dragging an entry in a filtered 4th Step list moves that entry; the hidden ones keep their order | -
2026-12-23 | restore-keeps-old-reminders | After a restore, and at each start, the phone rings only the reminders in the list; a restore that rolls back leaves the schedule alone; tried on a Samsung and an iPhone | -
2026-08-07 | 8th Step | The unreachable list was removed and the dialog got its own file | 458a2cb
2026-01-18 | 4th Step | The CSV export opens correctly in a Danish Excel: semicolons and a byte order mark | c1e15fe
2025-12-27 | reminders | Reminders with their own sound and vibration, part of the backup | 4a0755b, b4dcbfc, 64bb184
2025-12-18 | 4th Step | An entry can carry several "I Am" definitions, and entries can be filtered | 676d16e, 8004c38
