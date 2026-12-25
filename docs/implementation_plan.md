# Implementation plan

Open work only: the index, the questions for the owner, then each task. How a task is written, taken and closed is in [quick_start.md](quick_start.md#plan-and-history).

## Index

| Id | Title | Platforms | Level | State |
| --- | --- | --- | --- | --- |
| **Bugs** | | | | |
| [backup-test-fixed-wait](#backup-test-fixed-wait) | A backup test fails when the computer is busy | tests | routine | open |
| [store-pictures-sign-in](#store-pictures-sign-in) | The picture version can reach a real Drive | iOS, tools | hard | cause proven |
| **Need to have** | | | | |
| [app-store-2-4-1](#app-store-2-4-1) | 2.4.1 at Apple's review | iOS | standard | open |
| [app-store-language](#app-store-language) | The App Store says the app is only in English | iOS | routine | cause proven |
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
    - [ ] the two tests in "a preference is backed up when it is saved, signed out too" wait for the file, with a limit, and not for a fixed time
    - [ ] a test that fails there leaves no open boxes to the next
    - [ ] the file is green with several test runs beside it
  - **State:** open. Seen on 2026-12-25 with three test runs at once.
  - **Next:** ask for the backup file again and again until it is there or a limit is reached. The third use, in "Clear all sends no empty backup after itself", proves that nothing more comes and keeps its wait.

### store-pictures-sign-in

- [ ] **The picture version can reach a real Drive** (iOS, tools, hard)
  - **What:** a build of `tool/store_pictures.dart`, which makes the store pictures from demo data, signs in to Google by itself on an iPhone where the app was signed in before. It then stands beside that person's backup with sync on.
  - **Why:** "Newer Data Available" stopped it on 2026-12-25 and nothing was uploaded. With no newer backup in Drive, nothing would stop a later upload of demo data.
  - **Root cause:** the iPhone keeps the sign-in when the app is removed, `_QuietMessenger` silences the reminders only, and `tool/set_demo_settings.dart` leaves sync as it is by default.
  - **Done when:**
    - [ ] the picture version cannot reach a Google account
    - [ ] its settings show no account after a round on a phone that has a sign-in left
  - **State:** cause proven on an iPhone 17. A temporary build with the change below stayed signed out.
  - **Next:** let `_QuietMessenger` give no answer (`Future.value()`) on each channel with `google_sign_in` in its name, and set `syncEnabled` to false in `tool/set_demo_settings.dart`. Do it before the next store pictures.

## Need to have

### app-store-2-4-1

- [ ] **2.4.1 at Apple's review** (iOS, standard)
  - **What:** version 2.4.1, build 120, from commit `1e498bc`, waits for Apple. Apple takes one open version at a time, so the next version is submitted when this one is on sale; its other work does not wait.
  - **Why:** customers on Android have it; those on iPhone and iPad have 2.4.0, where the messages of a restore can be in the wrong language.
  - **Done when:**
    - [x] the page on Google Play shows 2.4.1
    - [x] 2.4.1 is submitted to Apple
    - [ ] `appstore-status.sh` says `READY_FOR_SALE` for it
  - **State:** open. Submitted on 2026-12-25 and read back as `WAITING_FOR_REVIEW`; it goes on sale by itself after approval.
  - **Next:** read the state with `appstore-status.sh`. If Apple sends it back, its reason becomes a bug.

### app-store-language

- [ ] **The App Store says the app is only in English** (iOS, routine)
  - **What:** the page lists "Languages: English", also for 2.4.0, whose `Info.plist` names Danish.
  - **Why:** the Danish text on the same page promises Danish and English, and a Dane may pass the app by.
  - **Root cause:** Apple reads only `en` from builds 119 and 120 (`locales` of the build bundle in its API). Both name `en` and `da` in `CFBundleLocalizations`, but the only language folder in the app is `Base.lproj`. Answers on Apple's developer forum say that the page goes by these folders.
  - **Done when:**
    - [ ] the built app holds `en.lproj` and `da.lproj`, and a test holds them against the app's languages
    - [ ] Apple reads `en` and `da` from a build in TestFlight
    - [ ] the live page lists both languages
  - **State:** cause proven; that the folders are enough is not tried yet.
  - **Next:** for the version after 2.4.1, add an `InfoPlist.strings` with one text in each language to the Xcode project, and let both folders through in `.gitignore`, which leaves out new files in `ios/Runner/`. Ask Apple for `locales` before that version is submitted.

## Nice to have

### desktop-alarm-sound

- [ ] **A real alarm sound on desktop** (desktop, standard)
  - **What:** `flutter_ringtone_player` supports phones only. A ritual timer on desktop ends with the system alert, which is often silent on Linux; the window of the timer says that the chosen sound is for phones and tablets.
  - **Why:** a timer can end without a sound.
  - **Done when:**
    - [ ] a short sound with a free licence plays on macOS, Windows and Linux
  - **State:** open; desktop is not released.
  - **Next:** wait until the owner takes desktop in.

### macos-file-dialogs

- [ ] **Export and import on macOS** (desktop, routine)
  - **What:** both files in `macos/Runner/*.entitlements` lack `com.apple.security.files.user-selected.read-write`, so `file_picker` stops with an error before the window opens. `flutter build macos` also moves the project from macOS 10.15 to 12 and to Swift packages; those edits are not committed.
  - **Why:** export, import and CSV cannot work on a Mac.
  - **Done when:**
    - [ ] a backup and a CSV are exported, and the backup is imported, on a Mac
    - [ ] the project change is committed, with macOS 12 as the oldest version
  - **State:** open; desktop is not released.
  - **Next:** wait until the owner takes desktop in.
