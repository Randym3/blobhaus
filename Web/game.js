// Loads the game, which is the same Swift code as in the Mac app, and keeps it going.
"use strict"

const COLUMNS = 150, HEIGHT = 92 // of the picture, both in columns
const isTouch = matchMedia("(pointer: coarse)").matches

// Files

/** Reads one of the page's own files. The page that is a single file carries them inside, as text. */
async function read(file, whenMore = () => {}) {
  const inside = window.BLOBHAUS_FILES
  if (inside?.[file]) return unpack(inside[file]).buffer
  if (inside?.[file + ".gz"]) return new Response(new Blob([unpack(inside[file + ".gz"])]).stream().pipeThrough(new DecompressionStream("gzip"))).arrayBuffer()
  const answer = await fetch(file)
  if (!answer.ok) throw new Error(`${file} didn't load (${answer.status}).`)
  if (!answer.body) return answer.arrayBuffer()
  const parts = []
  let size = 0
  for (const reader = answer.body.getReader(); ;) {
    const { done, value } = await reader.read()
    if (done) break
    parts.push(value)
    whenMore((size += value.length))
  }
  return new Blob(parts).arrayBuffer()
}

function unpack(text) { return Uint8Array.from(atob(text), letter => letter.charCodeAt(0)) }

// The game

/** The little that the Swift library wants from an operating system: a clock, chance, and somewhere to complain. */
function system(memory) {
  const view = () => new DataView(memory().buffer)
  const missing = 8, none = 0
  let complaint = ""
  const known = {
    args_sizes_get: (count, size) => (view().setUint32(count, 0, true), view().setUint32(size, 0, true), none),
    args_get: () => none,
    environ_sizes_get: (count, size) => (view().setUint32(count, 0, true), view().setUint32(size, 0, true), none),
    environ_get: () => none,
    clock_time_get: (clock, precision, time) => {
      const milliseconds = clock === 0 ? Date.now() : performance.now()
      view().setBigUint64(time, BigInt(Math.round(milliseconds * 1e6)), true)
      return none
    },
    random_get: (start, length) => {
      for (let i = 0; i < length; i += 65536) crypto.getRandomValues(new Uint8Array(memory().buffer, start + i, Math.min(65536, length - i)))
      return none
    },
    fd_write: (file, parts, count, written) => {
      let size = 0
      for (let i = 0; i < count; i++) {
        const start = view().getUint32(parts + i * 8, true), length = view().getUint32(parts + i * 8 + 4, true)
        complaint += new TextDecoder().decode(new Uint8Array(memory().buffer, start, length))
        size += length
      }
      const lines = complaint.split("\n")
      complaint = lines.pop()
      lines.forEach(line => console.warn(line))
      view().setUint32(written, size, true)
      return none
    },
    proc_exit: code => { throw new Error(`The game ended (${code}).`) },
  }
  return new Proxy(known, { get: (all, name) => all[name] ?? (() => missing) })
}

class Game {
  static async load(bytes) {
    const module = await WebAssembly.compile(bytes)
    return new Game(module)
  }

  constructor(module) { this.module = module }

  /** From the beginning, in fresh memory. Returns false when the saved game can't be read. */
  async start(saved) {
    let memory
    const { exports } = await WebAssembly.instantiate(this.module, { wasi_snapshot_preview1: this.imports(() => memory) })
    memory = exports.memory
    exports._initialize()
    const bytes = new TextEncoder().encode(saved), inbox = exports.blobhaus_inbox(bytes.length)
    if (bytes.length) new Uint8Array(memory.buffer, inbox, bytes.length).set(bytes)
    const isRead = exports.blobhaus_start(isTouch ? 1 : 0, Math.floor(Math.random() * 2 ** 48))
    this.exports = exports
    return isRead === 1
  }

