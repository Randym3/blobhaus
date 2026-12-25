// Lets the computer play the web version from the first scene to the last, and reads every picture on the way.
// Usage: node Web/test.js <0 knight|1 mage|2 rogue> [seed]
"use strict"
const fs = require("fs"), path = require("path")

const bytes = fs.readFileSync(path.join(__dirname, "../dist/web/game.wasm"))
const module_ = new WebAssembly.Module(bytes)
const heroClass = Number(process.argv[2] ?? 0), seed = Number(process.argv[3] ?? 7)
const LIMIT = Number(process.env.MINUTES ?? 90) * 60 * 60 // frames

function begin(saved, seed) {
  let memory
  const calls = {
    clock_time_get: (clock, precision, time) => (new DataView(memory.buffer).setBigUint64(time, BigInt(Date.now()) * 1000000n, true), 0),
    random_get: () => 0,
    fd_write: (file, parts, count, written) => {
      const view = new DataView(memory.buffer)
      let size = 0
      for (let i = 0; i < count; i++) {
        const start = view.getUint32(parts + i * 8, true), length = view.getUint32(parts + i * 8 + 4, true)
        process.stderr.write(Buffer.from(memory.buffer, start, length))
        size += length
      }
      view.setUint32(written, size, true)
      return 0
    },
  }
  const wanted = Object.fromEntries(WebAssembly.Module.imports(module_).map(({ name }) => [name, calls[name] ?? (() => 8)]))
  for (const name of ["args_sizes_get", "environ_sizes_get"]) wanted[name] = (count, size) => (new DataView(memory.buffer).setUint32(count, 0, true), new DataView(memory.buffer).setUint32(size, 0, true), 0)
  const game = new WebAssembly.Instance(module_, { wasi_snapshot_preview1: wanted }).exports
  memory = game.memory
  game._initialize()
  const text = Buffer.from(saved), inbox = game.blobhaus_inbox(text.length)
  if (text.length) new Uint8Array(memory.buffer, inbox).set(text)
  if (!game.blobhaus_start(1, seed)) throw new Error("The saved game couldn't be read.")
  const read = start => Buffer.from(memory.buffer, start, game.blobhaus_text_length()).toString()
  const numbers = () => {
    // Painting can move the memory, so it has to come first.
    const start = game.blobhaus_picture()
    return new Uint32Array(memory.buffer, start, game.blobhaus_picture_length())
  }
  return { game, news: () => JSON.parse(read(game.blobhaus_news())), save: () => read(game.blobhaus_save()), numbers }
}

let { game, news, save, numbers } = begin("", seed)
game.blobhaus_let_pilot_play(heroClass)
let saved = "", frames = 0, slowest = 0, longest = 0, heard = new Set(), tracks = new Set(), looks = new Set()
const started = Date.now()
const isHome = () => saved.includes('"ending"')
const times = []
for (; frames < LIMIT && !isHome(); frames++) {
  game.blobhaus_advance(1 / 60)
  const now = news()
  now.cues.forEach(cue => heard.add(cue))
  tracks.add(now.track)
  looks.add([now.go, now.back, ...now.more.map(button => button.name)].join(" "))
  if (now.needsSaving) saved = save()
  if (process.env.SHOW_WAY && frames % 7200 === 0 && saved) console.log(frames / 3600, JSON.parse(saved).journey.stop, now.track, now.go, now.back, now.more.length)
  if (frames % 20 === 0) {
    const start = performance.now(), picture = numbers()
    times.push(performance.now() - start)
    slowest = Math.max(slowest, times.at(-1))
    longest = Math.max(longest, picture.length)
    const [columns, rows, letters] = picture
    if (picture.length !== 3 + columns * rows + letters * 6) throw new Error(`Something is missing in frame ${frames}.`)
  }
}
console.log({ isHome: isHome(), minutesOfPlay: +(frames / 3600).toFixed(1), seconds: (Date.now() - started) / 1000, average: times.reduce((sum, time) => sum + time, 0) / times.length, slowest, longest, memory: game.memory.buffer.byteLength / 1e6, sounds: heard.size, tracks: tracks.size, savedSize: saved.length, looks: [...looks] })
// What was saved has to open again, and come out the same.
const again = begin(saved, 1), same = value => JSON.stringify(sorted(JSON.parse(value)))
// Sets are saved in any order.
function sorted(value) { return Array.isArray(value) ? value.map(sorted).sort((a, b) => (JSON.stringify(a) < JSON.stringify(b) ? -1 : 1)) : value && typeof value === "object" ? Object.fromEntries(Object.keys(value).sort().map(key => [key, sorted(value[key])])) : value }
again.numbers()
const reopened = same(again.save())
console.log("opens again:", reopened === same(saved))
if (process.env.SHOW_SAVE) console.log(same(saved) + "\n" + reopened)
if (!isHome()) process.exit(1)
