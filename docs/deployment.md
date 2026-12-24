# Deployment

How the app is set up and reaches people. The steps of a release are in the [`release` skill](../.agents/skills/release/SKILL.md).

## Where the app goes

| Platform | Store | Identity | Steps on the way |
| --- | --- | --- | --- |
| Android | Google Play, production | `dk.stormstyrken.twelvestepsapp` | the closed track `alpha` |
| iPhone and iPad | App Store | the same bundle id, app 6756220504 | TestFlight, group *Internal Testing* |

macOS, Windows and Linux build from the same code and are not in a store. The app speaks English and Danish in both stores: `en-GB` and `da-DK`, where Apple's name for Danish is `da`.

`version: X.Y.Z+BUILD` in `pubspec.yaml` is the version everywhere. Both stores tell builds apart by `BUILD`, which rises with every upload.

## A new machine

1. `flutter create --platforms=android,ios .`, then `git checkout -- android ios` to get the tracked settings back.
2. Fill `local_files/`: `bash local_files/pack.sh unpack <archive>` with an archive made by `pack.sh pack` on the old machine.
3. `flutter pub get`, `dart run build_runner build --delete-conflicting-outputs`, `dart run flutter_launcher_icons`.

The cross-app check needs the sibling checkout `../emotional_sobriety`, or `--peer PATH`.

## Keys and passwords

All in `local_files/`, which Git ignores apart from its README and `pack.sh`.

| File | For |
| --- | --- |
| `my-release-key.jks`, `key.properties` | Signing the Android release. Without this key the app on Play can never be updated |
| `debug.keystore` | Android debug builds; its fingerprint is registered for Google sign-in |
| `google-services_debug.json`, `google-services_release.json` | Nothing in the build reads them |
| `play-service-account.json` | The Play scripts |
| `AuthKey_<KEYID>.p8`, `asc_issuer` | The App Store Connect scripts |
| `app_sp_pw` | Uploading to Apple |
| `desktop_oauth_config.dart` | Google sign-in on desktop; a link in `lib/shared/services/google_drive/` points to it |

The Play service account needs three permissions for this app, in Play Console under Users & permissions: "Release to testing tracks", "Manage store presence", and "Release to production, exclude devices, and use Play App Signing". The App Store key is a team key with the role App Manager. Xcode signs automatically with the team that owns the app.

## Android build

`scripts/build-aab.sh` builds the bundle and checks that the release key signed it. The release build is shrunk with R8 (keep rules in `android/app/proguard-rules.pro`), and the upload script sends its `mapping.txt` along, so Play can read crash reports. The manifest removes `MANAGE_EXTERNAL_STORAGE` and `USE_EXACT_ALARM`, which packages could bring in, and asks for `SCHEDULE_EXACT_ALARM` [ADR-0011].

We upload with our own release key, and Google Play signs what people get with a key Google holds. The owner chose to keep it so. The app is in production, so only Play's "Upgrade key" could bring our own key, and Android 12 and older would not get it.

## iOS build

`scripts/upload-ipa-to-testflight.sh --build` builds, checks the signature, uploads and sets the TestFlight notes. The lowest iOS version is 15.0. `ITSAppUsesNonExemptEncryption` is false in `Info.plist`, so Apple does not ask about encryption.

## Google sign-in clients

They are in the Google Cloud project "12 steps app", whose id is `mobile-app-drive-sync`, with the Drive API enabled.

- **Android** is known by package name and key fingerprint. The code holds nothing. There is one client per signing key: "12 step app - play sha1" for what Google Play delivers, "Mobile - 12 steps app - release" for a release build installed by hand, and "Mobile - 12 steps app - debug - Linux" for `local_files/debug.keystore`, on every machine.
- **iOS** uses the client `628217349107-2u1kqe686mqd9a2mncfs4hr9sgmq4f9k.apps.googleusercontent.com`, in `mobile_google_auth_service.dart` and, reversed, as the URL scheme in `ios/Runner/Info.plist`. A new bundle id needs both, and the client in the console, changed.
- **Desktop** uses a client of the type *Desktop app*. Copy `desktop_oauth_config.dart.template` to `local_files/desktop_oauth_config.dart`, fill in id and secret, and link it into `lib/shared/services/google_drive/`.
- **The sign-in page** shows the name, home page and policy from Google Auth Platform, Branding. After a change there, press "Verify branding" and then "Publish branding"; before that people see the old page. The domain `storm-ish.dk` is proven to Google by a TXT record.
- **Aften Status** has a project of its own and needs nothing in this one. The hidden Drive folder of someone who used it up to 1.3.3 may still hold its old files, named `aften_status_…`: leave them alone.

| Desktop sign-in says | Cause |
| --- | --- |
| Invalid client | A wrong id or secret |
| Access blocked | The Drive API is off |
| redirect_uri_mismatch | The client is of the type Web application |

## Store pages

The name is "12 Steps App" in English and "12 Trins App" in Danish in both stores [ADR-0009]. All texts are in [PLAY_STORE_DESCRIPTIONS.md](play_store-retain/PLAY_STORE_DESCRIPTIONS.md), and both stores get the same description. Each script first shows what is live against the document; only the commands with `--yes` change a page:

| Store | Script | Can change |
| --- | --- | --- |
| Google Play | `scripts/publish-play-listing.sh --dry-run`, then `--yes` | at any time; `--pictures <folder>` replaces the pictures and `--remove <language>/<type>` empties a set |
| App Store | `scripts/publish-appstore-listing.sh`, then `--yes` | the promotional text at any time; name, subtitle, policy address, description and keywords only on a version that is being prepared |

By hand: the pictures in App Store Connect, and the policy address of Google Play in Play Console, App content. `scripts/appstore-status.sh` shows what a submission would contain, and `scripts/submit-appstore-version.sh` sends it to Apple.

The privacy policy is the page <https://storm-ish.dk/twelve-steps/privacy.html>, in English and Danish; Data Management links to it. A change in what the app stores or sends changes that page too.

## Store pictures

Seven per language, one per tool, in the order of the bullets in the store text, and the same in both stores. They come from demo data on a connected iPhone and iPad, so no one's own notes are shown. The device must not hold anyone's own data in this app, because the demo data replaces it.

```bash
dart run tool/seed_demo_data.dart /tmp/demo_hive
```

```bash
dart run tool/seed_demo_data.dart /tmp/demo_hive_da da
```

1. Build and install the picture version: `flutter build ios --release -t tool/store_pictures.dart`, then `xcrun devicectl device install app`. It opens the seven tools in order, eight seconds each, and neither asks about notifications nor sets a reminder.
2. Copy one folder into the app's `Documents` with `xcrun devicectl device copy to --domain-type appDataContainer`, start the app, and take pictures with `xcrun devicectl device capture screenshot` for one round. Stop the app before the other language is copied in, or it stops at the start.
3. For a ritual in progress, run `dart run tool/set_demo_settings.dart <folder> morning_ritual [da]` before copying.
4. Remove the status bar and set the size: 1290×2796 for the App Store, 1206×2412 for Play, and 2752×2064 for the iPad on its side, whose pictures come out rotated.
5. Empty `Documents` and install the normal build again before the app is started there, or it schedules the demo reminders.

The pictures are not in Git.
