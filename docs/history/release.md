# History: releases

## Rules

#### Play
- DO: read the tracks back after an upload. A release left on `internal` hides the new one from testers while every upload check passes.
- DO NOT: match a version code as text. "11" matches "110"; `upload-aab-to-play.sh --self-test` holds the cases.
- DO NOT: end a shell function on a test under `set -e`. Its false result stopped the script before the check ran.
- DO: send the bundle again after an HTTP 503 from Play. It was passing.
- DO: raise the build number to attach a mapping to a changed bundle. Play uses a version code once.

#### App Store
- DO: look at every picture on the page itself. The iPad ones were an empty screen with the question about notifications, and the count was right.
- DO: send the description with its lines joined. Pasted from the document it broke in the middle of sentences.
- DO: compare each picture's checksum with the file after an upload. The API gives the MD5, and a repeated or missing picture shows at once.
- DO: check which build the pending version carries with `appstore-status.sh`. It once held build 108 while TestFlight had 112.
- DO: write the store page's notes with `set-appstore-release-notes.sh`. The TestFlight upload does not, and the Danish page once showed English notes.
- DO: write only to a version in preparation or sent back. A script that called everything but the live one open would have changed one in review.
- DO: read what Apple found in a build before you call a change of it done. `CFBundleLocalizations` named Danish, a test held it, and the page still listed only English.
- DO: take a waiting version back only when the build of the next one is `VALID`: cancel its review submission, then give the same version record the new number. The place in the line is lost.

#### Pictures
- DO: send pictures without transparency. A picture that Flutter saves has it, also when nothing shows through.
- DO: empty an App Store picture set before the new ones go in. It takes ten, and seven old and seven new are fourteen.

#### Phones
- DO: read an iPhone's messages without bringing the app forward. The app takes the timer's message back when it opens, and the test runner opened it: two rounds looked like a silent timer.

#### Reporting
- DO: compare the code on `main` with what the stores deliver before you say that nothing is left. The prayer fix was called done while Google Play still gave out 2.4.1 without it.
- DO NOT: send a release and name what was not tested or not renewed as left. 2.4.2 went to Apple without a sign-in test and with old pictures, and had to be taken back the same hour.

#### Scripts
- DO: put a rule that must always hold into the script that acts. As text in the release skill, "everything is done first" was passed over the same day.
- DO: treat a failed read-back as unknown. An empty answer passed the check that testers get the new build.
- DO: run the real path of a store script against a made-up store, not only its dry run. The read-back after a promotion could never succeed, and a release that was live would have looked failed.
- DO: put what two scripts share in `scripts/lib/common.sh` or `scripts/lib/asc.mjs`.

#### Builds
- DO: look at the bundle's own time and version after a build. A failed build left an old bundle that looked new.
- DO: keep `gradle-wrapper.properties` in Git. It holds the Gradle version, and an ignored one leaves the next machine with a build that fails.
- DO NOT: raise `wakelock_plus` past 1.8.0 alone. 1.8.1 needs a newer `dbus`; `flutter_local_notifications` takes it from 22.3.2, not tried yet.
- DO NOT: take `flutter_local_notifications` 23 without Android SDK 37. It compiles against it, and Flutter 3.50 gives 36.

#### Signing
- DO: find out which sign-in client is in use from the key fingerprint. Google's "last used" date was the same day for every client, also for one that no code uses, and the names mislead.
- DO: keep signing files in `local_files/`. The debug key there is the one registered with Google; with another, sign-in fails in debug builds.

## Done, newest first

