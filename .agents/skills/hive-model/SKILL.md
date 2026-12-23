---
name: hive-model
description: Steps for changing what the app stores - adding a field, an enum value, a model or a box, and rebuilding the generated Hive adapters. Use it before editing any file under lib/**/models/, when a *.g.dart file is missing, stale or will not compile, after a fresh clone, and whenever someone wants to save something new in the app or its backup.
---

# Change what is stored

The numbers in a model are written on people's phones. A reader that fails on an old record makes `main.dart` delete the box, so a careless change loses someone's work. The numbers in use are in `docs/architecture.md` §2.

## Add a field

1. Give it the next free `@HiveField` number. Never reuse or move one.
2. Make it nullable, or read it through a getter with a default, as `BarrierPowerPair.storedConnectedFear` does. Old records do not have it.
3. Add it to `toJson`, `fromJson` (missing is allowed) and `copyWith`.
4. In a record shared with Emotional Sobriety (`docs/architecture.md` §3.7) the other app must add it in the same change, or it refuses the whole file. Ask before starting.

## Add an enum value

Put it last. Values are stored by position. Check every `switch` on the enum and the texts in both languages.

## Add a model or a box

1. Take the next free type id and register the adapter in `lib/main.dart` before the boxes open.
2. Open the box in `lib/main.dart` like its neighbours, with the delete-and-recreate fallback.
3. Export it in `SyncPayloadBuilder` under a new key; import it in `BackupRestoreService`, with the box in `_sectionBoxNames` and `_journalFor`.
4. Open it in `test/support/hive_test_harness.dart`, and cover it in `test/backup_round_trip_test.dart`.
5. Update the tables in `docs/architecture.md` §2 and §3.1.

A box the export reads but `main.dart` does not open breaks every backup.

## Rebuild the adapters

```bash
dart run build_runner build --delete-conflicting-outputs
```

`*.g.dart` files are generated and not in Git: change the model, never the adapter. Afterwards read the generated `read` method of each model you changed, and check that a missing field gives null or the default instead of a failed cast.

## Finish

Write a test that reads a record without the new field, then run `flutter analyze`, `flutter test` and, for a shared record, `bash scripts/verify-cross-app-recovery.sh`. Then the `review` skill.
