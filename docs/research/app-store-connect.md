# App Store Connect

- **Uploaded is not attached.** A build in TestFlight is not on the App Store version. That is a separate link, and it decides what reviewers and customers get.
- **Uploaded is not installable.** A valid build reaches testers only through a group. The internal group *Internal Testing* has access to all builds and needs no beta review.
- **The next version is not created.** After a version goes on sale, nothing makes the next record; attaching a build and writing notes fail until it exists. Only one version can be edited at a time.
- **Two kinds of notes.** TestFlight's "What to Test" and the store page's "What's New" are different fields.
- **The name of a version on sale is frozen.** A new name comes with the next version.
- **Screenshots.** `APP_IPHONE_67` (1290×2796) is the largest phone size the API takes. A picture from a 6.9-inch simulator (1320×2868) is scaled to 1290 wide and cropped to 2796.
- **The list of languages** follows the `.lproj` folders in the app, each with at least one text. `CFBundleLocalizations` beside a lone `Base.lproj` did not count: Apple read `en` from build 120, and `da` and `en` from 121, which has both folders. `GET /builds?include=buildBundles` gives it as `locales`, minutes after the upload.
- **Danish** is `da` at Apple and `da-DK` at Play.

Sources: [App Store Connect API](https://developer.apple.com/documentation/appstoreconnectapi), and the scripts in `scripts/lib/asc-*.mjs`.
