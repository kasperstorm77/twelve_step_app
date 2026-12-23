# ADR-0004 — Dated backups with a retention, mirrored on the device

**Status.** Accepted.

**Context.** One file that is overwritten carries a mistake into the only copy.

**Decision.** Every upload is a new file with the time in its name. Drive keeps all of today, one per day for 7 days and one per month for a year; the device keeps today and 7 days, also when nobody is signed in. Clean-up runs after an upload, never while listing. Files are UTF-8, with Latin-1 as a fallback when reading.

**Consequences.** The file name is a contract between phones, desktop and local backups. On desktop the local folder is in the application support directory, not in the person's documents.
