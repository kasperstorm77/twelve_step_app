# ADR-0001 — No backend; one backup file in the person's own Drive

**Status.** Accepted.

**Context.** The app holds very private notes and is free. A server would cost money, hold those notes, and need an account.

**Decision.** All data lives in Hive on the device. The only cloud part is one JSON payload in `drive.appdata` of the person's own Google Drive. No Firebase, no wider Drive scope, no `MANAGE_EXTERNAL_STORAGE`, no dependency that bills.

**Consequences.** The app works fully without an account. Devices do not merge; moving data is a restore. One file for all tools, because a file per tool gave conflicts between them.
