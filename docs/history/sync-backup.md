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
- DO: remember what is not sent in one flag, and clear it only when Drive has the data. Times alone could not tell a change that failed from one that was sent.
- DO NOT: turn a failed question to Drive into false, null or an empty list. Each has been read as "there is nothing", and older data became the newest backup.
- DO NOT: order backups by their names. A device further east writes a later hour.
- DO: write lists for build_runner's older parser. A null-aware element (`?x`) in any file under `lib/` makes it fail.

#### Sign-in
- DO: recognize both error shapes of a dead token, see `docs/research/google-sign-in.md`. A list with only the Drive client's words missed the one from `googleapis_auth`, and sync stayed dead until the person signed in again.
- DO NOT: treat a 500 or a lost network as a sign-in error. It spends a token refresh and hides the real fault.
- DO: keep one `GoogleSignIn` for the whole app. Two with different scopes made silent sign-in return nothing.

#### Restore
- DO NOT: take the time inside a file for what the device has seen of Drive. A local backup made after another device's upload hid that upload, and the older data replaced it unasked.
- DO: hold uploads back while a restore runs. One in between sent half of the restored data, and one that ended after it put the replaced data on top in Drive.
- DO: decode every section before a box is cleared, and put all boxes back when a write throws. Clearing and decoding in turn left half a backup in a box.
- DO: keep registering reminders outside the all-or-nothing part. It can fail for reasons that have nothing to do with the data, and once reported a good restore as failed.
- DO NOT: clean up old backups while listing them. Looking at the list must not delete anything.
- DO NOT: put desktop backups in the documents directory. There it is the person's own folder, and it filled with files.

## Done, newest first

2026-12-25 | backup-test-fixed-wait | The test waits up to 20 s for the backup file, and its tear-down lets one that is being written end; seen to fail with a late backup before, green with six runs at once | -
2026-12-24 | drive-box-unticked | A sign-in without the tick for Drive on Google's page is asked for it once more, and else nobody is signed in and the message names the box. On both phones a signed-in person stays signed in after the update, and signing out, in and a backup work. The missing tick itself is proven by tests only, since the test account has given access | -
2026-12-23 | restore-message-language | The messages of a restore are in the language the screen has after it; they showed once in the old one | -
2026-12-23 | restore-hides-newer-data | A local backup or a JSON file brought in no longer hides what another device has put in Drive; the question comes first | -
2026-12-23 | restore-and-upload-together | A restore and an upload wait for each other, so Drive and the device end with the same data | -
2026-12-23 | outdated-backup-list | The list of backups is read again after an upload and "(latest)" stays selected; a backup that was the latest until then becomes the newest in Drive when it is restored | -
2026-12-23 | empty-app-preference | An app without data sends nothing by itself after a preference, a look at Evening Ritual or when sync is turned on either; only the upload button does | -
2026-12-23 | lost-answer-offline-edit | A change made after an upload whose answer was lost is no longer met by a question about the device's own file | -
2026-12-23 | clear-all-needs-backup | "Clear All Data" deletes nothing when its safety backup cannot be made | -
2026-12-23 | sync-turned-on | Turning sync on asks Drive again and sends what an older version wrote while it was off | -
2026-12-23 | ask-on-return | Coming back to the app asks about newer data at once, before something is written on the older data | -
2026-12-23 | unsent-changes | A change made without a connection, signed out or with sync off is remembered and sent later; a change made after a failed start used to stay on the device until the next edit | -
2026-12-23 | upload-without-asking-drive | Nothing is uploaded until Drive has said that it holds nothing newer; a failed question used to count as "nothing newer" | -
2026-12-23 | newest-by-drive-time | The newest backup is the one Drive received last; names follow each device's clock and time zone | -
2026-12-23 | own-upload-not-newer | An upload that reached Drive while the app was closed is known as this device's own and raises no question | -
2026-12-23 | newer-data-question | The question comes as soon as there is a connection, the back button is no answer, and Keep Local makes the device's data the newest backup, so it is not asked again | -
2026-12-23 | older-restore-point | After an older backup is restored the next start no longer offers the newer one | -
2026-12-23 | other-account | Signing in with another account asks before it sends or fetches; what was seen in the first account's Drive no longer counts | -
2026-12-23 | sign-in-question | The first sign-in shows the same question as the start of the app, and one sign-in serves the button and the background | -
2026-12-23 | empty-app-never-uploads | An app without data sends nothing by itself, also after Keep Local | -
2026-12-23 | local-backup-queue | A local backup asked for while another is written is made after it; before, it was dropped | -
2026-12-23 | start-without-waiting | The first screen no longer waits for Drive | -
2026-12-23 | one-data-management | Phones and desktop share one Data Management page, and one class talks to Drive for both; about 4000 lines went | -
2026-12-23 | lists-that-fail | A list of backups that cannot be read says why, a backup that is gone is said to be gone, and lost connections are named in the person's language | -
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
