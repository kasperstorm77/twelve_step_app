# ADR-0002 — A restore asks first, an upload does not

**Status.** Accepted.

**Context.** A restore replaces what is on the device. An upload only adds a new dated file. An upload that waits for its delay is lost when the system suspends the app.

**Decision.** Data from Drive is written only after the person presses Fetch or Restore; `checkAndSyncIfNeeded()` stays false. When the device is newer the app uploads by itself at start-up, and sends a waiting upload when it leaves the foreground. Both directions read one verdict, `compareSyncClocks`.

**Consequences.** A newer backup blocks uploads until the person chooses. No second timestamp comparison may appear beside `sync_clocks.dart`.
