// asc-testflight-notes.mjs — set a TestFlight build's localized "What to Test"
// notes via the App Store Connect API, with NO manual paste in the Console.
//
// Why this exists: `xcrun altool` (app-specific-password auth) uploads the build
// but CANNOT set per-build localized notes. The App Store Connect API can — but it
// needs a token signed by a `.p8` key, which asc.mjs makes.
//
// One-time setup (the ONLY manual step — Apple requires it):
//   App Store Connect → Users and Access → Integrations → App Store Connect API →
//   generate a Team key with the "App Manager" role. Download AuthKey_<KEYID>.p8
//   (Apple lets you download it once), and note the Key ID + the Issuer ID.
//   Save the .p8 in local_files/ (git-ignored) and record the ids — see
//   upload-ipa-to-testflight.sh (--asc-key / --asc-key-id / --asc-issuer or the
//   ASC_KEY / ASC_KEY_ID / ASC_ISSUER_ID env vars).
//
// Inputs (env): those of asc.mjs (it writes without ASC_APPLY), and
//   ASC_BUILD_VERSION (CFBundleVersion — the pubspec build number, e.g. "106"),
//   ASC_NOTES_JSON ('{"en-GB":"…","da-DK":"…"}' — lifted from release.md).
//
// Flow: JWT → find the app by bundle id → poll for the just-uploaded build (it
// registers a few minutes after altool) → upsert the en-GB + da-DK
// betaBuildLocalizations `whatsNew`. Idempotent: re-running just re-PATCHes.

import { asc, findApp, need } from './asc.mjs'

const VERSION = need('ASC_BUILD_VERSION') // CFBundleVersion (the pubspec build number)
const NOTES = JSON.parse(need('ASC_NOTES_JSON')) // { "en-GB": "...", "da-DK": "..." }

// 1. App id by bundle id.
const { id: appId } = await findApp()

// 2. Poll for the uploaded build (it registers a few minutes after altool).
//    ASC's /builds filter[version] is the CFBundleVersion (the build number).
let buildId
for (let i = 0; i < 40; i++) {
  const builds = await asc(
    `/builds?filter[app]=${appId}&filter[version]=${encodeURIComponent(VERSION)}&limit=1`,
  )
  buildId = builds.data?.[0]?.id
  if (buildId) break
  console.log(`waiting for build ${VERSION} to register on App Store Connect… (${i + 1}/40)`)
  await new Promise((r) => setTimeout(r, 30000))
}
if (!buildId) throw new Error(`build ${VERSION} never appeared (still processing?) — re-run later`)
console.log(`build ${VERSION} → ${buildId}`)

// 3. Upsert the localized notes. Apple's locale for Danish is "da"; our release.md
//    block is tagged da-DK. Accept either if the build already carries it.
const existing = await asc(`/builds/${buildId}/betaBuildLocalizations?limit=200`)
const byLocale = {}
for (const l of existing.data || []) byLocale[l.attributes.locale] = l.id

const targets = [
  { locales: ['en-GB'], whatsNew: NOTES['en-GB'] },
  { locales: ['da', 'da-DK'], whatsNew: NOTES['da-DK'] },
]
for (const { locales, whatsNew } of targets) {
  if (!whatsNew) continue
  const present = locales.find((l) => byLocale[l])
  if (present) {
    await asc(`/betaBuildLocalizations/${byLocale[present]}`, 'PATCH', {
      type: 'betaBuildLocalizations', id: byLocale[present], attributes: { whatsNew },
    })
    console.log(`✓ updated ${present} notes`)
  } else {
    const locale = locales[0]
    await asc('/betaBuildLocalizations', 'POST', {
      type: 'betaBuildLocalizations',
      attributes: { locale, whatsNew },
      relationships: { build: { data: { type: 'builds', id: buildId } } },
    })
    console.log(`✓ created ${locale} notes`)
  }
}
console.log('✓ TestFlight "What to Test" notes set via the App Store Connect API — no manual paste.')
