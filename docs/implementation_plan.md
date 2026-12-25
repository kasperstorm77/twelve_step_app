# Implementation plan

Open work only: the index, the questions for the owner, then each task. How a task is written, taken and closed is in [quick_start.md](quick_start.md#plan-and-history).

## Index

| Id | Title | Platforms | Level | State |
| --- | --- | --- | --- | --- |
| **Bugs** | | | | |
| [backup-test-fixed-wait](#backup-test-fixed-wait) | A backup test fails when the computer is busy | tests | routine | open |
| [store-pictures-sign-in](#store-pictures-sign-in) | The picture version can reach a real Drive | iOS, tools | hard | open |
| **Need to have** | | | | |
| [app-store-2-4-0](#app-store-2-4-0) | 2.4.0 at Apple's review | iOS | standard | open |
| [app-store-2-4-1](#app-store-2-4-1) | 2.4.1 to the App Store after 2.4.0 | Android, iOS | standard | open |
| [store-pages](#store-pages) | The same page in both stores, with the new names | Android, iOS | standard | open |
| [app-store-language](#app-store-language) | The App Store says the app is only in English | iOS | routine | built |
| [policy-alarm-permission](#policy-alarm-permission) | The privacy policy names the alarm permission | Android | routine | open |
| **Nice to have** | | | | |
| [desktop-alarm-sound](#desktop-alarm-sound) | A real alarm sound on desktop | desktop | standard | open |
| [macos-file-dialogs](#macos-file-dialogs) | Export and import on macOS | desktop | routine | open |

## Questions for the owner

None.

## Bugs

### backup-test-fixed-wait

- [ ] **A backup test fails when the computer is busy** (tests, routine)
  - **What:** `afterTheWait` in `test/upload_outcome_test.dart` waits 1.4 s for a local backup that the app begins after 1 s. On a loaded computer the file was not there yet, and the test that followed failed on the boxes the first had left open.
  - **Why:** a red run that says nothing about the app costs a search each time.
  - **Done when:**
    - [ ] the test waits for the file, with a limit, and not for a fixed time
    - [ ] it is green with several test runs beside it
  - **State:** open. Seen on 2026-12-25 in "a preference is backed up when it is saved, signed out too", with three test runs at once.
  - **Next:** wait for the backup in the harness, as `writesDone` does for the boxes.

### store-pictures-sign-in

- [ ] **The picture version can reach a real Drive** (iOS, tools, hard)
  - **What:** an iPhone keeps the Google sign-in when the app is removed. A build of `tool/store_pictures.dart` then signs in by itself, turns sync on and stands beside that person's backup with demo data.
  - **Why:** "Newer Data Available" stopped it on 2026-12-25 and nothing was uploaded, but with no newer backup in Drive nothing would stop a later upload of demo data.
  - **Done when:**
    - [ ] the picture version cannot reach a Google account
    - [ ] its settings show no account after a round on a phone that has a sign-in left
  - **State:** open. Cause proven on an iPhone 17.
  - **Next:** let `_QuietMessenger` answer every channel of `google_sign_in` with null, and set `syncEnabled` to false in `tool/set_demo_settings.dart`. A temporary build did both on 2026-12-25 and stayed signed out.

## Need to have

### app-store-2-4-0

- [ ] **2.4.0 at Apple's review** (iOS, standard)
  - **What:** version 2.4.0, build 119, from commit `b344c22`, waits for Apple. Customers on Android have it.
  - **Why:** until then customers on iPhone and iPad have 2.3.9.
  - **Done when:**
    - [x] the page on Google Play shows 2.4.0
    - [ ] `appstore-status.sh` says `READY_FOR_SALE` for 2.4.0
  - **State:** on 2026-12-24 at 00:31 Apple says `WAITING_FOR_REVIEW`; it goes on sale by itself after approval.
  - **Next:** read it. If Apple sends it back, its reason becomes a bug, and the fix is a new build of 2.4.0.

### app-store-2-4-1

- [ ] **2.4.1 to the App Store after 2.4.0** (Android, iOS, standard)
  - **What:** version 2.4.1, build 120, from commit `1e498bc`, is in Play production and in TestFlight. Apple takes one open version at a time, so it follows when 2.4.0 is on sale. The owner has approved this release, the submission included.
  - **Why:** the messages of a restore are in the restored language.
  - **Done when:**
    - [ ] the page on Google Play shows 2.4.1
    - [ ] 2.4.1 is submitted to Apple, and `appstore-status.sh` says `READY_FOR_SALE` for it
  - **State:** tested on the Samsung and the iPhone on 2026-12-24. The notes in `release.md` repeat those of 2.4.0, since customers on Android went past it within hours.
  - **Next:** when 2.4.0 is on sale, step 5 of the skill `release` from `create-appstore-version.sh` on.

### store-pages

- [ ] **The same page in both stores, with the new names** (Android, iOS, standard)
  - **What:** both stores show "12 Steps App" in English and "12 Trins App" in Danish, one description, seven pictures per language in one order, and the policy page <https://storm-ish.dk/twelve-steps/privacy.html>.
  - **Why:** the pages differ, the Danish Play page has no pictures, and both link to an old policy.
  - **Done when:**
    - [x] the texts are in the document and both scripts compare them with what is live
    - [x] Play: `publish-play-listing.sh --pictures build/store_pictures/play --remove en-GB/sevenInchScreenshots --remove en-GB/tenInchScreenshots --yes`, read back
    - [x] Play: the policy address, seen on both live pages on 2026-12-23
    - [x] App Store: the promotional text, read back
    - [x] App Store: names, texts, policy address and pictures on version 2.4.0, read back
    - [x] Google's sign-in page links to the policy, seen on the page itself
    - [x] Google has approved the trader answer: published on 2026-12-23, read in Play Console
    - [ ] the App Store page shows it all once 2.4.0 is on sale
  - **State:** both stores have the names, texts and pictures; the App Store shows them once 2.4.0 is on sale. Apple took "12 Trins App" as the Danish name.
  - **Next:** read the App Store page when 2.4.0 is on sale.

### app-store-language

- [ ] **The App Store says the app is only in English** (iOS, routine)
  - **What:** the page lists "Languages: English", because `ios/Runner/Info.plist` did not name Danish.
  - **Why:** the Danish text on the same page promises Danish and English, and a Dane may pass the app by.
  - **Done when:**
    - [x] `CFBundleLocalizations` names `en` and `da`, and the app still opens in the language chosen in it
    - [ ] the page lists both languages after the next version
  - **State:** built, with a test that holds the list against the app's languages. Danish and English opened on an iPad set to English.
  - **Next:** read the live page when 2.4.0 is on sale. On a Danish iPhone, Apple's own windows in the app become Danish.

### policy-alarm-permission

- [ ] **The privacy policy names the alarm permission** (Android, routine)
  - **What:** the page lists notifications, vibration and starting after a restart, but not "Alarms & reminders", which the next version asks for.
  - **Why:** the policy must name each permission the released app has.
  - **Done when:**
    - [ ] the page names it in English and Danish before the version with [ADR-0011] is released
  - **State:** open. The released 2.4.1 does not have the permission, so the page is right today.
  - **Next:** add the line in step 2 of the `release` skill, on the owner's order for the release.

## Nice to have

### desktop-alarm-sound

- [ ] **A real alarm sound on desktop** (desktop, standard)
  - **What:** `flutter_ringtone_player` supports phones only; desktop plays the system alert, which is often silent on Linux.
  - **Why:** a timer can end without a sound.
  - **Done when:**
    - [ ] a short sound with a free licence plays on macOS, Windows and Linux
  - **State:** open; desktop is not released.
  - **Next:** wait until desktop is in scope.

### macos-file-dialogs

- [ ] **Export and import on macOS** (desktop, routine)
  - **What:** both files in `macos/Runner/*.entitlements` lack `com.apple.security.files.user-selected.read-write`, so `file_picker` stops with an error before the window opens. `flutter build macos` also moves the project to macOS 12 and Swift packages; those edits are not committed.
  - **Why:** export, import and CSV cannot work on a Mac. The fault is older than `file_picker` 13.
  - **Done when:**
    - [ ] a backup is exported and imported on a Mac
    - [ ] the project change is committed, with macOS 12 as the oldest version
  - **State:** open; desktop is not released.
  - **Next:** wait until desktop is in scope.
