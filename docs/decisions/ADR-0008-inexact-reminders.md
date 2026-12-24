# ADR-0008 — Reminders are inexact

**Status.** Accepted.

**Context.** Exact alarms on Android need a permission that Play asks the developer to justify, and the app is no alarm clock.

**Decision.** Reminders use `inexactAllowWhileIdle`, also when the person allows exact alarms for the ritual timer [ADR-0011].

**Consequences.** A reminder can be some minutes late, and the help text says so.
