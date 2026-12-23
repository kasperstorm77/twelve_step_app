// asc-attach-build.mjs — point an App Store version at a specific build.
//
// This is the gap that let a stale binary sit in front of a submission: the
// pending version was still attached to build 108 while TestFlight had 112, and
// nothing in the tooling showed it. Uploading to TestFlight does NOT attach the
// build to the version — that is a separate relationship, and it is the one
// that decides what reviewers and the public actually get.
//
// Inputs (env): those of asc.mjs, and
//   ASC_VERSION   (versionString, e.g. "2.3.5"),
//   ASC_BUILD     (CFBundleVersion, e.g. "113").

import { APPLY, asc, editableVersion, findApp, need } from './asc.mjs'

const VERSION = need('ASC_VERSION')
const BUILD = need('ASC_BUILD')

const { id: appId } = await findApp()
const version = await editableVersion(appId, VERSION)

const builds = await asc(
  `/builds?filter[app]=${appId}&filter[version]=${encodeURIComponent(BUILD)}&limit=1`,
)
const build = builds.data?.[0]
if (!build) {
  throw new Error(
    `build ${BUILD} not found — Apple may still be processing it; wait and re-run`,
  )
}
const processing = build.attributes?.processingState
console.log(`version ${VERSION} [${version.attributes.appStoreState}]  ←  build ${BUILD} (${processing})`)
if (processing && processing !== 'VALID') {
  throw new Error(`build ${BUILD} is ${processing}, not VALID — wait for processing to finish`)
}

let current = null
try {
  current = (await asc(`/appStoreVersions/${version.id}/build`)).data?.attributes?.version ?? null
} catch {
  /* none attached */
}
console.log(`  currently attached: ${current ?? 'none'}`)
if (current === BUILD) {
  console.log('  already correct')
  process.exit(0)
}
if (!APPLY) {
  console.log(`  would attach build ${BUILD} — dry run`)
  process.exit(0)
}

await asc(`/appStoreVersions/${version.id}/relationships/build`, 'PATCH', {
  type: 'builds', id: build.id,
})
const after = (await asc(`/appStoreVersions/${version.id}/build`)).data?.attributes?.version
if (after !== BUILD) throw new Error(`read back build ${after}, expected ${BUILD}`)
console.log(`  attached and verified: build ${after}`)
