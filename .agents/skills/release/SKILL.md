---
name: release
description: Runs a whole production release of 12 Steps App from one commit - Android to Google Play production, iPhone and iPad to the App Store - with the version, the notes, the store texts, the checks, the builds, the uploads and the follow-up. Use it whenever development of a change to the app is done and its checks are green, without waiting for an order, whenever the owner orders a release or says ship, publish, deploy, new version, put it in the stores or promote the build, and also when a version that waited at Apple is approved or sent back.
---

# Release

A release goes to customers: Google Play production and the App Store. The closed Play track and TestFlight are steps on the way, never the goal. macOS, Windows and Linux are not released.

The owner's standing order is to release the latest version whenever development is done. It is the go for the whole release: the version, the commit, the push, the uploads and Play production. "Submit for Review" at Apple is part of it. Go through without asking again. Only a permission a store refuses is the owner's own step.

Facts about stores, keys and clients are in `docs/deployment.md`; what the stores hide is in `docs/research/play-api.md` and `docs/research/app-store-connect.md`. Each script explains itself with `-h`.

## Where each package goes

| Platform | On the way | Goes to | Live when |
| --- | --- | --- | --- |
| Android | closed track `alpha` | Play production | after Play's review |
| iPhone, iPad | TestFlight | App Store | once Apple approves the submitted version |

## Rules

- **R1.** Both packages are built from one commit that is on `origin/main`, with nothing uncommitted. Otherwise nobody can tell later what customers run.
- **R2.** `BUILD` in `pubspec.yaml` is higher than any build either store holds; a store takes a number once. `X.Y.Z` rises when customers have the current one.
- **R3.** Never print, list or read a key. The scripts find theirs in `local_files/`.
- **R4.** No upload before the checks of step 3 are green on the release commit, `verify-cross-app-recovery.sh` included. There is no exception: a file the other app refuses is someone's lost work.
- **R5.** Nothing is released that is worse than what customers have in data, backup, restore or sign-in. A bug of level `hard` in the plan that is new since the last release holds it.
- **R6.** A version in review at Apple stays there. Take it back only on the owner's order.

## 1. Gate

Read, change nothing:

```bash
git fetch -q origin && git status -sb && grep '^version:' pubspec.yaml
bash scripts/upload-aab-to-play.sh --audit-tracks
bash scripts/appstore-status.sh
```

- The tree is clean and level with `origin/main`. Work that is not committed: say what it is and leave it out, or stop when it touches the release.
- Note the highest build of each store, what customers have, and whether a version waits at Apple.
- Read the plan for what holds a release: R5 and every task about this release's builds, such as a device round.
- `bash scripts/promote-play-release.sh --version-code <a build Play holds>` is a dry run. HTTP 403 means the production permission is missing; tell the owner now, not after the upload.

## 2. The release commit

- **Version:** by R2, in `pubspec.yaml`.
- **Notes:** a new block on top of `release.md`, `X.Y.Z - YYYY-MM-DD:` with `<en-GB>` and `<da-DK>`, at most 500 characters each. Take them from `docs/history/` and the commits since customers' version, not since the last upload. Say what the person notices, not what was wrong in the code.
- **Store texts:** read `docs/play_store-retain/PLAY_STORE_DESCRIPTIONS.md` against the app. Each claim holds and each tool has the name the app shows.
- **Privacy policy:** read <https://storm-ish.dk/twelve-steps/privacy.html> line by line, in both languages, against what the app stores, sends and asks for, packages and permissions included. Correct the page before the release.
- **Pictures:** look at every one on the store pages, both languages, phone and iPad, against this version. Take a changed screen again, see `docs/deployment.md` "Store pictures".
- Commit on `main` as `release: X.Y.Z+BUILD` and push. This commit is the release commit.

## 3. Checks and builds

On the release commit, checks first:

```bash
flutter analyze
flutter test
bash scripts/verify-cross-app-recovery.sh
```

A red check stops the release: fix the cause, commit, and start step 3 again.

Then the builds, one after the other because they share the build folder:

```bash
bash scripts/build-aab.sh
bash scripts/upload-ipa-to-testflight.sh --build --dry-run
bash scripts/upload-aab-to-play.sh --dry-run
```

Try the release build on a phone when storage, sign-in, reminders, sound, the Android build settings or a package changed: a reminder rings, Google sign-in and a backup work, a restore works, a timer sounds. Shrinking and signing only show their faults there.

## 4. Google Play

```bash
bash scripts/upload-aab-to-play.sh --yes
bash scripts/promote-play-release.sh
bash scripts/promote-play-release.sh --yes
```

- The upload goes to `alpha`, sends the mapping and reads the tracks back. Exit 3 or 4 after the commit means Play **has** the bundle and something hides it: read the message, never upload again. An HTTP 503 before the commit: run it again.
- The dry run of the promotion must pass first. `--rollout 0.2` starts with a part of the customers, only if the owner asks.
- HTTP 403: the owner releases build BUILD in Play Console, Production, Create new release, Add from library. Say so and go on with Apple.
- With changed store texts: `bash scripts/publish-play-listing.sh --dry-run`, then `--yes`.

## 5. App Store

```bash
bash scripts/upload-ipa-to-testflight.sh
bash scripts/create-appstore-version.sh --yes
bash scripts/attach-appstore-build.sh --yes
bash scripts/set-appstore-release-notes.sh --yes
bash scripts/appstore-status.sh
bash scripts/submit-appstore-version.sh
bash scripts/submit-appstore-version.sh --yes
```

- Apple works on an upload for some minutes. `attach-appstore-build.sh` refuses a build that is not `VALID`; wait and run it again.
- `create-appstore-version.sh` stops when an older version is still open, since Apple allows one. One in review keeps its place (R6): put this version in the plan as a task and send it when the other is on sale.
- The status must show this version with this build, pictures in both languages and nothing missing. `bash scripts/publish-appstore-listing.sh` shows the texts, name and policy address against the document and `--yes` writes them on the open version; pictures are uploaded in App Store Connect.
- `submit-appstore-version.sh` names the version, build, notes and pictures and stops when one is missing. The dry run passes first; `--yes` submits and reads the state back. If the read-back fails, look in App Store Connect before you run it again.

## 6. Until Apple approves

While a version waits, the plan has a task `app-store-X-Y-Z` with its state. At the next session and at each gate, `bash scripts/appstore-status.sh` tells: `READY_FOR_SALE` closes the task. Sent back: Apple's reason becomes a bug, and the fix is a new build of the same version from step 2.

## 7. Close

- `docs/history/release.md` gets one line: date, version, what each store has, the commit. Close the plan tasks the release finished, commit and push.
- Reply in four lines at most: version and build; Android and iOS each as "live", "in review" or "waits for you"; the commit; what the owner has to press. Say "released" only of what customers can get.
