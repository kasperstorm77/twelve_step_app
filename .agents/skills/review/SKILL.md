---
name: review
description: The checklist for a second look at a change before it is committed. Use it for every change that touches stored data, Hive models or boxes, backup, restore, sync, sign-in, deletion, the data shared with Emotional Sobriety, user-visible texts, or a decision record, and whenever someone asks to review, check or approve a change here, even a small one.
---

# Review

Read the request, the diff (`git diff HEAD`) and the code around it; open the whole file for a model, `main.dart` or a sync file, since a hunk hides a moved field. Report only faults that matter, worst first, each as `file:line`, what goes wrong for the person, and the smallest fix. Say what you could not check. End with "commit as is" or "correct first". Edit nothing.

## Always

1. The change does what was asked and nothing else, and leaves other people's uncommitted work alone.
2. The fix is in the one module that owns the behaviour. Search for a second copy of the logic; a new helper beside an existing one is a fault.
3. The tests reach the code the way the app does, and would fail without the change.
4. The documents that describe the behaviour say what the code now does.

## Stored data

A mistake here cannot be taken back: an unreadable box is deleted at start-up.

5. Type ids, field numbers, enum positions and box names are unchanged. New ones follow the last ([architecture.md §2](../../../docs/architecture.md)).
6. A new field is nullable or has a default, in the adapter and in `fromJson`.
7. A new box is in all of: `main.dart` with the fallback, `SyncPayloadBuilder`, `BackupRestoreService` (`_sectionBoxNames` and `_journalFor`), and the test harness.
8. No `*.g.dart` was edited by hand.

## Backup, restore and sync

9. Data leaves only through `SyncPayloadBuilder` and comes in only through `BackupRestoreService`. Keys are added, never renamed or removed; `gratitudeEntries` and `agnosticismPapers` are still read.
10. Every write of a restore is inside the part that rolls back, and callers look at the `RestoreResult`.
11. Nothing writes Drive's data to the device without the person asking, and a newer device still uploads by itself.
12. Backups are written with `utf8.encode`.
13. A shared record changed in both apps or not at all; times are UTC, the ritual `date` is a local day, `sortOrder` has no gaps.
14. The Drive scope is `drive.appdata`, equal in both sign-in places. No Firebase, no paid service, no new permission.

## Screens and texts

15. Every text is a key in both `en` and `da`, with the same placeholders, and the Danish is Danish. It is often longer: look at buttons, chips and titles.
16. Dates go through `date_formats.dart`, a `TableCalendar` has a `locale`.
17. The app's name and "Just for Today" are untranslated on the screens; the stores use "12 Steps App" and "12 Trins App" and nothing else, and the fellowship is not named, in documents either.
18. A new screen is built from the shared components on a `ToolPage` [ADR-0012], and has the four app bar actions, a help case and `SafeArea(top: false, …)`.
