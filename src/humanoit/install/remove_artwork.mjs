// Removes the pictures and data files from the built editor and lists them for first_run.mjs.
import {createHash} from 'node:crypto'
import {readFileSync, rmSync, writeFileSync} from 'node:fs'

const names = readFileSync('services/web-assets.txt', 'utf8').trim().split(/\r?\n/)
const files = names.filter(name => /\.(png|webp|jpe?g|bin)$/.test(name)).map(path => {
    const data = readFileSync('public/' + path)
    rmSync('public/' + path)
    rmSync('output/web/' + path)
    return {path, bytes: data.length, sha256: createHash('sha256').update(data).digest('hex')}
})
if (files.length < 100) throw Error('Expected more artwork files, found ' + files.length)
const source = `https://raw.githubusercontent.com/azakhary/humanoit/${process.env.HUMANOIT_REV}/public/`
writeFileSync('/opt/humanoit/artwork.json', JSON.stringify({source, files}))
console.log(files.length + ' artwork files left out')
