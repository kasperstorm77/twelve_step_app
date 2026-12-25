# Implementation plan

Open work only: the index, the questions for the owner, then each task. How a task is written, taken and closed is in [quick_start.md](quick_start.md#plan-and-history).

## Index

| Id | Title | Platforms | Level | State |
| --- | --- | --- | --- | --- |
| **Need to have** | | | | |
| [app-store-2-4-1](#app-store-2-4-1) | 2.4.1 at Apple's review | iOS | standard | open |
| [app-store-language](#app-store-language) | The App Store says the app is only in English | iOS | routine | built |
| [app-store-search-words](#app-store-search-words) | New search words for the App Store | iOS | routine | written |
| **Nice to have** | | | | |
| [desktop-alarm-sound](#desktop-alarm-sound) | A real alarm sound on desktop | desktop | standard | open |
| [macos-file-dialogs](#macos-file-dialogs) | Export and import on macOS | desktop | routine | open |

## Questions for the owner

None.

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
  - **What:** the page lists "Languages: English", also for 2.4.0 and for 2.4.1, which waits at Apple.
  - **Why:** the Danish text on the same page promises Danish and English, and a Dane may pass the app by.
  - **Root cause:** Apple lists the languages that have a folder in the app. `CFBundleLocalizations` in `Info.plist` did not count, and the app had only `Base.lproj`.
  - **Done when:**
    - [x] the built app holds `en.lproj` and `da.lproj`, and a test holds them against the app's languages
    - [x] Apple reads `en` and `da` from a build in TestFlight
    - [ ] the live page lists both languages
  - **State:** built. Apple reads both from the test build 2.4.2 (121), and only `en` from 120.
  - **Next:** read the live page when the version after 2.4.1 is on sale. Its build number is 122 or higher, since Apple has 121.

### app-store-search-words

- [ ] **New search words for the App Store** (iOS, routine)
  - **What:** the subtitle, keywords and description in [the store texts](play_store-retain/PLAY_STORE_DESCRIPTIONS.md) are new in both languages. Apple takes them only with a version in preparation, and 2.4.1 is in review.
  - **Why:** "step work", "trinarbejde", "fourth step inventory" and "sponsor" do not find the app in Apple's search, and it comes 55th in Great Britain for "12 step".
  - **Done when:**
    - [ ] `publish-appstore-listing.sh` says `differs: 0` for the version after 2.4.1
    - [ ] the live pages show the new subtitle in both languages
    - [ ] the App Store pages in the USA and Canada open; both were turned on on 2026-12-25 and Apple was still working on it
  - **State:** written, not sent.
  - **Next:** run `publish-appstore-listing.sh --yes` once the version after 2.4.1 exists; the release does it anyway.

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
