# Implementation plan

Open work only: the index, the questions for the owner, then each task. How a task is written, taken and closed is in [quick_start.md](quick_start.md#plan-and-history).

## Index

| Id | Title | Platforms | Level | State |
| --- | --- | --- | --- | --- |
| **Need to have** | | | | |
| [app-store-2-4-2](#app-store-2-4-2) | 2.4.2 at Apple's review | iOS | standard | waits for the store |
| [app-store-language](#app-store-language) | The App Store says the app is only in English | iOS | routine | waits for the store |
| [app-store-search-words](#app-store-search-words) | New search words for the App Store | iOS | routine | waits for the store |
| **Nice to have** | | | | |
| [ios-sign-in-name](#ios-sign-in-name) | The iPhone's sign-in question says "twelvestepsapp" | iOS | routine | open |
| [desktop-alarm-sound](#desktop-alarm-sound) | A real alarm sound on desktop | desktop | standard | open |
| [macos-file-dialogs](#macos-file-dialogs) | Export and import on macOS | desktop | routine | open |

## Questions for the owner

None.

## Need to have

### app-store-2-4-2

- [ ] **2.4.2 at Apple's review** (iOS, standard)
  - **What:** version 2.4.2, build 122, from commit `b833bb8`. It takes the place of 2.4.1, which waited at Apple and never went on sale.
  - **Why:** customers on Android have it; those on iPhone and iPad have 2.4.0, with prayers in the middle of the page and a timer that is silent on a locked phone.
  - **Done when:**
    - [x] the round passed on the Samsung and on the iPhone, Google sign-in included
    - [x] seven new pictures per language are on Google Play, and for iPhone and iPad at Apple
    - [x] the page on Google Play shows 2.4.2
    - [ ] `appstore-status.sh` says `READY_FOR_SALE` for it
  - **State:** waits for the store. Google Play shows it since 2026-12-26; at Apple it goes on sale by itself after approval.
  - **Next:** read the state with `release-preflight.sh`. If Apple sends it back, its reason becomes a bug.

### app-store-language

- [ ] **The App Store says the app is only in English** (iOS, routine)
  - **What:** the page lists "Languages: English", also for 2.4.0.
  - **Why:** the Danish text on the same page promises Danish and English, and a Dane may pass the app by.
  - **Root cause:** Apple lists the languages that have a folder in the app. `CFBundleLocalizations` in `Info.plist` did not count, and the app had only `Base.lproj`.
  - **Done when:**
    - [x] the built app holds `en.lproj` and `da.lproj`, and a test holds them against the app's languages
    - [x] Apple reads `en` and `da` from a build in TestFlight
    - [ ] the live page lists both languages
  - **State:** waits for the store. Apple reads both from the test build 2.4.2 (121), and only `en` from 120.
  - **Next:** read the live page when 2.4.2 (122) is on sale.

### app-store-search-words

- [ ] **New search words for the App Store** (iOS, routine)
  - **What:** the subtitle, keywords and description in [the store texts](play_store-retain/PLAY_STORE_DESCRIPTIONS.md) are new in both languages. Apple shows them when 2.4.2 is on sale.
  - **Why:** "step work", "trinarbejde", "fourth step inventory" and "sponsor" do not find the app in Apple's search, and it comes 55th in Great Britain for "12 step".
  - **Done when:**
    - [x] `publish-appstore-listing.sh` says that every text of 2.4.2 is the same as the document
    - [ ] the live pages show the new subtitle in both languages
    - [x] the App Store pages in the USA and Canada open
  - **State:** waits for the store. The texts are sent with 2.4.2.
  - **Next:** read both live pages when 2.4.2 is on sale.

## Nice to have

### ios-sign-in-name

- [ ] **The iPhone's sign-in question says "twelvestepsapp"** (iOS, routine)
  - **What:** before Google's page opens, iOS asks: "twelvestepsapp" Wants to Use "accounts.google.com" to Sign In. Seen on an iPhone 17 with 2.4.2; customers' version has the same setting.
  - **Why:** the app is "12 Steps App" on the device [ADR-0009], and a strange name in a sign-in question makes people press Cancel.
  - **Root cause:** not proven. `CFBundleName` in `ios/Runner/Info.plist` holds that word, while `CFBundleDisplayName` is right.
  - **Done when:**
    - [ ] the question on an iPhone names "12 Steps App"
  - **State:** open. It loses nothing and is not new, so it goes with the next version.
  - **Next:** set `CFBundleName`, and try the sign-in on the iPhone.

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
