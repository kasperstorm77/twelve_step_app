# ADR-0003 — One export path, one all-or-nothing import path

**Status.** Accepted.

**Context.** Separate serializers per tool drifted apart. A restore that failed half-way left some boxes with new rows and others with old ones.

**Decision.** `SyncPayloadBuilder` alone builds the payload. `BackupRestoreService` alone restores: decode, check, snapshot, write, and put everything back if a write throws. A file's origin is decided before anything is touched, and an unclear origin is refused.

**Consequences.** A new box is added to `main.dart`, the builder, `_sectionBoxNames` and `_journalFor` together. A failed rollback is its own outcome, so the person can be pointed at the safety backup.
