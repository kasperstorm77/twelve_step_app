// asc-listing.mjs — compare the App Store page with the reviewed copy, and
// write what may change.
//
// Apple keeps the page in two places. The name, subtitle and privacy policy
// address hang on an `appInfo`, the texts on an `appStoreVersion`. Each usually
// exists twice: the live one, which is frozen, and one being prepared for the
// next version. Only the promotional text of a live version can be changed.
//
// Inputs (env): ASC_KEY (path to .p8), ASC_KEY_ID, ASC_ISSUER_ID,
//   ASC_BUNDLE_ID (default dk.stormstyrken.twelvestepsapp),
//   ASC_LISTING    (JSON from store-listing.py --store app-store),
//   ASC_APPLY      ("1" to write; anything else only reports).
//
// Dependency-free: Node 18+, same ES256 JWT as asc-testflight-notes.mjs.

import crypto from 'node:crypto'
import fs from 'node:fs'

const need = (k) => {
  const v = process.env[k]
  if (!v) {
    console.error(`asc-listing: missing ${k}`)
    process.exit(2)
  }
  return v
}
const KEY_PATH = need('ASC_KEY')
const KEY_ID = need('ASC_KEY_ID')
const ISSUER = need('ASC_ISSUER_ID')
const BUNDLE_ID = process.env.ASC_BUNDLE_ID || 'dk.stormstyrken.twelvestepsapp'
const WANT = JSON.parse(need('ASC_LISTING'))
const APPLY = process.env.ASC_APPLY === '1'

const b64url = (buf) =>
  Buffer.from(buf).toString('base64').replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')

function makeJwt() {
  const header = b64url(JSON.stringify({ alg: 'ES256', kid: KEY_ID, typ: 'JWT' }))
  const now = Math.floor(Date.now() / 1000)
  const payload = b64url(
    JSON.stringify({ iss: ISSUER, iat: now, exp: now + 1200, aud: 'appstoreconnect-v1' }),
  )
  const input = `${header}.${payload}`
  const key = fs.readFileSync(KEY_PATH, 'utf8')
  const sig = crypto.sign('SHA256', Buffer.from(input), { key, dsaEncoding: 'ieee-p1363' })
  return `${input}.${b64url(sig)}`
}

const TOKEN = makeJwt()
const API = 'https://api.appstoreconnect.apple.com/v1'
async function asc(path, opts = {}) {
  const r = await fetch(path.startsWith('http') ? path : `${API}${path}`, {
    ...opts,
    headers: {
      Authorization: `Bearer ${TOKEN}`,
      'Content-Type': 'application/json',
      ...(opts.headers || {}),
    },
  })
  const text = await r.text()
  if (!r.ok) {
    throw new Error(`ASC ${opts.method || 'GET'} ${path} → ${r.status}: ${text.slice(0, 500)}`)
  }
  return text ? JSON.parse(text) : {}
}

const apps = await asc(`/apps?filter[bundleId]=${encodeURIComponent(BUNDLE_ID)}&limit=1`)
const appId = apps.data?.[0]?.id
if (!appId) throw new Error(`no app found for bundleId ${BUNDLE_ID}`)
console.log(`app ${BUNDLE_ID} → ${appId}`)

// Only a version nobody at Apple holds is written. One that is waiting, in
// review or approved keeps its texts; an older, replaced one is not looked at.
const EDITABLE = [
  'PREPARE_FOR_SUBMISSION',
  'DEVELOPER_REJECTED',
  'REJECTED',
  'METADATA_REJECTED',
  'INVALID_BINARY',
]
const LIVE = 'READY_FOR_SALE'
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
  await asc(`/${type}/${loc.id}`, {
    method: 'PATCH',
    body: JSON.stringify({ data: { type, id: loc.id, attributes: patch } }),
  })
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
