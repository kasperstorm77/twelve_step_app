// asc-listing.mjs — compare the App Store page with the reviewed copy, and
// write what may change.
//
// Apple keeps the page in two places. The name, subtitle and privacy policy
// address hang on an `appInfo`, the texts on an `appStoreVersion`. Each usually
// exists twice: the live one, which is frozen, and one being prepared for the
// next version. Only the promotional text of a live version can be changed.
//
// Inputs (env): those of asc.mjs, and
//   ASC_LISTING   (JSON from store-listing.py --store app-store).

import { APPLY, BUNDLE_ID, EDITABLE, asc, findApp, need } from './asc.mjs'

const WANT = JSON.parse(need('ASC_LISTING'))

const { id: appId } = await findApp()
console.log(`app ${BUNDLE_ID} → ${appId}`)

const LIVE = 'READY_FOR_SALE'
// An older, replaced version is not looked at.
const PAST = /^(REPLACED_WITH_NEW_(VERSION|INFO)|(DEVELOPER_)?REMOVED_FROM_SALE)$/
let changed = 0
let frozen = 0
let differs = 0
let missing = 0

function checkLocales(locs) {
  const found = locs.map((loc) => loc.attributes.locale)
  for (const locale of Object.keys(WANT).filter((l) => !found.includes(l))) {
    console.log(`  ${locale}: MISSING on this page; add the language in App Store Connect`)
    missing++
  }
}

async function compare(type, state, loc, fields, always = []) {
  const { locale } = loc.attributes
  const want = WANT[locale]
  if (!want) {
    console.log(`  ${locale}: not in the copy, left alone`)
    return
  }
  const patch = {}
  for (const field of fields) {
    const now = loc.attributes[field] ?? ''
    if (now === want[field]) {
      console.log(`  ${locale} ${field}: the same`)
      continue
    }
    differs++
    const open = EDITABLE.includes(state) || (state === LIVE && always.includes(field))
    console.log(`  ${locale} ${field}: differs${open ? '' : ' (frozen on this version)'}`)
    console.log(`    now:  ${JSON.stringify(now)}`)
    console.log(`    copy: ${JSON.stringify(want[field])}`)
    if (open) patch[field] = want[field]
    else frozen++
  }
  if (!APPLY || Object.keys(patch).length === 0) return
  await asc(`/${type}/${loc.id}`, 'PATCH', { type, id: loc.id, attributes: patch })
  // Read back rather than trusting the 200.
  const after = await asc(`/${type}/${loc.id}`)
  for (const field of Object.keys(patch)) {
    if (after.data?.attributes?.[field] !== patch[field]) {
      throw new Error(`${locale} ${field}: read back something else than was sent`)
    }
    console.log(`  ${locale} ${field}: written and read back`)
    changed++
  }
}

const infos = await asc(`/apps/${appId}/appInfos?limit=20`)
for (const info of infos.data ?? []) {
  const state = info.attributes?.appStoreState ?? info.attributes?.state ?? 'UNKNOWN'
  if (PAST.test(state)) continue
  console.log(`\napp information [${state}]`)
  const locs = await asc(`/appInfos/${info.id}/appInfoLocalizations?limit=50`)
  checkLocales(locs.data ?? [])
  for (const loc of locs.data ?? []) {
    await compare('appInfoLocalizations', state, loc, ['name', 'subtitle', 'privacyPolicyUrl'])
  }
}

// The newest version, and the live one under it while a new one is prepared.
const versions = await asc(
  `/apps/${appId}/appStoreVersions?limit=10&fields[appStoreVersions]=versionString,appStoreState,createdDate`,
)
// Apple leaves READY_FOR_SALE on every version that was ever sold, so only the
// newest of them is the live one.
const newestFirst = (versions.data ?? [])
  .filter((v) => !PAST.test(v.attributes.appStoreState))
  .sort((a, b) => Date.parse(b.attributes.createdDate) - Date.parse(a.attributes.createdDate))
const live = newestFirst.find((v) => v.attributes.appStoreState === LIVE)
const current = newestFirst.filter((v) => v === live || v.attributes.appStoreState !== LIVE)
if (current.length === 0) throw new Error('no current App Store version found')
for (const version of current) {
  const { versionString, appStoreState } = version.attributes
  console.log(`\nversion ${versionString} [${appStoreState}]`)
  const locs = await asc(`/appStoreVersions/${version.id}/appStoreVersionLocalizations?limit=20`)
  checkLocales(locs.data ?? [])
  for (const loc of locs.data ?? []) {
    await compare(
      'appStoreVersionLocalizations',
      appStoreState,
      loc,
      ['description', 'keywords', 'promotionalText'],
      ['promotionalText'],
    )
  }
}

console.log(`\ndiffers: ${differs}, of them frozen: ${frozen}, written: ${changed}, languages missing: ${missing}`)
if (missing > 0) process.exit(1)
