// asc-submit-review.mjs — send the prepared App Store version to App Review.
//
// Refuses unless the version can be changed, holds the expected build, and has
// a description, notes and pictures for iPhone and iPad in every language. A
// version Apple sent back goes in its own submission again: Apple refuses it in
// a new one.
//
// Inputs (env): those of asc.mjs, and
//   ASC_VERSION   (versionString, e.g. "2.3.5"),
//   ASC_BUILD     (CFBundleVersion, e.g. "113").

import { APPLY, EDITABLE, asc as call, findApp, need } from './asc.mjs'

const VERSION = need('ASC_VERSION')
const BUILD = need('ASC_BUILD')
const LOCALES = ['en-GB', 'da']

const asc = async (...args) => (await call(...args)).data
const stop = (lines) => {
  for (const line of [lines].flat()) console.error(`  ✗ ${line}`)
  console.error('Stopped.')
  process.exit(1)
}

// ─── the version ─────────────────────────────────────────────────────────────
const { id: appId } = await findApp()
const versions = await asc(`/apps/${appId}/appStoreVersions?filter[platform]=IOS&limit=50`)
const version = versions.find((v) => v.attributes.versionString === VERSION)
if (!version) stop(`no App Store version ${VERSION}: run create-appstore-version.sh`)
const { appStoreState: state, releaseType } = version.attributes
console.log(`version ${VERSION} [${state}]`)
// READY_FOR_REVIEW is a version put in a submission that was never sent.
if (![...EDITABLE, 'READY_FOR_REVIEW'].includes(state)) stop(`${VERSION} is ${state}: it is already at Apple or on sale`)

// ─── what is missing ─────────────────────────────────────────────────────────
const missing = []
const build = await asc(`/appStoreVersions/${version.id}/build`)
const buildNumber = build?.attributes.version
console.log(`build ${buildNumber ?? 'none'} (${build?.attributes.processingState ?? '-'})`)
if (buildNumber !== BUILD) missing.push(`build ${BUILD} is not attached: run attach-appstore-build.sh`)
else if (build.attributes.processingState !== 'VALID') missing.push(`build ${BUILD} is not VALID yet`)

const texts = await asc(`/appStoreVersions/${version.id}/appStoreVersionLocalizations?limit=50`)
for (const locale of LOCALES) {
  if (!texts.some((l) => l.attributes.locale === locale)) missing.push(`${locale}: no texts`)
}
for (const { id, attributes } of texts) {
  const { locale, description, whatsNew } = attributes
  console.log(`${locale} notes: ${whatsNew?.trim() || 'none'}`)
  if (!description?.trim()) missing.push(`${locale}: no description`)
  if (!whatsNew?.trim()) missing.push(`${locale}: no notes, run set-appstore-release-notes.sh`)
  const count = { IPHONE: 0, IPAD: 0 }
  for (const set of await asc(`/appStoreVersionLocalizations/${id}/appScreenshotSets?limit=50`)) {
    const device = set.attributes.screenshotDisplayType.includes('IPAD') ? 'IPAD' : 'IPHONE'
    for (const { attributes: shot } of await asc(`/appScreenshotSets/${set.id}/appScreenshots?limit=50`)) {
      count[device] += 1
      const delivery = shot.assetDeliveryState?.state
      if (delivery !== 'COMPLETE') missing.push(`${locale}: picture ${shot.fileName} is ${delivery}`)
    }
  }
  console.log(`${locale} pictures: ${count.IPHONE} iPhone, ${count.IPAD} iPad`)
  for (const device in count) if (!count[device]) missing.push(`${locale}: no ${device} pictures`)
}

// ─── the submission ──────────────────────────────────────────────────────────
const submissions = await asc(
  `/reviewSubmissions?filter[app]=${appId}&filter[platform]=IOS&filter[state]=READY_FOR_REVIEW,UNRESOLVED_ISSUES&limit=50`,
)
const holds = (item) => item.relationships?.appStoreVersion?.data?.id === version.id
let submission
let items = []
for (const candidate of submissions) {
  const held = await asc(`/reviewSubmissions/${candidate.id}/items?include=appStoreVersion&limit=50`)
  if (held.some(holds)) [submission, items] = [candidate, held]
  else if (!submission && candidate.attributes.state === 'READY_FOR_REVIEW') [submission, items] = [candidate, held]
}
if (items.some((item) => !holds(item))) missing.push('the open submission holds something else: see App Store Connect')
const sentBack = submission?.attributes.state === 'UNRESOLVED_ISSUES'
if (missing.length) stop(missing)

console.log(`goes on sale: by itself once Apple approves it${releaseType === 'AFTER_APPROVAL' ? '' : `, no longer ${releaseType}`}`)
console.log(sentBack ? 'submission: the one Apple sent back' : `submission: ${submission ? 'the open one' : 'a new one'}`)
if (!APPLY) {
  console.log(`would submit ${VERSION} (${BUILD}) for review — dry run`)
  process.exit(0)
}

if (releaseType !== 'AFTER_APPROVAL') {
  await asc(`/appStoreVersions/${version.id}`, 'PATCH', {
    type: 'appStoreVersions', id: version.id, attributes: { releaseType: 'AFTER_APPROVAL' },
  })
}
submission ??= await asc('/reviewSubmissions', 'POST', {
  type: 'reviewSubmissions',
  attributes: { platform: 'IOS' },
  relationships: { app: { data: { type: 'apps', id: appId } } },
})
if (sentBack) {
  for (const { id } of items) {
    await asc(`/reviewSubmissionItems/${id}`, 'PATCH', { type: 'reviewSubmissionItems', id, attributes: { resolved: true } })
  }
} else if (!items.length) {
  await asc('/reviewSubmissionItems', 'POST', {
    type: 'reviewSubmissionItems',
    relationships: {
      reviewSubmission: { data: { type: 'reviewSubmissions', id: submission.id } },
      appStoreVersion: { data: { type: 'appStoreVersions', id: version.id } },
    },
  })
}
await asc(`/reviewSubmissions/${submission.id}`, 'PATCH', {
  type: 'reviewSubmissions', id: submission.id, attributes: { submitted: true },
})

const after = (await asc(`/appStoreVersions/${version.id}`)).attributes
console.log(`read back: version ${VERSION} is ${after.appStoreState}, release ${after.releaseType}`)
if (!['WAITING_FOR_REVIEW', 'IN_REVIEW'].includes(after.appStoreState) || after.releaseType !== 'AFTER_APPROVAL') {
  stop('Apple does not show it as submitted: see App Store Connect before you run this again')
}
