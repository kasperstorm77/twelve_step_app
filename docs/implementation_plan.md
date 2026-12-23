# Implementation plan

Open work only: the index, the questions for the owner, then each task. How a task is written, taken and closed is in [quick_start.md](quick_start.md#plan-and-history).

## Index

| Id | Title | Platforms | Level | State |
| --- | --- | --- | --- | --- |
| **Bugs** | | | | |
| **Need to have** | | | | |
| [policy-review](#policy-review) | Review the privacy policy before the next release | all | standard | open |
| [picture-review](#picture-review) | Review the store pictures before the next release | Android, iOS | standard | open |
| [store-pages](#store-pages) | The same page in both stores, with the new names | Android, iOS | standard | waits for the owner |
| [app-store-language](#app-store-language) | The App Store says the app is only in English | iOS | routine | built |
| [ipad-pictures](#ipad-pictures) | The iPad pictures on the App Store are empty | iOS | standard | built |
| [app-store-submit](#app-store-submit) | Submit to App Review by script | iOS | standard | built |
| **Nice to have** | | | | |
| [timer-while-suspended](#timer-while-suspended) | A ritual timer that rings while the app is closed | Android, iOS | standard | open |
| [skipped-hour-reminder](#skipped-hour-reminder) | A reminder in the hour the clock skips | Android | routine | cause proven |
| [desktop-alarm-sound](#desktop-alarm-sound) | A real alarm sound on desktop | desktop | standard | open |
| [macos-file-dialogs](#macos-file-dialogs) | Export and import on macOS | desktop | routine | open |

## Questions for the owner

None.

## Bugs

## Need to have

### policy-review

- [ ] **Review the privacy policy before the next release** (all, standard)
  - **What:** read <https://storm-ish.dk/twelve-steps/privacy.html> line by line against what the app stores, sends and asks for.
  - **Why:** the owner's order of 2026-12-23. The release waits for it.
  - **Done when:**
    - [x] each claim is held against the code, the Android manifest and the iOS `Info.plist`, packages included
    - [x] English and Danish say the same
    - [x] the data answers in Play Console and App Store Connect agree with it
    - [x] what is wrong is corrected on the page
  - **State:** read again on 2026-12-23 against the code, the merged Android manifest and the packages' privacy files for 2.4.0. Nothing to correct after the two sentences of the same day. Both stores say that no data is collected; Google's own answer on Data safety allows that for a backup to the person's own Drive that the developer cannot read.
  - **Next:** close with the release.

### picture-review

- [ ] **Review the store pictures before the next release** (Android, iOS, standard)
  - **What:** hold every picture in both stores, both languages, phone and iPad, against the app that is released.
  - **Why:** the owner's order of 2026-12-23. The release waits for it. The finished Morning Ritual and the buttons of a running one look different now.
  - **Done when:**
    - [x] each picture is looked at on the page itself
    - [x] one that no longer matches is taken again, see [deployment.md](deployment.md#store-pictures)
    - [ ] the new ones are in both stores
  - **State:** all seven per language are taken again on 2026-12-23 for the App Store on iPhone and iPad and for Google Play, from the screens of the next version, and each is looked at. They are in `build/store_pictures`, which `flutter clean` deletes. Google Play shows the earlier ones, which are right for 2.3.9.
  - **Next:** upload them with the release, not before. If a screen changes until then, take its picture again.

### store-pages

- [ ] **The same page in both stores, with the new names** (Android, iOS, standard)
  - **What:** both stores show "12 Steps App" in English and "12 Trins App" in Danish, one description, seven pictures per language in one order, and the policy page <https://storm-ish.dk/twelve-steps/privacy.html>.
  - **Why:** the pages differ, the Danish Play page has no pictures, and both link to an old policy.
  - **Done when:**
    - [x] the texts are in the document and both scripts compare them with what is live
    - [x] Play: `publish-play-listing.sh --pictures build/store_pictures/play --remove en-GB/sevenInchScreenshots --remove en-GB/tenInchScreenshots --yes`, read back
    - [x] Play: the policy address, seen on both live pages on 2026-12-23
    - [x] App Store: the promotional text, read back
    - [ ] Google's sign-in page showed no link to the policy: look in Google Cloud Console, Branding, and add it if it is missing
    - [ ] App Store, with the next version: `publish-appstore-listing.sh --yes`, and the iPhone pictures in App Store Connect
  - **State:** Google Play has the names, texts and pictures; the App Store has the promotional text.
  - **Next:** see in Play Console, Publishing overview, that Google has approved the trader answer. The rest comes with the next App Store version. Whether "12 Trins App" is free on the App Store shows when it is saved there. If it is not, the Danish line on the policy page, which names both stores, must be corrected.

### app-store-language

- [ ] **The App Store says the app is only in English** (iOS, routine)
  - **What:** the page lists "Languages: English", because `ios/Runner/Info.plist` did not name Danish.
  - **Why:** the Danish text on the same page promises Danish and English, and a Dane may pass the app by.
  - **Done when:**
    - [x] `CFBundleLocalizations` names `en` and `da`, and the app still opens in the language chosen in it
    - [ ] the page lists both languages after the next version
  - **State:** built, with a test that holds the list against the app's languages. Danish and English opened on an iPad set to English.
  - **Next:** read the live page after the release. On a Danish iPhone, Apple's own windows in the app become Danish.

### ipad-pictures

- [ ] **The iPad pictures on the App Store are empty** (iOS, standard)
  - **What:** all seven per language show a grey screen with the question about notifications.
  - **Why:** a person with an iPad sees nothing of the app.
  - **Done when:**
    - [x] seven pictures per language from an iPad, 2752×2064, in `build/store_pictures/app-store-ipad`
    - [ ] they are on the next version
  - **State:** made again on 2026-12-23 from the screens of the next version, not uploaded.
  - **Next:** upload them in App Store Connect with the next version, beside the iPhone pictures. `build/` is not in Git, so `flutter clean` deletes them; [deployment.md](deployment.md#store-pictures) says how to make them again.

### app-store-submit

- [ ] **Submit to App Review by script** (iOS, standard)
  - **What:** `submit-appstore-version.sh` submits the prepared version once the owner has ordered the release.
  - **Why:** it was the one step of a release done by hand in App Store Connect.
  - **Done when:**
    - [x] the dry run names the version, its build, notes and pictures, and refuses when one is missing
    - [x] the `release` skill uses it
    - [ ] `--yes` has submitted a version and read the state back
  - **State:** built and tried against a made-up App Store; no version is waiting to be submitted.
  - **Next:** the next release.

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
