---
name: release
description: Runs a whole production release of 12 Steps App from one commit - Android to Google Play production, iPhone and iPad to the App Store - with the version, the notes, the store texts and pictures, the checks, the builds, the round on both phones, the uploads and the follow-up. Use it whenever development of a change to the app is done and its checks are green, without waiting for an order, whenever the owner orders a release or says ship, publish, deploy, new version, put it in the stores or promote the build, and also when a version that waited at Apple is approved or sent back.
---

# Release

A release goes to customers: Google Play production and the App Store. macOS, Windows and Linux are not released.

It has the owner's standing go, up to customers having it: the version, the commit, the push, the uploads, Play production and "Submit for Review". Go through without asking again. Only a permission a store refuses is the owner's own step.

Facts about stores, keys and clients are in `docs/deployment.md`; what the stores hide is in `docs/research/play-api.md` and `docs/research/app-store-connect.md`. Each script explains itself with `-h`.

## Where each package goes

| Platform | On the way | Goes to | Live when |
| --- | --- | --- | --- |
| Android | closed track `alpha` | Play production | after Play's review |
| iPhone, iPad | TestFlight | App Store | by itself once Apple approves |

## Rules

- **R1. Everything is done before the first upload.** The checks, the round on both phones, the pictures, the texts and the plan. What is missing is done now, not named in the reply as left. The scripts that send ask `release-preflight.sh --upload` themselves and refuse until it passes. Never go around them: no store page by hand, no copy of a script, no `--test-build` for something that goes on to customers. A gate that is wrong is corrected in the script, with the reason in the history.
- **R2.** Both packages are built from one commit on `origin/main`, the release commit, and go out in the same hour. A test build may go to one store's testers alone, with `--test-build`.
- **R3.** `BUILD` in `pubspec.yaml` is higher than any build either store holds; a store takes a number once. `X.Y.Z` rises when customers have the current one.
- **R4.** Never print, list or read a key. The scripts find theirs in `local_files/`.
- **R5.** Nothing is released that is worse than what customers have in data, backup, restore or sign-in.
- **R6.** A version in review at Apple stays there. Take it back only on the owner's order, and only when the new one is ready to send in its place.

## 1. Gate

```bash
bash scripts/release-preflight.sh
```

It shows the version, what each store holds, the work people do not have yet, and each task that holds the release: every one in the plan above "Nice to have" that does not only wait for the store. Finish those first.

- A fault that is new since customers' version, or that can lose or show someone's data, never goes under "Nice to have".
- Work that is not committed belongs to this release, or to another session: say which.
- `bash scripts/promote-play-release.sh --version-code <the build alpha holds>` is a dry run. HTTP 403 means the production permission is missing; tell the owner now, not after the upload.
- A version that waits at Apple blocks the next one. Ask the owner in one question with three options: replace it, let it finish first, or Google Play alone.
- Ask for both phones now (skill `peer-coordination`), for step 4.

Then give the release its task under "Need to have", state open:

```markdown
### release-X-Y-Z

- [ ] **X.Y.Z in both stores** (Android, iOS, standard)
  - **What:** what the person notices.
  - **Why:** what customers have today.
  - **Done when:**
    - [ ] notes, store texts and privacy policy are read against the app
    - [ ] all 42 pictures are drawn from this version, and each is looked at
    - [ ] the round passed on the Samsung and on the iPhone, Google sign-in included
    - [ ] the page on Google Play shows X.Y.Z
    - [ ] `appstore-status.sh` says `READY_FOR_SALE` for it
  - **State:** open.
  - **Next:** the first box that is not ticked.
```

## 2. The release commit

All of it in one commit, `release: X.Y.Z+BUILD`, pushed to `main`.

- **Version** by R3, in `pubspec.yaml`.
- **Notes:** a block on top of `release.md`, `X.Y.Z - YYYY-MM-DD:` with `<en-GB>` and `<da-DK>`, at most 500 characters each. Take them from `docs/history/` and the commits since customers' version, not since the last upload. Say what the person notices, not what was wrong in the code.
- **Store texts:** read `docs/play_store-retain/PLAY_STORE_DESCRIPTIONS.md` against the app. Each claim holds and each tool has the name the app shows.
- **Privacy policy:** read <https://storm-ish.dk/twelve-steps/privacy.html> in both languages against what the app stores, sends and asks for, packages and permissions included. Correct the page before the release.
- **Pictures:** draw all 42, no phone needed:

