// asc-create-version.mjs — create the next App Store version record so a build
// can be attached to it.
//
// asc-attach-build.mjs and asc-version-notes.mjs both require a version record
// that can still be changed. After a release goes live nothing creates the next
// one, so "attach build 117 to 2.3.9" fails with "no App Store version 2.3.9"
// until someone clicks "+" in App Store Connect. This is that click. Idempotent:
// an existing record for the version is reported and left alone; a live one is
// an error (its build cannot change).
//
// Inputs (env): those of asc.mjs, and
//   ASC_VERSION   (versionString, e.g. "2.3.9").

import { APPLY, asc, findApp, need } from './asc.mjs'

const VERSION = need('ASC_VERSION')

const { id: appId } = await findApp()

const versions = await asc(
  `/apps/${appId}/appStoreVersions?limit=10&fields[appStoreVersions]=versionString,appStoreState,platform`,
)
const existing = (versions.data ?? []).find((v) => v.attributes?.versionString === VERSION)
if (existing) {
  const state = existing.attributes?.appStoreState
  if (['READY_FOR_SALE', 'REMOVED_FROM_SALE'].includes(state)) {
    throw new Error(`version ${VERSION} already exists and is ${state}`)
  }
  console.log(`✓ version ${VERSION} already exists [${state}] — nothing to create`)
  process.exit(0)
}

const editable = (versions.data ?? []).find((v) =>
  !['READY_FOR_SALE', 'REMOVED_FROM_SALE', 'DEVELOPER_REMOVED_FROM_SALE'].includes(
    v.attributes?.appStoreState,
  ),
)
if (editable) {
  throw new Error(
    `a pending version ${editable.attributes?.versionString} [${editable.attributes?.appStoreState}] already exists; ` +
      `Apple allows one editable version — rename it in App Store Connect or ship it first`,
  )
}

if (!APPLY) {
  console.log(`dry run: would create App Store version ${VERSION} (IOS) for app ${appId}`)
  console.log(`re-run with --yes to create it`)
  process.exit(0)
}

const created = await asc('/appStoreVersions', 'POST', {
  type: 'appStoreVersions',
  attributes: { versionString: VERSION, platform: 'IOS' },
  relationships: { app: { data: { type: 'apps', id: appId } } },
})
console.log(
  `✓ created version ${created.data?.attributes?.versionString} [${created.data?.attributes?.appStoreState}]`,
)