  imports(memory) {
    const calls = system(memory), all = {}
    for (const { module, name } of WebAssembly.Module.imports(this.module)) if (module === "wasi_snapshot_preview1") all[name] = calls[name]
    return all
  }

  press(key) { this.exports?.blobhaus_press(key) }
  release(key) { this.exports?.blobhaus_release(key) }
  releaseAll() { this.exports?.blobhaus_release_all() }
  point(column, row) { this.exports?.blobhaus_point(column, row) }
  advance(seconds) { this.exports.blobhaus_advance(seconds) }

  picture() {
    const start = this.exports.blobhaus_picture()
    return new Float32Array(this.exports.memory.buffer, start, this.exports.blobhaus_picture_length())
  }

  news() { return JSON.parse(this.text(this.exports.blobhaus_news())) }
  save() { return this.text(this.exports.blobhaus_save()) }

  text(start) { return new TextDecoder().decode(new Uint8Array(this.exports.memory.buffer, start, this.exports.blobhaus_text_length())) }
}

// The stage

/** Where everything is on the screen. The game is wide, so on an upright phone the stage lies on its side. */
class Stage {
  constructor(painter) {
    this.painter = painter
    /** Goes down on devices that can't keep up. */
    this.sharpness = 1
    this.insets = document.createElement("div")
    this.insets.style.cssText = "position:fixed;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)"
    document.body.append(this.insets)
    addEventListener("resize", () => this.arrange())
    window.visualViewport?.addEventListener("resize", () => this.arrange())
    this.arrange()
  }

  arrange() {
    const across = innerWidth, down = innerHeight, edges = getComputedStyle(this.insets)
    const [top, right, bottom, left] = ["Top", "Right", "Bottom", "Left"].map(side => parseFloat(edges[`padding${side}`]) || 0)
    this.isTurned = isTouch && down > across
    this.across = across
    const width = this.isTurned ? down : across, height = this.isTurned ? across : down
    const inset = this.isTurned ? { left: top, right: bottom, top: right, bottom: left } : { left, right, top, bottom }

    const stage = element("stage")
    stage.style.width = `${width}px`
    stage.style.height = `${height}px`
    stage.style.transform = this.isTurned ? `translateX(${across}px) rotate(90deg)` : ""

    // Thumbs get a strip of their own on the right, so they never cover the game.
    const size = Math.max(0.72, Math.min(1.15, (height - inset.top - inset.bottom) / 385))
    const strip = isTouch ? 92 * size + 10 : 0
    const free = { width: width - inset.left - inset.right - strip, height: height - inset.top - inset.bottom }
    const column = Math.max(0.5, Math.min(free.width / COLUMNS, free.height / HEIGHT))
    const pixels = Math.min(3, devicePixelRatio || 1) * this.sharpness
    this.column = column
    this.left = inset.left + (free.width - column * COLUMNS) / 2
    this.top = inset.top + (free.height - column * HEIGHT) / 2
    const { canvas } = this.painter
    Object.assign(canvas.style, { left: `${this.left}px`, top: `${this.top}px`, width: `${column * COLUMNS}px`, height: `${column * HEIGHT}px` })
    this.painter.resize(Math.round(column * COLUMNS * pixels), Math.round(column * HEIGHT * pixels))

    const buttons = element("buttons")
    for (const side of ["left", "right", "top", "bottom"]) buttons.style.setProperty(`--${side}`, `${inset[side]}px`)
    buttons.style.setProperty("--size", size)
  }

  /** A spot on the screen, on the stage, and in the cells of the picture. */
  place = ({ clientX, clientY }) => {
    const x = this.isTurned ? clientY : clientX, y = this.isTurned ? this.across - clientX : clientY
    return { x, y, column: (x - this.left) / this.column, row: (y - this.top) / this.column / 2 }
  }

  dull() {
    if (this.sharpness < 0.5) return
    this.sharpness *= 0.75
    this.arrange()
  }
}

// Putting it together

