# Implementation plan

Open work only: the index, the questions for the owner, then each task. How a task is written, taken and closed is in [quick_start.md](quick_start.md#plan-and-history).

## Index

| Id | Title | Platforms | Level | State |
| --- | --- | --- | --- | --- |
| **Bugs** | | | | |
| **Need to have** | | | | |
| [play-production-permission](#play-production-permission) | Let the script release to Play production | Android | routine | waits for the owner |
| [store-pages](#store-pages) | The same page in both stores, with the new names | Android, iOS | standard | waits for the owner |
| [ipad-pictures](#ipad-pictures) | The iPad pictures on the App Store are empty | iOS | standard | built |
| [policy-in-app](#policy-in-app) | A link to the privacy policy in the app | all | standard | open |
| [old-kotlin-plugins](#old-kotlin-plugins) | Six packages use Kotlin's old plugin | Android | routine | open |
| [app-store-submit](#app-store-submit) | Submit to App Review by script | iOS | standard | waits for the owner |
| **Nice to have** | | | | |
| [completed-day-reading](#completed-day-reading) | Show the day's reading when the ritual is done | all | standard | open |
| [start-over-contrast](#start-over-contrast) | White text on the orange "Start Over" button | all | routine | open |
| [compact-view-upload](#compact-view-upload) | Move the last upload call out of a page | all | routine | open |
| [reorder-coverage](#reorder-coverage) | Test two reorder paths on real boxes | tests | standard | open |
| [desktop-alarm-sound](#desktop-alarm-sound) | A real alarm sound on desktop | desktop | standard | open |
| [unused-code](#unused-code) | Remove unused code and packages | all | routine | open |

## Questions for the owner

- **play-production-permission:** grant the permission in Play Console, described in the task.
- **app-store-submit:** may a script press "Submit for Review" once a release is ordered? Recommended: yes.

## Bugs

## Need to have

### play-production-permission

- [ ] **Let the script release to Play production** (Android, routine)
  - **What:** in Play Console, Users & permissions, give the service account "Release to production, exclude devices, and use Play App Signing" for this app.
  - **Why:** without it `promote-play-release.sh` gets HTTP 403 and the owner releases by hand.
  - **Done when:**
    - [ ] `bash scripts/promote-play-release.sh` (a dry run) passes validation
  - **State:** waits for the owner.
  - **Next:** the permission.

### store-pages

- [ ] **The same page in both stores, with the new names** (Android, iOS, standard)
  - **What:** both stores show "12 Steps App" in English and "12 Trins App" in Danish, one description, seven pictures per language in one order, and the policy page <https://storm-ish.dk/twelve-steps/privacy.html>.
  - **Why:** the pages differ, the Danish Play page has no pictures, and both link to an old policy.
  - **Done when:**
    - [x] the texts are in the document and both scripts compare them with what is live
    - [x] Play: `publish-play-listing.sh --pictures build/store_pictures/play --remove en-GB/sevenInchScreenshots --remove en-GB/tenInchScreenshots --yes`, read back
    - [ ] Play: the policy address in Play Console, App content
    - [x] App Store: the promotional text, read back
    - [ ] App Store, with the next version: `publish-appstore-listing.sh --yes`, and the iPhone pictures in App Store Connect
  - **State:** Google Play has the names, texts and pictures; the App Store has the promotional text.
  - **Next:** see in Play Console, Publishing overview, that Google has approved the policy address and the trader answer, both sent for review. The rest comes with the next App Store version. Whether "12 Trins App" is free on the App Store shows when it is saved there. If it is not, the Danish line on the policy page, which names both stores, must be corrected.

### ipad-pictures

- [ ] **The iPad pictures on the App Store are empty** (iOS, standard)
  - **What:** all seven per language show a grey screen with the question about notifications.
  - **Why:** a person with an iPad sees nothing of the app.
  - **Done when:**
    - [x] seven pictures per language from an iPad, 2752×2064, in `build/store_pictures/app-store-ipad`
    - [ ] they are on the next version
  - **State:** made, not uploaded.
  - **Next:** upload them in App Store Connect with the next version, beside the iPhone pictures. `build/` is not in Git, so `flutter clean` deletes them; [deployment.md](deployment.md#store-pictures) says how to make them again.

### policy-in-app

- [ ] **A link to the privacy policy in the app** (all, standard)
  - **What:** Google Play asks for the policy inside the app as well as on the store page. The app has no such link.
  - **Why:** Play can refuse an update without it.
  - **Done when:**
    - [ ] Data Management has a link, in both languages, that opens the page in the browser
    - [ ] a widget test finds it
  - **State:** open.
  - **Next:** `url_launcher` is already used by the desktop sign-in.

### old-kotlin-plugins

- [ ] **Six packages use Kotlin's old plugin** (Android, routine)
  - **What:** `device_info_plus`, `file_picker`, `flutter_file_dialog`, `flutter_timezone`, `package_info_plus` and `wakelock_plus` apply the Kotlin plugin themselves. Flutter warns that a later version refuses that. `android/gradle.properties` and `android/build.gradle.kts` hold settings for old packages, with the reason beside each.
  - **Why:** a later Flutter stops the Android build.
  - **Done when:**
    - [ ] the packages are at versions without the warning, and the settings that are no longer needed are gone
  - **State:** open.
  - **Next:** `flutter pub outdated`.

### app-store-submit

- [ ] **Submit to App Review by script** (iOS, standard)
  - **What:** a script beside `attach-appstore-build.sh` that submits the prepared version, with a dry run and a read-back.
  - **Why:** it is the one step of a release that is done by hand in App Store Connect.
  - **Done when:**
    - [ ] the dry run names the version, its build, notes and pictures, and refuses when one is missing
    - [ ] `--yes` submits and reads the state back
    - [ ] the `release` skill uses it
  - **State:** waits for the owner's answer above.
  - **Next:** the answer. `../meloa/scripts/lib/asc-review.mjs` shows the calls.

## Nice to have

### completed-day-reading

- [ ] **Show the day's reading when the ritual is done** (all, standard)
  - **What:** `_buildCompletedView` in `morning_ritual_today_tab.dart` shows the Just for Today text under the practice's name, as Emotional Sobriety does.
  - **Why:** the text is meant to be carried into the day, and now it is a small line in a list.
  - **Done when:**
    - [ ] it shows the stored text through `_historyReadingText`, also when the step was skipped
    - [ ] the item is found by its `randomizerSourceId`; a missed step or a deleted item shows nothing
    - [ ] no stored field or key changes, and the cross-app gate passes
  - **State:** open.
  - **Next:** a widget test for a completed and a skipped step.

### start-over-contrast

- [ ] **White text on the orange "Start Over" button** (all, routine)
  - **What:** the "Start Over" button in Morning Ritual's dialog gets `foregroundColor: Colors.white`, as the app's other orange buttons have.
  - **Why:** its purple text on orange is hard to read.
  - **Done when:**
    - [ ] the text is white in both languages
  - **State:** open.
  - **Next:** `_startOver` in `morning_ritual_today_tab.dart`.

### compact-view-upload

- [ ] **Move the last upload call out of a page** (all, routine)
  - **What:** the compact view switch in `lib/fourth_step/pages/settings_tab.dart` schedules the upload itself.
  - **Why:** another caller of the setter would not be backed up, and pages do not schedule uploads.
  - **Done when:**
    - [ ] the `AppSettingsService` setters of backed-up preferences schedule it
    - [ ] only services and Data Management call `scheduleUploadFromBox`
  - **State:** open.
  - **Next:** move the call.

### reorder-coverage

- [ ] **Test two reorder paths on real boxes** (tests, standard)
  - **What:** no test runs `InventoryService.reorderEntries` or Agnosticism's archive, restore and delete.
  - **Why:** the order and the limit of five are rules, and only this code holds them.
  - **Done when:**
    - [ ] at least three rows, a middle one moved, on a real box, like `test/morning_ritual_reorder_test.dart`
    - [ ] each test fails when the function does nothing
  - **State:** open.
  - **Next:** Agnosticism first.

### desktop-alarm-sound

- [ ] **A real alarm sound on desktop** (desktop, standard)
  - **What:** `flutter_ringtone_player` supports phones only; desktop plays the system alert, which is often silent on Linux.
  - **Why:** a timer can end without a sound.
  - **Done when:**
    - [ ] a short sound with a free licence plays on macOS, Windows and Linux
  - **State:** open; desktop is not released.
  - **Next:** wait until desktop is in scope.

### unused-code

- [ ] **Remove unused code and packages** (all, routine)
  - **What:** nothing uses `lib/shared/utils/sync_utils.dart`, `lib/shared/services/app_version_service.dart` or `scripts/increment_version.dart`; some packages in `pubspec.yaml` have no import.
  - **Why:** each is read, updated and shipped for nothing.
  - **Done when:**
    - [ ] the files and the unused packages are gone, and Android, iOS and macOS build
  - **State:** open.
  - **Next:** list the packages without an import.
