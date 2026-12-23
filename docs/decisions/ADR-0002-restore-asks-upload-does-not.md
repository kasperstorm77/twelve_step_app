# ADR-0002 — A restore asks first, an upload does not

**Status.** Accepted.

**Context.** A restore replaces what is on the device. An upload only adds a new dated file. An upload that waits for its delay is lost when the system suspends the app.

**Decision.** Data from Drive is written only after the person presses Fetch or Restore. What Drive does not have yet the app uploads by itself: after a change, when it leaves the foreground, when it comes back and at start-up. Both directions read one verdict, `compareSyncClocks`.

**Consequences.** A newer backup blocks uploads until the person chooses. Nothing is uploaded while Drive cannot say whether it has one, during a restore, or by itself from an app without data. No second timestamp comparison may appear beside `sync_clocks.dart`.
