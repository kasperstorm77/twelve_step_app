// asc-status.mjs — read-only: what state is the App Store version in, what
// build is attached, and what is still missing before it can be submitted.
//
// Inputs (env): those of asc.mjs.

import { asc, findApp } from './asc.mjs'

const app = await findApp()
console.log(`app: ${app.attributes?.name ?? '?'} (${app.id})`)

const versions = await asc(
  `/apps/${app.id}/appStoreVersions?limit=5&fields[appStoreVersions]=versionString,appStoreState,platform,createdDate`,
)
for (const v of versions.data ?? []) {
  const a = v.attributes ?? {}
  console.log(`\nversion ${a.versionString}  [${a.appStoreState}]  ${a.platform}`)

  // Which build is attached — an unattached version cannot be submitted.
  let build = null
  try {
    const b = await asc(`/appStoreVersions/${v.id}/build`)
    build = b.data?.attributes?.version ?? null
  } catch {
    /* no build relationship */
  }
  console.log(`  build attached: ${build ?? 'NONE — attach one before submitting'}`)

  // Per-locale copy + screenshot presence.
  const locs = await asc(`/appStoreVersions/${v.id}/appStoreVersionLocalizations?limit=20`)
  for (const loc of locs.data ?? []) {
    const la = loc.attributes ?? {}
    const missing = []
    if (!la.description?.trim()) missing.push('description')
    if (!la.whatsNew?.trim()) missing.push('whatsNew')
    let shots = 0
    try {
      const sets = await asc(`/appStoreVersionLocalizations/${loc.id}/appScreenshotSets?limit=20`)
      for (const set of sets.data ?? []) {
        const s = await asc(`/appScreenshotSets/${set.id}/appScreenshots?limit=20`)
        shots += (s.data ?? []).length
      }
    } catch {
      /* ignore */
    }
    if (shots === 0) missing.push('screenshots')
    console.log(
      `  ${la.locale}: ${shots} screenshot(s), keywords=${JSON.stringify(la.keywords ?? '')}` +
        (missing.length ? `  ← missing: ${missing.join(', ')}` : ''),
    )
  }
}