2026-12-26 | release-2-4-3 | 2.4.3+123 sent: in production on Google Play, and for review at Apple in place of 2.4.2, on the owner's order. The gate let it through only after the round on both phones: Google sign-in, Fetch, upload, delete and restore, a reminder and a timer with the app away or the phone locked. The round found a fault, corrected in the same build number before any upload | 49e7cef
2026-12-26 | release-gate | The scripts that send a build to a store, promote it or submit it refuse until `release-preflight.sh --upload` passes; each was tried and sent nothing | -
2026-12-26 | ios-sign-in-name | The iPhone's question at Google sign-in names "12 Steps App"; the Mac app has the same name | -
2026-12-26 | release-flow | The release flow follows Meloa's: a gate that names what holds a release (`release-preflight.sh`), all checks in one run that marks the commit (`release-checks.sh`), a fixed round on both phones, and pictures drawn by a test | -
2026-12-26 | store-pictures-new-look | All 42 store pictures are new and drawn by `test/store_pictures_test.dart`; Google Play and Apple hold the same files, compared by checksum | -
2026-12-26 | release-2-4-2 | 2.4.2+122: Google Play shows it, and Apple has it for review in place of 2.4.1. The release build on the Samsung and the iPhone: Google sign-in, Fetch, a reminder and a timer with the app away; on the Samsung also upload, deletion and restore, a local backup, and a pasted prayer that fills its lines | b833bb8
2026-12-25 | store-reach | Google Play has the new short and full descriptions in both languages, read back; the USA and Canada are turned on at Apple, which offered the app everywhere else | -
2026-12-25 | store-pictures-sign-in | The picture version gets no answer from Google sign-in, and its demo data has sync off; a round on an iPhone 17 left no account in the settings | -
2026-12-25 | old-store-notes | The live pages, the pictures and the app name no fellowship. Two old promotional texts at Apple did and are changed; the notes of 2.0.3 do too, and Apple refuses a change to them | -
2026-12-25 | policy-alarm-permission | The privacy policy names "Alarms & reminders" in both languages, read on the live page, before a version that asks for it is released | -
2026-12-25 | app-store-2-4-0 | 2.4.0 (119) is on sale in the App Store since 2026-12-24, read from Apple and on the live page | b344c22
2026-12-25 | store-pages | Both stores show the names, one description, seven pictures per language and device, and the new policy address; read on the live pages in both languages | -
2026-12-24 | release-2-4-1 | 2.4.1+120: Play production has it, TestFlight has it, and the App Store gets it after 2.4.0. On both phones a Danish backup restored in English gave Danish messages; sign-in, upload, a reminder and the timer work | 1e498bc
2026-12-24 | note-length | The upload scripts count the characters of the release notes, also in a shell without a language; they counted bytes and refused 498 Danish characters as 513 | -
2026-12-23 | sign-in-page-policy | Google's sign-in page links to the privacy policy and the app's home page, verified by Google | -
2026-12-23 | release-2.4.0 | 2.4.0 (119) is sent to both stores: Play production took it, Apple has it for review. The release build rang a reminder, signed in, backed up, restored and sounded a timer on the Samsung and the iPhone | b344c22
2026-12-23 | app-store-submit | `submit-appstore-version.sh --yes` submitted 2.4.0 and read `WAITING_FOR_REVIEW` back | -
2026-12-23 | picture-review | All 42 new pictures are in the stores; the 28 at Apple are read back in order and byte for byte | -
2026-12-23 | ipad-pictures | The App Store version has seven real iPad pictures per language in place of the empty screens | -
2026-12-23 | policy-review | The privacy policy is held against the code, the Android manifest and the packages; nothing left to correct | -
2026-12-23 | google-keys | Two unused sign-in clients are deleted, the web one and an old debug one; sign-in, backup list and restore on the Samsung work without them | -
2026-12-23 | store-review | Both store pages and all pictures are held against the app; all 42 pictures are taken again for the next version, and iOS is told that the app has Danish | -
2026-12-23 | promotion-read-back | `promote-play-release.sh` reports a successful promotion as one; it always ended as failed | -
2026-12-23 | testflight-notes | `upload-ipa-to-testflight.sh` refuses notes of another version and ends with 4 when Apple has the build but not its notes | -
2026-12-23 | store-script-checks | The store scripts refuse an old build, notes of another version, a version that cannot be changed and an answer they could not read; tried against made-up stores, 183 cases | -
2026-12-23 | store-script-library | The store scripts share their sign-in, output and notes in `scripts/lib/`, about 370 lines less | -
2026-12-23 | unused-build-steps | Android no longer copies two Google files nothing reads, and iOS no longer asks for background fetch | -
2026-12-23 | play-production-permission | The service account may release to production for this app; the dry run of `promote-play-release.sh` passes validation | -
2026-12-23 | app-store-submit | `submit-appstore-version.sh` submits the prepared version, with a dry run | -
2026-12-23 | old-kotlin-plugins, unused-code | No package applies the old Kotlin plugin and Android builds with the built-in one; six unused packages and three unused files are gone; one helper opens the file dialogs | -
2026-12-23 | android-build-tools, r8-device-round | Android builds with Gradle 9.9.3, plugin 9.5.3 and Kotlin 2.4.21; the shrunk release build works on a Samsung with Android 16: a reminder rings and opens the closed app, Google sign-in, Fetch, upload and the timer's alarm | 8ad3112
2026-12-23 | ios-scene-setup | The iPhone app uses Apple's scene life cycle and starts when built with the iOS 27 SDK; on an iPhone 17 Google sign-in, Fetch, upload and a reminder that opens the closed app work | 8ad3112
2026-12-23 | Play page | Names, texts and seven phone pictures per language are live, the two old tablet pictures are gone; the App Store got its promotional text | -
2026-12-23 | store texts for both | One document gives both stores their texts; `publish-appstore-listing.sh` compares and writes Apple's, `publish-play-listing.sh` also sends pictures | -
2026-12-23 | aab-key-check-path | `build-aab.sh` checks the key file Gradle reads, `local_files/key.properties` | -
2026-08-27 | 2.3.9+118 | R8 is on and the mapping goes to Play with the bundle; build 118 is on `alpha` | 3e954a5
2026-08-27 | 2.3.9+117 | On Play production, put there by the owner in Play Console; on the App Store version 2.3.9, not submitted | 7229ee3
2026-08-27 | production script | `promote-play-release.sh` puts an uploaded build on production; Play refused it, the service account lacks the permission | cab3dd1, 4ba3f5e
2026-08-27 | version record | `create-appstore-version.sh` makes the next App Store version | 7229ee3
2026-08-26 | 2.3.8+116 | `alpha` and TestFlight | c3a3903
2026-08-26 | local files | Keys, passwords and local setup live in `local_files/`, with a script that packs them for another machine | 41f67b9
2026-08-09 | 2.3.7+115 | `alpha` and TestFlight, without the cross-app gate on the owner's one-time order | 45ceeb9
2026-08-09 | 2.3.6+114 | `alpha` and TestFlight | 5a2fcaf
2026-08-07 | 2.3.5+113 | `alpha`, TestFlight and attached to the App Store version | 7c62e71
2026-08-07 | store scripts | Scripts show the App Store state, write its notes, attach a build and publish the Play listing | 59561fa, e9c116a, 7c62e71, f6bbcbd
2026-08-07 | track check | The upload goes to `alpha` only and fails when `internal` hides it | 914c541, 96ef754
2026-08-07 | iOS 15 | The lowest iOS version is 15.0, which Apple asks for | 482212c
2026-08-06 | screenshots | Demo data and settings for store pictures come from `tool/` | 0f1dc5f
2026-06-28 | upload scripts | Android and iOS are built, uploaded and given notes by script | 2c7cb0d
