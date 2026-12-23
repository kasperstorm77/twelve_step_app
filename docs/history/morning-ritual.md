# History: Morning Ritual

## Rules

#### Running a ritual
- DO: draw only a missing reading. Resume, previous and start over must show the day's own.
- DO: draw after the first frame. `initState` cannot read the language from the context.
- DO NOT: stop the alarm after a fixed time. It cut the sound off; the sound is finite and stops by itself or when the person goes on.
- DO: let only the alarm choice use the alarm stream. The quiet sounds would play at full alarm volume.

#### The day
- DO: move the calendar on resume only when the page chose the day itself and no ritual runs. A new date resets the runner, and a day the person picked is theirs.

#### The test "start over keeps the day's reading"
- DO NOT: tap the button again while waiting. The dialog closes on a tap beside it, and the second tap lands there.
- DO NOT: only wait longer. Forty rounds (about 6 s) failed as often, so time is not the cause.
- DO NOT: move the tap out of `runAsync`. The suite then hangs on the Hive write.

## Done, newest first

2026-08-27 | day rollover | The page follows the clock onto a new day when the app comes back | 53c2ad8
2026-08-09 | Just for Today | The item editor offers Timer, Prayer and Just for Today side by side | 5a2fcaf
2026-08-07 | sounds | The chosen sound is the one that plays; the default window is 05:00 to 09:00 everywhere; the reading catalogue is generated | 458a2cb
2026-08-06 | reading | A prayer can draw one of ten Just for Today readings, kept for the day and stored with the record | 41cde38
2026-06-28 | alarm | The timer's sound plays to its end | 89b47ee
2026-06-06 | draft | A ritual in progress survives leaving the page and a restart | 2fec127
