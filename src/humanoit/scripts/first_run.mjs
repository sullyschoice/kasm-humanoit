// Gets the files that can't be included in a public image, from the publisher and with every
// checksum checked: the character, Humanoit's content library and the editor's pictures.
//   --check    exits 0 when everything is in place (also puts the pictures into the editor)
//   --install  downloads what's missing, printing progress for zenity
import {createHash} from 'node:crypto'
import {copyFile, mkdir, readFile, rename, stat, writeFile} from 'node:fs/promises'
import {dirname, join} from 'node:path'
import {install} from '/opt/humanoit/app/scripts/local-setup.mjs'
import {webObjects} from '/opt/humanoit/app/services/feature-objects.mjs'

const home = process.env.HUMANOIT_HOME
const web = '/opt/humanoit/app/output/web'
const {source, files: artwork} = JSON.parse(await readFile('/opt/humanoit/artwork.json', 'utf8'))
const pictures = artwork.map(file => ({...file, url: source + file.path, to: join(home, 'PrivateAssets/Artwork', file.path)}))
const library = [...webObjects].map(([name, {bytes, sha256}]) =>
    ({bytes, sha256, url: 'https://humanoit.dev/' + name, to: join(home, 'PrivateAssets/Library', sha256)}))
const marker = join(home, 'PrivateAssets/character-ready')

const size = path => stat(path).then(info => info.size, () => -1)
const missing = async list => {
    const sizes = await Promise.all(list.map(file => size(file.to)))
    return list.filter((file, i) => sizes[i] !== file.bytes)
}

async function placePictures() {
    for (const file of pictures) {
        const target = join(web, file.path)
        if (await size(target) !== file.bytes) await copyFile(file.to, target)
    }
}

async function request(url) {
    for (let attempt = 1; ; attempt++) {
        try {
            const response = await fetch(url, {signal: AbortSignal.timeout(300000)})
            if (response.ok || response.status < 500 || attempt === 3) return response
        } catch (error) {
            if (attempt === 3) throw error
        }
        await new Promise(resolve => setTimeout(resolve, attempt * 2000))
    }
}

async function download({url, to, bytes, sha256}) {
    const response = await request(url)
    if (!response.ok) throw Error(`${url} answered ${response.status}`)
    const data = Buffer.from(await response.arrayBuffer())
    if (data.length !== bytes || createHash('sha256').update(data).digest('hex') !== sha256)
        throw Error(`${url} isn't the expected file`)
    await mkdir(dirname(to), {recursive: true})
    await writeFile(to + '.part', data)
    await rename(to + '.part', to)
}

if (process.argv[2] === '--check') {
    if (await size(marker) < 0 || (await missing([...pictures, ...library])).length) process.exit(1)
    await placePictures()
} else {
    const queue = await missing([...pictures, ...library])
    const steps = queue.length + 14          // the character has 14 or so files
    let done = 0
    const step = text => console.log(`${Math.min(99, Math.round(++done / steps * 100))}\n# ${text}`)
    const worker = async () => {
        for (let file; (file = queue.shift());) {
            await download(file)
            step('Downloading the content library and pictures…')
        }
    }
    await mkdir(home, {recursive: true})
    await Promise.all([
        install({home, request, log: () => step('Downloading the character…')}),
        ...Array.from({length: 6}, worker)
    ])
    await writeFile(marker, '')
    await placePictures()
    console.log('100')
}
