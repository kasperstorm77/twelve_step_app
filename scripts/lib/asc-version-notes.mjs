// asc-version-notes.mjs — set the App Store *version's* "What's New" per locale.
//
// Not to be confused with asc-testflight-notes.mjs, which sets a TestFlight
// BUILD's "What to Test" (betaBuildLocalizations). This one writes
// appStoreVersionLocalizations.whatsNew — the release notes the public sees on
// the store page. Nothing was writing it, so it drifted: the Danish locale
// carried the English notes and en-GB carried none at all, while both
// descriptions were correctly localized. A store page in one language with
// release notes in another is exactly the kind of mixture nobody catches from
// the upload output.
//
// Locales: release.md is tagged en-GB / da-DK; App Store Connect uses whatever
// localizations the version actually has (here `en-GB` and `da`). Matching is
// by language prefix so da-DK → da.
//
// Inputs (env): those of asc.mjs, and
//   ASC_VERSION   (versionString to target, e.g. "2.3.5"),
//   ASC_NOTES_JSON ('{"en-GB":"…","da-DK":"…"}').

import { APPLY, asc, editableVersion, findApp, need } from './asc.mjs'

const VERSION = need('ASC_VERSION')
const NOTES = JSON.parse(need('ASC_NOTES_JSON'))

const { id: appId } = await findApp()
const version = await editableVersion(appId, VERSION)
console.log(`version ${VERSION} [${version.attributes.appStoreState}] → ${version.id}`)

// Match release.md's tags to the version's actual locales by language prefix.
const lang = (l) => l.toLowerCase().split('-')[0]
const noteFor = (locale) => {
  if (NOTES[locale] != null) return NOTES[locale]
  const hit = Object.keys(NOTES).find((k) => lang(k) === lang(locale))
  return hit ? NOTES[hit] : null
}

const locs = await asc(`/appStoreVersions/${version.id}/appStoreVersionLocalizations?limit=20`)
let changed = 0
for (const loc of locs.data ?? []) {
  const locale = loc.attributes?.locale
  const want = noteFor(locale)
  if (want == null) {
    console.log(`  ${locale}: no notes in release.md for this locale — left alone`)
    continue
  }
  if (loc.attributes?.whatsNew === want) {
    console.log(`  ${locale}: already correct`)
    continue
  }
  if (!APPLY) {
    console.log(`  ${locale}: would set (${want.length} chars) — dry run`)
    continue
  }
  await asc(`/appStoreVersionLocalizations/${loc.id}`, 'PATCH', {
    type: 'appStoreVersionLocalizations', id: loc.id, attributes: { whatsNew: want },
  })
  const after = await asc(`/appStoreVersionLocalizations/${loc.id}`)
  if (after.data?.attributes?.whatsNew !== want) {
    throw new Error(`${locale}: read back did not match what was sent`)
  }
  console.log(`  ${locale}: set and verified (${want.length} chars)`)
  changed++
}
console.log(`\nchanged: ${changed}`)
