# Notifications (reminders) — area rules

Scheduled local reminders (`AppNotification`), daily or on chosen
weekdays, registered with the OS via `flutter_local_notifications`. See
[architecture.md §1.7](../../docs/architecture.md).

## Frozen
- **Type IDs:** `NotificationScheduleType`=15, `AppNotification`=16. Box: `notifications_box`,
  keyed by `id` (UUID) — **not** `notificationId`.
- **`AppNotification` `HiveField` 0–11;** `vibrateEnabled`=10,
  `soundEnabled`=11 default true on read. In JSON, `scheduleType`
  serializes as its `.index`.
- **JSON key:** `notifications` — **no legacy alias**.

## Rules
- **Four Android channels, one for each choice of sound and vibration, never
  renamed or merged:** `daily_notifications_sound` and
  `daily_notifications_silent`, with `_novibrate` after them when vibration is
  off. Android fixes both when it makes the channel. One that an older version
  made for a reminder without vibration keeps that; only the person can change
  it, in Android's settings. iOS lets no app choose vibration, so the editor
  hides the switch there.
- **`cancel()` clears the base id plus all 7 derived weekday ids**
  (`(base & 0x7FFFFFF8) + weekday`) and stays try/catch-wrapped (survives
  a stale plugin cache after reinstall). All seven weekdays are scheduled as
  one daily reminder under the base id: iOS keeps 64 in all.
- **Count in calendar days, never `Duration(days: 1)`:** both platforms repeat
  from the hour they are given, so an hour lost at the change of the clock
  stays lost.
- **`rescheduleAll()` registers every reminder again and cancels only what is
  not in the list.** Cancelling first takes unread reminders out of the shade;
  skipping what is pending leaves alarms lost to a force stop unrepaired,
  because on Android the pending list is the plugin's own.
- **On resume `followDeviceTimeZone()`** registers all again when the device's
  time zone changed.
- **Alarms are inexact by design** (`inexactAllowWhileIdle`) — the app
  isn't an alarm clock. `SCHEDULE_EXACT_ALARM` is in the manifest for the
  ritual timer alone [ADR-0011]; never use it for reminders.
- **Plugin id -1 is the ritual timer's alarm on iOS** (`setTimerAlarm`). Reminders
  have ids from 0 up. `_cancelUnlisted` leaves it, and the start of the app
  removes it, because a timer ends with the app that ran it.
- **Restore must call `rescheduleAll()` after the data is committed,**
  never inside the part that can roll back. It registers the list and
  cancels every reminder the OS holds that is not in it.
- `generateNotificationId()` must stay collision-free against the box.

`AppHelpService` has a `notifications` case (purpose / creating a reminder /
about the timing, EN + DA). Keep the timing section honest: alarms are
inexact by design, so it must not promise to-the-minute delivery.
