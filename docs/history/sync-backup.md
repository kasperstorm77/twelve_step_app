# History: sync and backup

## Rules

#### Storage
- DO: make a new stored field nullable or give it a default. A decoder that throws on an old record makes `main.dart` delete the box, and the person's data is gone.
- DO: resolve a box with `Hive.box` on each call. A handle kept in a static goes stale when a damaged box is recreated.
- DO NOT: reuse type ids 8 and 9 for old agnosticism data. They were given to new types, and the oldest format is not migrated.

#### Upload
- DO: write backups with `utf8.encode`. `String.codeUnits` made Drive refuse every backup with a character above U+00FF, without a message.
- DO: keep the start-up upload for a newer device. The 1000 ms delay is lost when the system suspends the app, and nothing else sends that change later.
- DO: ask a phone for the exact error text before looking for the cause. "It never reached Drive" fits a lost timer, a dead token and an encoding fault alike.
- DO: let an upload throw when Drive did not get the file. Two silent returns were recorded as a success and wiped the real error.

#### Sign-in
- DO: recognize both error shapes of a dead token, see `docs/research/google-sign-in.md`. A list with only the Drive client's words missed the one from `googleapis_auth`, and sync stayed dead until the person signed in again.
- DO NOT: treat a 500 or a lost network as a sign-in error. It spends a token refresh and hides the real fault.
- DO: ask for the same scopes in the button and in the background service, or silent sign-in returns nothing.

#### Restore
- DO: decode every section before a box is cleared, and put all boxes back when a write throws. Clearing and decoding in turn left half a backup in a box.
- DO: keep registering reminders outside the all-or-nothing part. It can fail for reasons that have nothing to do with the data, and once reported a good restore as failed.
- DO NOT: clean up old backups while listing them. Looking at the list must not delete anything.
- DO NOT: put desktop backups in the documents directory. There it is the person's own folder, and it filled with files.

## Done, newest first

2026-12-23 | export-without-4th-step | "Export to JSON" on phones no longer refuses when the 4th Step is empty; the file holds every tool, as on desktop | -
2026-12-23 | failed-upload-as-success | An upload that did not reach Drive is stored as failed, on desktop and when a phone has no access; on desktop "sync complete" waits for Drive | -
2026-12-23 | change-during-upload | A change made while an upload runs is sent right after it, or at the next start when the app was closed | -
2026-12-23 | clear-all-empty-backup | "Clear All Entries" after a change that was not sent yet no longer sends an empty backup, neither at once nor at the next start, and the old upload error goes away | -
2026-12-23 | compact-view-upload | Saved preferences are backed up by the settings service, signed in or not; no page does it | -
2026-12-23 | newer-data-fetch-hides-failure | A Fetch at start-up that fails says so and keeps uploads blocked; an upload by hand then asks the question again, so older data is not uploaded as the newest unasked; the status line follows at once; tried on a Samsung with the network cut; a failed roll-back has its own message; a safety backup is taken first | -
2026-12-23 | mobile-read-token-recovery | Listing, downloading and checking backups renew a dead token and try once more, as uploads do | -
2026-12-23 | settings-restore-rollback | A preference that cannot be written undoes the whole restore; one of the wrong kind is left out | -
2026-12-23 | clear-all-keeps-reminders | "Clear All Entries" deletes and cancels the reminders too, with one function for phones and desktop | -
2026-08-26 | atomic restore | A restore decodes, checks, snapshots, writes and rolls back by itself; a failed rollback is reported as its own outcome | 3548005
2026-08-09 | origin check | Backups carry `product: twelve-steps`; files without a product need a key only this app writes, anything unclear is refused before a write | 17667ac
2026-08-07 | dead token | The `invalid_token` error from `googleapis_auth` is recognized, so the app signs in again by itself | 127777f
2026-08-07 | lost uploads | A device that is newer uploads at start-up, and a waiting upload is sent when the app leaves the foreground | a2fa230
2026-06-28 | desktop backups | Local backups moved from the documents directory to the application support directory, with a one-time move of old files | 89b47ee
2026-06-04 | encoding | Backups are written as UTF-8 and read as UTF-8 with Latin-1 as a fallback | 39b3448
2026-06-03 | token recovery | An expired token is renewed on upload, errors are shown, and a status chip tells the last success | 9f63b78, 47caab8
2026-05-15 | desktop sign-in | Every desktop platform uses the loopback flow | 83729f3
2026-01-01 | one path | Import moved to `BackupRestoreService`, export to `SyncPayloadBuilder`, schema 8.0 with `notifications` and `appSettings` | f60a8db
2025-12-29 | local backup | Every change is also backed up on the device, signed in or not | c4255c1
