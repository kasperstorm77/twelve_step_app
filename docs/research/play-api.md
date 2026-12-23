# Google Play Developer API

- **Track order.** A tester gets the build of the highest track they belong to: `internal`, closed (`alpha`), open (`beta`), production. A lower version code on a higher track leaves the store with nothing to offer, and every upload check still passes. `draft` and `halted` releases reach nobody.
- **A paused track looks live.** The API returns the last release of a paused track with status `completed`, so a read-back proves what is on a track, not that it is open.
- **Reading back.** A committed edit cannot be read. Open a new edit, read, and discard it.
- **Permissions show late.** `tracks.update` and `listings.update` answer 200; `edits.validate` or the commit then answers 403. Test tracks need "Release to testing tracks", the listing needs "Manage store presence", production needs "Release to production, exclude devices, and use Play App Signing", also for a draft.
- **First bundle.** A new app's first bundle is uploaded by hand in Play Console.
- **Version codes** are used once. A changed bundle needs a new build number.
- **Crash traces** need the R8 `mapping.txt` attached to the version code (`deobfuscationFiles.upload`).
- **Pictures** are replaced per language and type through `edits.images`. The longest side is at most twice the shortest, so an iPhone picture is cropped.
- **The privacy policy address** is not in the API; it is set in Play Console, App content.
- **Line breaks** in a listing are shown as sent, so `scripts/lib/store-listing.py` joins the document's wrapped lines.

Sources: [Android Publisher API](https://developers.google.com/android-publisher), and the answers the scripts in `scripts/` met; each script's header names its own.
