// asc.mjs — what every asc-*.mjs shares: the inputs, the signed-in call to the
// App Store Connect API, and which version may be written.
//
// Inputs (env): ASC_KEY (path to .p8), ASC_KEY_ID, ASC_ISSUER_ID,
//   ASC_BUNDLE_ID (default dk.stormstyrken.twelvestepsapp),
//   ASC_APPLY     ("1" to write; anything else is a dry run).
//
// Dependency-free: Node 18+, zero npm.

import crypto from 'node:crypto'
import fs from 'node:fs'
import path from 'node:path'

export const need = (k) => {
  const v = process.env[k]
  if (!v) {
    console.error(`${path.basename(process.argv[1], '.mjs')}: missing ${k}`)
    process.exit(2)
  }
  return v
}
const KEY_PATH = need('ASC_KEY')
const KEY_ID = need('ASC_KEY_ID')
const ISSUER = need('ASC_ISSUER_ID')
export const BUNDLE_ID = process.env.ASC_BUNDLE_ID || 'dk.stormstyrken.twelvestepsapp'
export const APPLY = process.env.ASC_APPLY === '1'

const b64url = (data) => Buffer.from(data).toString('base64url')

// Apple refuses a token that lives longer than 20 minutes, and waiting for a
// build takes that long, so a token is replaced before it runs out.
let token
let signedAt = 0
function bearer() {
  const now = Math.floor(Date.now() / 1000)
  if (now - signedAt > 900) {
    const input = `${b64url(JSON.stringify({ alg: 'ES256', kid: KEY_ID, typ: 'JWT' }))}.${b64url(
      JSON.stringify({ iss: ISSUER, iat: now, exp: now + 1200, aud: 'appstoreconnect-v1' }),
    )}`
    // ieee-p1363 is the raw 64-byte r‖s that ES256 wants.
    const key = { key: fs.readFileSync(KEY_PATH, 'utf8'), dsaEncoding: 'ieee-p1363' }
    token = `${input}.${b64url(crypto.sign('SHA256', Buffer.from(input), key))}`
    signedAt = now
  }
  return token
}

/** Calls the API and returns the parsed answer; `data` is sent as `{ data }`. */
export async function asc(path, method = 'GET', data) {
  const r = await fetch(`https://api.appstoreconnect.apple.com/v1${path}`, {
    method,
    headers: { Authorization: `Bearer ${bearer()}`, 'Content-Type': 'application/json' },
    body: data && JSON.stringify({ data }),
  })
  const text = await r.text()
  if (!r.ok) throw new Error(`ASC ${method} ${path} → ${r.status}: ${text.slice(0, 500)}`)
  return text ? JSON.parse(text) : {}
}

export async function findApp() {
  const app = (await asc(`/apps?filter[bundleId]=${encodeURIComponent(BUNDLE_ID)}&limit=1`)).data?.[0]
  if (!app) throw new Error(`no app for ${BUNDLE_ID}`)
  return app
}

// Only a version nobody at Apple holds is written. One that is waiting, in
// review, approved or on sale keeps what it has.
export const EDITABLE = [
  'PREPARE_FOR_SUBMISSION',
  'DEVELOPER_REJECTED',
  'REJECTED',
  'METADATA_REJECTED',
  'INVALID_BINARY',
]

/** The version named `versionString`; throws unless it may be written. */
export async function editableVersion(appId, versionString) {
  const versions = await asc(
    `/apps/${appId}/appStoreVersions?limit=10&fields[appStoreVersions]=versionString,appStoreState`,
  )
  const version = (versions.data ?? []).find((v) => v.attributes?.versionString === versionString)
  if (!version) throw new Error(`no App Store version ${versionString}`)
  const state = version.attributes?.appStoreState
  if (!EDITABLE.includes(state)) {
    throw new Error(`version ${versionString} is ${state}: it is at Apple or on sale and cannot be changed`)
  }
  return version
}