```bash
STORE_PICTURES=build/store_pictures flutter test test/store_pictures_test.dart
```

  Look at every one: today's look, its own language, no personal name, no fellowship, no cut text. A wrong one is fixed in the app or in the test, never in the picture.

## 3. Checks and builds

```bash
bash scripts/release-checks.sh
```

Analyzer, all tests, documents and the exchange with Emotional Sobriety, in about two minutes; green, it marks the commit. Red stops the release: fix the cause, commit, and run it again. There is no exception: a file the other app refuses is someone's lost work.

Then the builds, one after the other because they share the build folder:

```bash
bash scripts/build-aab.sh
bash scripts/upload-ipa-to-testflight.sh --build --dry-run
bash scripts/upload-aab-to-play.sh --dry-run
```

## 4. The round on both phones

The release build, not a debug one: shrinking and signing only show their faults there. Google sign-in with the owner's test account, never another. On the Samsung and on the iPhone:

1. The app starts, and the screens this release changed look right.
2. Google sign-in from signed out, through Google's own page.
3. An entry made on one phone goes up, and "Newer Data Available" with Fetch brings it to the other. On one of them it is deleted and restored.
4. A reminder rings with the app away.
5. A timer rings with the app away, on the Samsung with the screen off. On the iPhone, read the message without opening the app, which takes it back.
6. No crash. Sign out, remove the app, give the phone back.

The round holds as long as `lib/`, `assets/`, `android/`, `ios/` and the packages are as in the build it ran on. Tick its box, and set the task's state to "waits for the store" when the first three boxes are ticked.

## 5. Uploads

```bash
bash scripts/release-preflight.sh --upload
```

Exit 0, then both stores in the same hour (R2). It wants everything committed and pushed, the checks green, the notes, 42 pictures newer than the app's code, and the first three boxes of the release's task ticked.

**Google Play:**

```bash
bash scripts/upload-aab-to-play.sh --yes
bash scripts/promote-play-release.sh
bash scripts/promote-play-release.sh --yes
bash scripts/publish-play-listing.sh --dry-run --pictures build/store_pictures/play
bash scripts/publish-play-listing.sh --yes --pictures build/store_pictures/play
```

- Exit 3 or 4 after the commit means Play **has** the bundle and something hides it: read the message, never upload again. An HTTP 503 before the commit: run it again.
- The dry run of the promotion passes first. `--rollout 0.2` starts with a part of the customers, only if the owner asks.
- HTTP 403: the owner releases the build in Play Console, Production, Create new release, Add from library. Say so and go on with Apple.

**App Store:**

```bash
bash scripts/upload-ipa-to-testflight.sh
bash scripts/create-appstore-version.sh --yes
bash scripts/attach-appstore-build.sh --yes
bash scripts/set-appstore-release-notes.sh --yes
bash scripts/publish-appstore-listing.sh --yes --pictures build/store_pictures
bash scripts/submit-appstore-version.sh
bash scripts/submit-appstore-version.sh --yes
```

- Apple works on an upload for some minutes. `attach-appstore-build.sh` refuses a build that is not `VALID`; wait and run it again.
- `create-appstore-version.sh` stops when an older version is still open, since Apple allows one. One in review keeps its place (R6); this version follows when the other is on sale, and the plan says so.
- Texts and pictures are read back from Apple. Run without `--yes`, `publish-appstore-listing.sh` says "the same" for each of this version.
- `submit-appstore-version.sh` names the version, build, notes and pictures and stops when one is missing. If the read-back fails after `--yes`, look in App Store Connect before you run it again.

## 6. Until customers have it

The release's task stays open. At the next session and at each gate, `release-preflight.sh` shows Apple's state, and the page on Google Play its version. `READY_FOR_SALE` and the right version on Play tick the last boxes. Sent back: Apple's reason becomes a bug, and the fix is a new build of the same version from step 2.

## 7. When a released version is bad

Tell the owner at once what it does to people. No store goes back to a lower build: the way out is a fix with a higher number, through every step here.

- **Google Play:** a release to a part of the customers is halted in Play Console; one to all is replaced by the fix.
- **App Store:** a version that is not yet approved is taken back; for one on sale the owner can ask Apple for a faster review of the fix.
- Data that is lost or shown to others goes before everything else in the plan.

## 8. Close

- `docs/history/release.md` gets one line: date, version, what each store has, the commit. Close the plan tasks the release finished, commit and push.
- Read the plan once more: what this release finished is closed, and nothing in it says what is no longer so.
- Reply in four lines at most: version and build; Android and iOS each as "live", "in review" or "waits for you"; the commit; what the owner has to press. Say "released" only of what customers can get.
