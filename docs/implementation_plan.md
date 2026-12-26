# Implementation plan

Open work only: the index, the questions for the owner, then each task. How a task is written, taken and closed is in [quick_start.md](quick_start.md#plan-and-history).

## Index

| Id | Title | Platforms | Level | State |
| --- | --- | --- | --- | --- |
| **Need to have** | | | | |
| [release-2-4-3](#release-2-4-3) | 2.4.3 in both stores | Android, iOS | standard | waits for the store |
| [app-store-language](#app-store-language) | The App Store says the app is only in English | iOS | routine | waits for the store |
| [app-store-search-words](#app-store-search-words) | New search words for the App Store | iOS | routine | waits for the store |
| **Nice to have** | | | | |
| [desktop-alarm-sound](#desktop-alarm-sound) | The timer's chime on Windows and Linux | desktop | standard | waits for the owner |
| [macos-file-dialogs](#macos-file-dialogs) | Export and import on macOS | desktop | routine | waits for the owner |

## Questions for the owner

None.

## Need to have

### release-2-4-3

- [ ] **2.4.3 in both stores** (Android, iOS, standard)
  - **What:** all of 2.4.2, and the app's right name in the iPhone's question at Google sign-in. It said "twelvestepsapp", from `CFBundleName` in `ios/Runner/Info.plist`. Finished text no longer comes back in a form.
  - **Why:** customers on Android have 2.4.2; those on iPhone and iPad have 2.4.0, with prayers in the middle of the page and a timer that is silent on a locked phone. At Apple 2.4.3 takes the place of 2.4.2, on the owner's order of 2026-12-26.
  - **Done when:**
    - [x] notes, store texts and privacy policy are read against the app
    - [x] all 42 pictures are drawn from this version, and each is looked at
    - [x] the round passed on the Samsung and on the iPhone, Google sign-in included, and the iPhone's question names "12 Steps App"
    - [ ] the page on Google Play shows 2.4.3
    - [ ] `appstore-status.sh` says `READY_FOR_SALE` for it
  - **State:** waits for the store. Sent on 2026-12-26: Google Play has 123 in production and its page still shows 2.4.2; Apple has 2.4.3 for review and puts it out by itself when it is approved.
  - **Next:** read both stores with `release-preflight.sh`, tick the last two boxes and close the task.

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
  - **Next:** read the live page when 2.4.3 is there.

### app-store-search-words

- [ ] **New search words for the App Store** (iOS, routine)
  - **What:** the subtitle, keywords and description in [the store texts](play_store-retain/PLAY_STORE_DESCRIPTIONS.md) are new in both languages. Apple shows them with 2.4.3.
  - **Why:** "step work", "trinarbejde", "fourth step inventory" and "sponsor" do not find the app in Apple's search, and it comes 55th in Great Britain for "12 step".
  - **Done when:**
    - [x] `publish-appstore-listing.sh` says that every text of 2.4.2 is the same as the document
    - [ ] the live pages show the new subtitle in both languages
    - [x] the App Store pages in the USA and Canada open
  - **State:** waits for the store. The texts are sent with 2.4.3.
  - **Next:** read both live pages when 2.4.3 is there.

## Nice to have

### desktop-alarm-sound

- [ ] **The timer's chime on Windows and Linux** (desktop, standard)
  - **What:** a ritual timer on a computer ends with the app's own chime, `assets/sounds/timer.wav`. It plays on a Mac; on Windows (`PlaySoundW`) and Linux (`pw-play`, `paplay` or `aplay`) nobody has heard it.
  - **Why:** a timer can end without a sound there.
  - **Done when:**
    - [x] the chime plays in the Mac app as it is released, inside the sandbox
    - [ ] it is heard on Windows
    - [ ] it is heard on Linux
  - **State:** waits for the owner: it takes a Windows and a Linux computer. Desktop is not released.
  - **Next:** build the app there and let a timer of one minute run out.

### macos-file-dialogs

- [ ] **Export and import on macOS** (desktop, routine)
  - **What:** the Mac app may open and save the files a person picks, and builds for macOS 12 and newer. In the sandbox both windows open; before, they ended in `ENTITLEMENT_REQUIRED_WRITE` and `ENTITLEMENT_NOT_FOUND`.
  - **Why:** export, import and CSV could not work on a Mac.
  - **Done when:**
    - [x] the save and the open window appear in the sandboxed app
    - [x] the project change is committed, with macOS 12 as the oldest version
    - [ ] a backup and a CSV are exported, and the backup is imported, on a Mac
  - **State:** waits for the owner: pressing Save and Open takes computer use, which is turned on at the Mac itself. Desktop is not released.
  - **Next:** once it is on, run a copy of the app under another bundle id, so the data already on that Mac is not touched.
