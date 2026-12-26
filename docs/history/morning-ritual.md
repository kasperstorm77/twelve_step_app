# History: Morning Ritual

## Rules

#### Running a ritual
- DO: draw only a missing reading. Resume, previous and start over must show the day's own.
- DO: draw after the first frame. `initState` cannot read the language from the context.
- DO: end the alarm after half a minute, never sooner. An early stop cut the sound off, and without one the Samsung's alarm sound went on for more than a minute.
- DO NOT: ring a timer on Android with a notification's sound. A phone on silent keeps it back, also on a channel with the alarm sound.
- DO NOT: stop the Android alarm with a delete intent. The broadcast waits until the one that rings is finished, so the ringing one looks whether its message is still shown.
- DO: let only the alarm choice use the alarm stream. The quiet sounds would play at full alarm volume.
- DO: read the time left from the clock. Ticks stop while the phone sleeps, and the timer ran late.
- DO: know a step by its item id. By position, a step moved or deleted in Settings made the ritual repeat or skip one.
- DO: send every way out of a running timer through one function. Skip and Previous left the screen awake.

#### The text of a prayer
- DO: join pasted line breaks when the text is drawn (`joinWrappedLines`), never in the box. The stored text is the person's own and is shared with the other app.
- DO NOT: centre a prayer or a reading. The lines start in a new place each time.

#### The day
- DO: move the calendar on resume only when the page chose the day itself and no ritual runs. A new date resets the runner, and a day the person picked is theirs.

#### Tests that press a button of the runner
- DO: run the button's `onPressed` inside `runAsync`, after checking that the button is in reach. A tap needs the test's clock and the Hive write the real one.
- DO NOT: await what `onPressed` returns. "Start Over" waits for its dialog, so the test hangs.
- DO NOT: write to a box in a test of `ritual_calendar_test.dart` when the page can be driven without. One such test made the file hang while closing the boxes; alone it passed.
- DO NOT: tap the button again while waiting. The dialog closes on a tap beside it, and the second tap lands there.
- DO NOT: only wait longer. Forty rounds (about 6 s) failed as often, so time is not the cause.
- DO NOT: move the tap out of `runAsync`. The suite then hangs on the Hive write.

## Done, newest first

2026-12-26 | desktop-chime | A timer on a computer ends with a six-second chime of our own in place of the system alert; heard to its end in the sandboxed Mac app, not tried on Windows and Linux | -
2026-12-25 | prayer-alignment | A prayer and a reading start at the left and fill the lines; breaks from a pasted column no longer leave single words on a line | -
2026-12-24 | timer-while-suspended | The phone rings a ritual timer that ends while the app is away [ADR-0011], and every alarm ends after half a minute. Samsung: on time with the screen off, on silent, with the app stopped and without the permission; a swipe or opening the app stops it. iPhone: the message on time with the app away, none after Stop; it stood on silent, so its sound was not heard | -
2026-12-23 | timer-by-clock | The timer follows the clock, also when that is set back and behind History, Settings and other apps; one that ended meanwhile rings when the app is back | -
2026-12-23 | stop-and-pause | Stop puts back the full time and Pause keeps it; Start is off at 00:00 | -
2026-12-23 | ritual-past-midnight | A ritual is saved on the day it was started; an unfinished one from an earlier day is dropped when the app comes back after an hour or more, not after a look at a message | -
2026-12-23 | steps-changed-meanwhile | Moving or deleting steps during a ritual repeats and skips none | -
2026-12-23 | screen-left-awake | Skip, Previous and closing the page let the screen sleep and end the vibration | -
2026-12-23 | default-sound-saved | Choosing the default sound, or none, is saved | -
2026-12-23 | calendar-comes-back | The calendar shows whenever no ritual runs, and deleting the last day in History says that it is empty | -
2026-12-23 | clear-all-ends-ritual | "Clear All Data" also forgets a ritual in progress | -
2026-12-23 | completed-day-reading | A finished day shows the reading in full on its own card, also when the step was skipped | -
2026-12-23 | question-after-close | Answering "Start Over" or finishing a timer early after the page closed no longer gives an error | -
2026-12-23 | finish-after-close | Leaving while a finished ritual is saved no longer gives an error, and the page still learns that it ended | -
2026-12-23 | runner-test-flake | The runner's tests run the button's own action instead of a tap; tests that save wait for the boxes and not for a fixed time; twenty full runs in a row were green | -
2026-08-27 | day rollover | The page follows the clock onto a new day when the app comes back | 53c2ad8
2026-08-09 | Just for Today | The item editor offers Timer, Prayer and Just for Today side by side | 5a2fcaf
2026-08-07 | sounds | The chosen sound is the one that plays; the default window is 05:00 to 09:00 everywhere; the reading catalogue is generated | 458a2cb
2026-08-06 | reading | A prayer can draw one of ten Just for Today readings, kept for the day and stored with the record | 41cde38
2026-06-28 | alarm | The timer's sound plays to its end | 89b47ee
2026-06-06 | draft | A ritual in progress survives leaving the page and a restart | 2fec127
