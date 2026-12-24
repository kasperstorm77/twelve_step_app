# ADR-0011 — The phone rings the ritual timer when the app is away

**Status.** Accepted.

**Context.** An app on a locked phone is asleep and cannot ring. Android lets an app ring to the minute only with a permission: `USE_EXACT_ALARM`, which Play keeps for alarm clocks, or `SCHEDULE_EXACT_ALARM`, which the person turns on.

**Decision.** While a timer counts and the app is away, its end is with the phone. Android rings it with a receiver of our own, `TimerAlarm.kt`, an iPhone with a one-time notification. A notification will not do on Android: a phone on silent keeps its sound back, also when the channel uses the alarm sound, while the timer in the open app is heard. The alarm ends after half a minute, in the app too, because many alarm sounds repeat without end. The manifest asks for `SCHEDULE_EXACT_ALARM` and removes `USE_EXACT_ALARM`. The app asks for it once, when a ritual with a timer starts. Reminders do not use it [ADR-0008].

**Consequences.** Without the permission Android may ring some minutes late, unless the app still runs and has the phone ring at once; the help text says so. Without notifications Android rings and shows nothing, and an iPhone rings when the app is opened. Swiping the message away or opening the app stops the sound on Android. An iPhone rings with its notification sound, whatever sound was chosen, and follows its silent mode and Focus. There a timer without sound is not left with the phone: iOS does not vibrate for a silent notification.
