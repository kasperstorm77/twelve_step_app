# Implementation plan

Open work only: the index, the questions for the owner, then each task. How a task is written, taken and closed is in [quick_start.md](quick_start.md#plan-and-history).

## Index

| Id | Title | Platforms | Level | State |
| --- | --- | --- | --- | --- |
| **Bugs** | | | | |
| **Need to have** | | | | |
| [app-store-2-4-0](#app-store-2-4-0) | 2.4.0 at the stores' reviews | Android, iOS | standard | open |
| [store-pages](#store-pages) | The same page in both stores, with the new names | Android, iOS | standard | open |
| [app-store-language](#app-store-language) | The App Store says the app is only in English | iOS | routine | built |
| **Nice to have** | | | | |
| [timer-while-suspended](#timer-while-suspended) | A ritual timer that rings while the app is closed | Android, iOS | standard | open |
| [skipped-hour-reminder](#skipped-hour-reminder) | A reminder in the hour the clock skips | Android | routine | cause proven |
| [evening-test-flake](#evening-test-flake) | An unsteady test of the Evening Ritual form | all | routine | open |
| [desktop-alarm-sound](#desktop-alarm-sound) | A real alarm sound on desktop | desktop | standard | open |
| [macos-file-dialogs](#macos-file-dialogs) | Export and import on macOS | desktop | routine | open |

## Questions for the owner

None.

## Bugs

## Need to have

### app-store-2-4-0

- [ ] **2.4.0 at the stores' reviews** (Android, iOS, standard)
  - **What:** version 2.4.0, build 119, is sent to both stores from commit `b344c22`, and customers get it when each store has approved it.
  - **Why:** until then customers have 2.3.9.
  - **Done when:**
    - [ ] the page on Google Play shows 2.4.0
    - [ ] `appstore-status.sh` says `READY_FOR_SALE` for 2.4.0
  - **State:** on 2026-12-23 Play production took build 119, while the public page still showed 2.3.9. Apple says `WAITING_FOR_REVIEW`; it goes on sale by itself after approval.
  - **Next:** read both. If Apple sends it back, its reason becomes a bug, and the fix is a new build of 2.4.0.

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
    - [ ] Google has approved the trader answer in Play Console
    - [ ] the App Store page shows it all once 2.4.0 is on sale
  - **State:** both stores have the names, texts and pictures; the App Store shows them once 2.4.0 is on sale. Apple took "12 Trins App" as the Danish name.
  - **Next:** see in Play Console, Publishing overview, that Google has approved the trader answer, and read the App Store page when 2.4.0 is on sale.

### app-store-language

- [ ] **The App Store says the app is only in English** (iOS, routine)
  - **What:** the page lists "Languages: English", because `ios/Runner/Info.plist` did not name Danish.
  - **Why:** the Danish text on the same page promises Danish and English, and a Dane may pass the app by.
  - **Done when:**
    - [x] `CFBundleLocalizations` names `en` and `da`, and the app still opens in the language chosen in it
    - [ ] the page lists both languages after the next version
  - **State:** built, with a test that holds the list against the app's languages. Danish and English opened on an iPad set to English.
  - **Next:** read the live page when 2.4.0 is on sale. On a Danish iPhone, Apple's own windows in the app become Danish.

## Nice to have

### timer-while-suspended

- [ ] **A ritual timer that rings while the app is closed** (Android, iOS, standard)
  - **What:** a timer rings only while the app is on the screen. When the phone is locked by hand, it rings when the app is opened again.
  - **Why:** someone who meditates with the phone locked does not hear the end.
  - **Done when:**
    - [ ] a timer that ends while the app is suspended rings, on both phones
    - [ ] stop, pause and skip cancel it
  - **State:** open. Android needs the exact-alarm permission for it, which [ADR-0008] leaves out, so it is a product choice.
  - **Next:** ask the owner whether an inexact ring, some minutes late, is worth having.

### skipped-hour-reminder

- [ ] **A reminder in the hour the clock skips** (Android, routine)
  - **What:** a reminder between 02:00 and 03:00 does not ring on the night the clock goes forward, and after it rings at the next hour until the app is opened.
  - **Why:** one reminder a year comes late; the hour is rare.
  - **Done when:**
    - [ ] the reminder has its own hour the day after, without the app being opened
  - **Root cause:** Android only. `getNextFireDateMatchingDateTimeComponents` in `flutter_local_notifications` 18 writes the moved hour, 03:30 for 02:30, as the new hour of the reminder. iOS repeats by calendar parts and has no fault.
  - **State:** cause proven. It cannot be corrected in this repository without a copy of the package.
  - **Next:** see whether a later version of the package has the fault; if it does, report it there.

### evening-test-flake

- [ ] **An unsteady test of the Evening Ritual form** (all, routine)
  - **What:** "over midnight a new entry stays open and is saved on its own day" in `evening_ritual_form_test.dart` failed once in a full run on 2026-12-23, on `mounted` in `ScaffoldMessengerState.hideCurrentSnackBar`, after the test had completed. Alone it passed three times of three.
  - **Why:** a red run that means nothing hides one that does.
  - **Done when:**
    - [ ] the file passes ten times in a row while the machine is busy
  - **State:** seen once. Likely cause, not proven: the message about the saved entry gets its timer on the real clock, and on a slow machine it runs out while the test takes the page down. The assertion is only in debug builds.
  - **Next:** let the test wait until the message is gone, and prove it under load.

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
