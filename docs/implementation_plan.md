# Implementation plan

Open work only: the index, the questions for the owner, then each task. How a task is written, taken and closed is in [quick_start.md](quick_start.md#plan-and-history).

## Index

| Id | Title | Platforms | Level | State |
| --- | --- | --- | --- | --- |
| **Bugs** | | | | |
| [ios-scene-setup](#ios-scene-setup) | A new iPhone build closes at launch | iOS | hard | built |
| [android-build-tools](#android-build-tools) | Android cannot be built with the current Flutter | Android | hard | built |
| [newer-data-fetch-hides-failure](#newer-data-fetch-hides-failure) | A failed Fetch says it succeeded | all | hard | cause proven |
| [mobile-read-token-recovery](#mobile-read-token-recovery) | Reading from Drive gives up on an expired token | Android, iOS | hard | cause proven |
| [settings-restore-rollback](#settings-restore-rollback) | A failed preference write is not rolled back | all | hard | cause proven |
| [clear-all-keeps-reminders](#clear-all-keeps-reminders) | "Clear all" leaves the reminders | all | standard | waits for the owner |
| [evening-day-rollover](#evening-day-rollover) | Evening Ritual stays on yesterday | all | standard | cause proven |
| [count-of-one](#count-of-one) | "1 entries" in both languages | all | routine | open |
| [filtered-reorder](#filtered-reorder) | Moving an entry in a filtered list moves another one | all | standard | cause proven |
| [calendar-month-button](#calendar-month-button) | The calendar's "Month" label does nothing | all | routine | waits for the owner |
| [clear-all-contrast](#clear-all-contrast) | "Clear All Entries" is hard to read | all | routine | cause proven |
| [finish-after-close](#finish-after-close) | Finishing a ritual updates a closed screen | all | standard | cause proven |
| [runner-test-flake](#runner-test-flake) | The "start over" test fails now and then | tests | standard | cause proven |
| **Need to have** | | | | |
| [play-production-permission](#play-production-permission) | Let the script release to Play production | Android | routine | waits for the owner |
| [r8-device-round](#r8-device-round) | Try the shrunk Android build on a phone | Android | standard | open |
| [store-pages](#store-pages) | The same page in both stores, with the new names | Android, iOS | standard | waits for the owner |
| [ipad-pictures](#ipad-pictures) | The iPad pictures on the App Store are empty | iOS | standard | built |
| [policy-in-app](#policy-in-app) | A link to the privacy policy in the app | all | standard | open |
| [old-kotlin-plugins](#old-kotlin-plugins) | Six packages use Kotlin's old plugin | Android | routine | open |
| [app-store-submit](#app-store-submit) | Submit to App Review by script | iOS | standard | waits for the owner |
| **Nice to have** | | | | |
| [completed-day-reading](#completed-day-reading) | Show the day's reading when the ritual is done | all | standard | open |
| [compact-view-upload](#compact-view-upload) | Move the last upload call out of a page | all | routine | open |
| [reorder-coverage](#reorder-coverage) | Test two reorder paths on real boxes | tests | standard | open |
| [desktop-alarm-sound](#desktop-alarm-sound) | A real alarm sound on desktop | desktop | standard | open |
| [unused-code](#unused-code) | Remove unused code and packages | all | routine | open |

## Questions for the owner

- **clear-all-keeps-reminders:** should "Clear all" delete the reminders too? The dialog says it deletes all data. Recommended: yes.
- **calendar-month-button:** should "Month" work, or go away? Recommended: make it work.
- **play-production-permission:** grant the permission in Play Console, described in the task.
- **app-store-submit:** may a script press "Submit for Review" once a release is ordered? Recommended: yes.

## Bugs

### ios-scene-setup

- [ ] **A new iPhone build closes at launch** (iOS, hard)
  - **What:** an app built with the iOS 27 SDK must use Apple's scene life cycle. `ios/Runner` does not, so iOS stops the app before the first screen (`UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption` in the phone's crash report).
  - **Why:** no iPhone release can be built on this machine until it is done. Whether the App Store version starts on iOS 27 is not checked.
  - **Done when:**
    - [x] `Info.plist` has `UIApplicationSceneManifest`, and `AppDelegate` registers the plugins through `FlutterImplicitEngineDelegate`
    - [x] a release build starts on the owner's iPhone and keeps running
    - [ ] on the owner's iPhone: Google sign-in and back, and a reminder that opens the app
    - [x] the project changes that Flutter's build makes in `ios/` and `android/gradle.properties` are read and kept or refused
  - **State:** built; it starts on an iPhone 17 with iOS 27.2.1.
  - **Next:** the owner signs in once on the iPhone, and one reminder is set and tapped.

### android-build-tools

- [ ] **Android cannot be built with the current Flutter** (Android, hard)
  - **What:** Flutter 3.50.4 refuses Gradle older than 9.3.1. The build has Gradle 9.9.3, Android plugin 9.5.3 and Kotlin 2.4.21; no phone has run it.
  - **Why:** no Android release can be built on this machine until it is done.
  - **Done when:**
    - [x] `bash scripts/build-aab.sh` ends with a release-signed bundle, without the flag that skips Flutter's check
    - [ ] the app starts on an Android phone, with [r8-device-round](#r8-device-round)
  - **State:** built.
  - **Next:** [r8-device-round](#r8-device-round), with the next build that goes to `alpha`.

### newer-data-fetch-hides-failure

- [ ] **A failed Fetch says it succeeded** (all, hard)
  - **What:** `_importDataFromJson` in `lib/app/app_widget.dart` ignores the `RestoreResult`. When the restore fails and rolls back, the person sees "fetched", uploads are unblocked, and the older data on the device can be uploaded as the newest.
  - **Why:** the person believes the device holds the newer data and goes on working in the old.
  - **Done when:**
    - [ ] a failed restore shows the failure text and keeps uploads blocked
    - [ ] `rollbackFailed` is shown as its own message, in both languages
    - [ ] a safety backup is tried first, as in Data Management
    - [ ] a test gives the dialog a file that fails and sees all three
  - **State:** cause proven, read in the code.
  - **Next:** write the failing test, then return and check the result.

### mobile-read-token-recovery

- [ ] **Reading from Drive gives up on an expired token** (Android, iOS, hard)
  - **What:** only `uploadContent` in `MobileDriveService` renews a dead token. `listAvailableBackups`, `downloadBackupContent` and `getNewestBackupJsonLastModified` fail or return nothing.
  - **Why:** the first Fetch or restore on an expired token looks broken, until an upload has renewed it.
  - **Done when:**
    - [ ] the three reads use `isRecoverableAuthError`, `refreshTokenIfNeeded` and one retry, through one shared helper
    - [ ] a test uses the real error text in `test/drive_auth_error_test.dart`
  - **State:** cause proven.
  - **Next:** move the retry out of `uploadContent` into the helper.

### settings-restore-rollback

- [ ] **A failed preference write is not rolled back** (all, hard)
  - **What:** `AppSettingsService.importFromSync` catches its own errors, so `settings` is the one box whose failed write does not undo a restore.
  - **Why:** ADR-0003 promises all or nothing.
  - **Done when:**
    - [ ] the restore path gets the error, other callers keep today's behaviour
    - [ ] a test in `test/cross_app_data_safety_test.dart` fails the write and finds every box unchanged
    - [ ] architecture.md §3.6 loses the exception
  - **State:** cause proven.
  - **Next:** the failing test.

### clear-all-keeps-reminders

- [ ] **"Clear all" leaves the reminders** (all, standard)
  - **What:** both Data Management tabs clear eight boxes and not `notifications_box`, while the dialog says all data is deleted.
  - **Why:** reminders keep ringing after the person deleted everything.
  - **Done when:**
    - [ ] the reminders are cancelled and deleted, or the dialog says they stay
    - [ ] both tabs use one shared function
    - [ ] a test covers it
  - **State:** waits for the owner's answer above.
  - **Next:** the answer.

### evening-day-rollover

- [ ] **Evening Ritual stays on yesterday** (all, standard)
  - **What:** `EveningRitualHome` sets the selected day once. An app left open overnight shows yesterday, which is read-only.
  - **Why:** the person cannot write the evening's review until they pick the day.
  - **Done when:**
    - [ ] on resume the page follows `rolledOverSelectedDay`, which moves to `lib/shared/`
    - [ ] a day the person picked is left alone
    - [ ] a test like `test/morning_ritual_day_rollover_test.dart` covers it
  - **State:** cause proven, same as the fixed fault in Morning Ritual.
  - **Next:** move the rule, then the test.

### count-of-one

- [ ] **"1 entries" in both languages** (all, routine)
  - **What:** `drive_upload_success`, `cannot_delete_i_am_in_use`, `import_skipped_records`, `reflection_entries_count` and `gratitude_entries_count` have a fixed plural.
  - **Why:** a count of one is common and reads as a mistake.
  - **Done when:**
    - [ ] the texts put the count after a label ("Entries: 1"), with no new keys and no plural package
    - [ ] a test shows each at 0, 1 and 2 in both languages
  - **State:** open.
  - **Next:** rewrite the ten texts.

### filtered-reorder

- [ ] **Moving an entry in a filtered list moves another one** (all, standard)
  - **What:** the 4th Step list passes the row numbers of the filtered list to `InventoryService.reorderEntries`, which reads them as places in the whole list.
  - **Why:** with a category or a search chosen, the person drags one entry and a different one is moved and saved.
  - **Done when:**
    - [ ] a test in `test/reorder_by_drag_test.dart` drags a row with a filter on, and only that entry moves
    - [ ] entries hidden by the filter keep their order among themselves
  - **State:** cause proven by reading `lib/fourth_step/pages/list_tab.dart`.
  - **Next:** pass the entries' ids instead of row numbers.

### calendar-month-button

- [ ] **The calendar's "Month" label does nothing** (all, routine)
  - **What:** the calendar in Morning Ritual and Evening Ritual shows a framed "Month" that looks like a button. No code answers a tap, and the calendar always shows one week.
  - **Why:** a button without effect looks like a fault.
  - **Done when:**
    - [ ] the label switches between week and month, or it is gone
    - [ ] with a month shown, both pages fit a small phone in both languages
  - **State:** waits for the owner's choice.
  - **Next:** change `lib/shared/widgets/day_calendar.dart`, the only place that draws it.

### clear-all-contrast

- [ ] **"Clear All Entries" is hard to read** (all, routine)
  - **What:** the button in Data Management and the one in its dialog are red with purple text, because `ElevatedButton.styleFrom` sets only `backgroundColor`.
  - **Why:** it is the one button that deletes everything, so its text must be plain to read.
  - **Done when:**
    - [ ] both buttons have white text, on phones and on desktop, like "delete all backups" beside them
  - **State:** seen on an iPhone 17.
  - **Next:** `foregroundColor: Colors.white` in `lib/shared/pages/data_management_tab_mobile.dart`, then the same place in the Windows tab.

### finish-after-close

- [ ] **Finishing a ritual updates a closed screen** (all, standard)
  - **What:** `_finishRitual` in `morning_ritual_today_tab.dart` waits for two writes and then calls `setState` without asking whether the screen is still there. Leaving in that moment gives an error in the log. The ritual is already saved.
  - **Why:** it also makes two tests in `test/morning_ritual_runner_test.dart` ("completing snapshots exactly what was on screen" and "skipping still records the reading that was offered") fail in some full runs.
  - **Done when:**
    - [ ] a test closes the screen between the write and the update, and fails before the fix
    - [ ] nothing is updated on a closed screen, and the parent still learns that the ritual ended
  - **State:** cause proven, seen in two of six full runs.
  - **Next:** the test.

### runner-test-flake

- [ ] **The "start over" test fails now and then** (tests, standard)
  - **What:** "start over keeps the day's reading" in `test/morning_ritual_runner_test.dart` misses its dialog in about one full run of six.
  - **Why:** a red run that means nothing hides one that does.
  - **Done when:**
    - [ ] the rule is tested where it lives, in the draft, or the test can run writes and taps together
    - [ ] twenty full runs in a row are green
  - **Root cause:** a tap needs the test's clock and a Hive write needs the real one, see [hive-widget-tests.md](research/hive-widget-tests.md). Three fixes failed, see [morning-ritual.md](history/morning-ritual.md).
  - **State:** cause proven, the app is not at fault.
  - **Next:** test "no new draw" on the draft and leave a light check of the screen.

## Need to have

### play-production-permission

- [ ] **Let the script release to Play production** (Android, routine)
  - **What:** in Play Console, Users & permissions, give the service account "Release to production, exclude devices, and use Play App Signing" for this app.
  - **Why:** without it `promote-play-release.sh` gets HTTP 403 and the owner releases by hand.
  - **Done when:**
    - [ ] `bash scripts/promote-play-release.sh` (a dry run) passes validation
  - **State:** waits for the owner.
  - **Next:** the permission.

### r8-device-round

- [ ] **Try the shrunk Android build on a phone** (Android, standard)
  - **What:** build 118 is the first with R8. Shrinking can remove code that only runs on a device.
  - **Why:** it must hold before customers get it.
  - **Done when:**
    - [ ] on a phone with a release build: a reminder rings, Google sign-in and a Drive backup work, a restore works, the timer's alarm sounds
  - **State:** open, 118 is on the closed track.
  - **Next:** install 118 from Play.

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