const painter = new Painter(element("picture"))
const stage = new Stage(painter)
let game, sound, controls, saves
let isPlaying = false, hasBegun = false, lastFrame = 0
const pace = { frames: 0, time: 0, painting: 0 }

function tell(status, hint = "") {
  element("status").textContent = status
  element("hint").textContent = hint
}

function showCover(status, hint, button) {
  tell(status, hint)
  isPlaying = false
  element("progress").hidden = true
  element("play").textContent = button
  element("play").hidden = false
  element("cover").hidden = false
  element("buttons").hidden = true
}

function play() {
  hasBegun = true
  sound.wake()
  element("cover").hidden = true
  element("buttons").hidden = !isTouch
  controls.letGo()
  isPlaying = true
  lastFrame = performance.now()
  requestAnimationFrame(showFrame)
}

function save() { saves.keep(game.save()) }

function showFrame(now) {
  if (!isPlaying) return
  requestAnimationFrame(showFrame)
  // Some screens ask for 120 pictures a second. 60 are enough, and kinder to the battery.
  if (now - lastFrame < 12) return
  const seconds = Math.max(0, now - lastFrame) / 1000
  lastFrame = now
  try {
    game.advance(seconds)
    const news = game.news()
    controls.offer(news)
    controls.finishTaps()
    sound.play(news)
    if (news.needsSaving) save()
    const start = performance.now()
    painter.show(game.picture())
    watchPace(seconds * 1000, performance.now() - start)
  } catch (problem) {
    console.error(problem)
    recover()
  }
}

/** Fewer pixels when the device can't keep up. The game itself always keeps its speed. */
function watchPace(time, painting) {
  pace.frames += 1
  pace.time += time
  pace.painting += painting
  if (pace.frames < 90) return
  const average = pace.time / pace.frames
  // Phones that save power show 30 pictures a second on purpose, and that isn't a reason.
  if (average > 45 || (average > 24 && pace.painting / pace.frames > 9)) stage.dull()
  Object.assign(pace, { frames: 0, time: 0, painting: 0 })
}

async function recover() {
  showCover("Something broke, and the game stopped.", "Your last save is safe.", "Go on from there")
  await restart(saves.game)
}

async function restart(saved) {
  painter.stills.clear()
  painter.images.clear()
  return game.start(saved)
}

document.addEventListener("visibilitychange", () => {
  if (!hasBegun) return
  if (!document.hidden) return
  sound.rest()
  if (isPlaying) showCover("Paused", "", "Go on")
})

async function load() {
  try {
    // About how big it is once unpacked, for the bar.
    const size = Number(document.documentElement.dataset.gameSize) || 13e6
    const files = JSON.parse(new TextDecoder().decode(await read("sounds.json")))
    window.BLOBHAUS_FILES = { ...window.BLOBHAUS_FILES, ...files.files }
    sound = new SoundBoard(read, files)
    const bytes = await read("game.wasm", loaded => { element("progress").value = Math.min(0.95, loaded / size) })
    game = await Game.load(bytes)
    // Taken only while the title still waits, because nobody wants to lose what they are doing.
    saves = new Saves(newer => {
      if (hasBegun) return false
      restart(newer)
      return true
    })
    controls = new Controls(game, stage.place, isTouch)
    const saved = saves.game
    if (!(await restart(saved)) && saved) {
      try { localStorage.setItem(PLACE + ".unreadable", saved) } catch { /* Then there is no room for it. */ }
      return showCover("Your saved game couldn't be read, so you start fresh.", "", "Play")
    }
    const turn = stage.isTurned ? "Turn your phone on its side." : ""
    showCover("A story about a light on a mountain.", saves.staysHere ? turn : `${turn} This browser window doesn't keep saved games.`, "Play")
  } catch (problem) {
    console.error(problem)
    tell("The game didn't load.", problem.message)
    element("progress").hidden = true
  }
}

element("play").addEventListener("click", play)
load()
