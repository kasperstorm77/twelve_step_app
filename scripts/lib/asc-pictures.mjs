// asc-pictures.mjs — compare the pictures of an App Store version with a folder
// of files, and replace those that differ.
//
// A picture is the same when Apple holds the file's MD5 at its place. A set that
// differs is emptied and sent again whole: Apple takes ten to a set, so the old
// and the new do not fit side by side.
//
// Inputs (env): those of asc.mjs, and
//   ASC_VERSION   (X.Y.Z),
//   ASC_PICTURES  (folder with app-store-iphone/<language>/*.png and
//                  app-store-ipad/<language>/*.png, shown in the order of names).

import crypto from 'node:crypto'
import fs from 'node:fs'
import path from 'node:path'

import { APPLY, asc, editableVersion, findApp, need } from './asc.mjs'

const VERSION = need('ASC_VERSION')
const FOLDER = need('ASC_PICTURES')
const DEVICES = {
  'app-store-iphone': { type: 'APP_IPHONE_67', width: 1290, height: 2796 },
  'app-store-ipad': { type: 'APP_IPAD_PRO_3GEN_129', width: 2752, height: 2064 },
}
const MOST = 10

/** The files of one set, each checked before anything is written. */
function read(device, locale) {
  const { width, height } = DEVICES[device]
  const folder = path.join(FOLDER, device, locale)
  const names = fs.existsSync(folder) ? fs.readdirSync(folder).filter((n) => n.endsWith('.png')).sort() : []
  if (names.length === 0 || names.length > MOST) {
    throw new Error(`${folder}: ${names.length} pictures; it takes 1 to ${MOST}`)
  }
  return names.map((name) => {
    const bytes = fs.readFileSync(path.join(folder, name))
    // The width, height and colour type of a PNG lie in its first 26 bytes.
    const size = [bytes.readUInt32BE(16), bytes.readUInt32BE(20)]
    if (size[0] !== width || size[1] !== height) {
      throw new Error(`${folder}/${name} is ${size.join('×')}, not ${width}×${height}`)
    }
    if (bytes[25] !== 2) throw new Error(`${folder}/${name} is not a PNG without transparency`)
    return { name, bytes, md5: crypto.createHash('md5').update(bytes).digest('hex') }
  })
}

const held = async (set) => (await asc(`/appScreenshotSets/${set}/appScreenshots?limit=50`)).data ?? []
const sums = (shots) => shots.map((s) => s.attributes?.sourceFileChecksum).join(' ')

async function send(set, { name, bytes, md5 }) {
  const shot = (
    await asc('/appScreenshots', 'POST', {
      type: 'appScreenshots',
      attributes: { fileName: name, fileSize: bytes.length },
      relationships: { appScreenshotSet: { data: { type: 'appScreenshotSets', id: set } } },
    })
  ).data
  for (const part of shot.attributes.uploadOperations ?? []) {
    const r = await fetch(part.url, {
      method: part.method,
      headers: Object.fromEntries(part.requestHeaders.map((h) => [h.name, h.value])),
      body: bytes.subarray(part.offset, part.offset + part.length),
    })
    if (!r.ok) throw new Error(`${name}: the upload answered ${r.status}`)
  }
  await asc(`/appScreenshots/${shot.id}`, 'PATCH', {
    type: 'appScreenshots',
    id: shot.id,
    attributes: { uploaded: true, sourceFileChecksum: md5 },
  })
  return shot.id
}

/** Waits until Apple has worked on every picture of [set]. */
async function finished(set, label) {
  for (let i = 0; i < 60; i++) {
    const shots = await held(set)
    const states = shots.map((s) => s.attributes?.assetDeliveryState)
    const failed = states.find((s) => s?.state === 'FAILED')
    if (failed) throw new Error(`${label}: Apple refused a picture: ${JSON.stringify(failed.errors)}`)
    if (states.every((s) => s?.state === 'COMPLETE')) return shots
    await new Promise((done) => setTimeout(done, 5000))
  }
  throw new Error(`${label}: Apple is still working on the pictures; run this again to compare`)
}

async function replace(loc, device, old, files, label) {
  const { type } = DEVICES[device]
  const set =
    old?.id ??
    (
      await asc('/appScreenshotSets', 'POST', {
        type: 'appScreenshotSets',
        attributes: { screenshotDisplayType: type },
        relationships: {
          appStoreVersionLocalization: { data: { type: 'appStoreVersionLocalizations', id: loc.id } },
        },
      })
    ).data.id
  for (const shot of await held(set)) await asc(`/appScreenshots/${shot.id}`, 'DELETE')
  const ids = []
  for (const file of files) ids.push(await send(set, file))
  await asc(
    `/appScreenshotSets/${set}/relationships/appScreenshots`,
    'PATCH',
    ids.map((id) => ({ type: 'appScreenshots', id })),
  )
  const now = await finished(set, label)
  if (sums(now) !== files.map((f) => f.md5).join(' ')) {
    throw new Error(`${label}: Apple holds other pictures than were sent, or another order`)
  }
  console.log(`  ${label}: ${now.length} written and read back`)
}

const { id: appId } = await findApp()
const version = await editableVersion(appId, VERSION)
console.log(`\npictures of version ${VERSION} [${version.attributes.appStoreState}]`)
const locs = (await asc(`/appStoreVersions/${version.id}/appStoreVersionLocalizations?limit=20`)).data ?? []

const work = []
for (const device of Object.keys(DEVICES)) {
  const known = locs.map((loc) => loc.attributes.locale)
  const extra = fs.readdirSync(path.join(FOLDER, device)).filter((l) => l !== '.DS_Store' && !known.includes(l))
  if (extra.length > 0) throw new Error(`${device}: the page has no language ${extra.join(', ')}`)
  for (const loc of locs) work.push({ loc, device, files: read(device, loc.attributes.locale) })
}

const jobs = []
let differs = 0
for (const { loc, device, files } of work) {
  const label = `${loc.attributes.locale} ${DEVICES[device].type}`
  const sets = (await asc(`/appStoreVersionLocalizations/${loc.id}/appScreenshotSets?limit=50`)).data ?? []
  const old = sets.find((s) => s.attributes?.screenshotDisplayType === DEVICES[device].type)
  const now = old ? await held(old.id) : []
  if (sums(now) === files.map((f) => f.md5).join(' ')) {
    console.log(`  ${label}: the same ${now.length}`)
    continue
  }
  differs++
  console.log(`  ${label}: differs, ${now.length} there and ${files.length} in the folder`)
  jobs.push(() => replace(loc, device, old, files, label))
}
if (APPLY) await Promise.all(jobs.map((job) => job()))
console.log(`\npicture sets that differed: ${differs}, written: ${APPLY ? differs : 0}`)
