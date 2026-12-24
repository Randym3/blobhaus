// Plays the sounds and the music, like SoundBoard.swift does in the Mac app.
"use strict"

const CROSSFADE = 1.4 // seconds in which one piece of music gives way to another
const AHEAD = 2 // seconds before a round of the music ends, the next one is lined up

class SoundBoard {
  /** `read` gives the bytes of a file. `files` says which sounds there are, and how long a round of each piece is. */
  constructor(read, files) {
    this.read = read
    this.files = files
    this.sounds = new Map()
    this.pieces = new Map()
    this.turns = {}
    this.places = {}
  }

  /** Browsers allow sound only after a tap, so this has to be called from one. */
  wake() {
    if (!this.audio) {
      const Audio = window.AudioContext || window.webkitAudioContext
      if (!Audio) return
      this.audio = new Audio()
      for (const names of Object.values(this.files.sounds)) for (const name of names) this.decode(`sounds/${name}.mp3`).then(sound => this.sounds.set(name, sound), () => {})
    }
    if (this.audio.state !== "running") this.audio.resume().catch(() => {})
  }

  rest() { if (this.audio?.state === "running") this.audio.suspend().catch(() => {}) }

  async decode(file) {
    const bytes = await this.read(file)
    return new Promise((done, failed) => this.audio.decodeAudioData(bytes, done, failed))
  }

  play({ cues, track, music, sounds }) {
    if (this.audio?.state !== "running") return
    if (sounds > 0) for (const cue of new Set(cues)) this.playSound(cue, loudness(sounds))
    this.playMusic(music > 0 ? track : null, loudness(music))
  }

  playSound(cue, volume) {
    const names = this.files.sounds[cue] ?? [], turn = (this.turns[cue] = (this.turns[cue] ?? -1) + 1)
    const sound = this.sounds.get(names[turn % names.length])
    if (sound) this.begin(sound, volume, this.audio.destination)
  }

  begin(sound, volume, output, at = 0, from = 0) {
    const source = this.audio.createBufferSource(), gain = this.audio.createGain()
    source.buffer = sound
    gain.gain.value = volume
    source.connect(gain).connect(output)
    source.start(at, from)
    return source
  }

  // Music. The end of one round rings on under the start of the next.

  playMusic(track, volume) {
    const now = this.audio.currentTime
    if (this.track !== track) {
      this.fadeOut(now)
      this.track = track
      if (track) this.load(track)
    }
    const piece = this.pieces.get(track)
    if (!track || !piece) return
    if (!this.tune) {
      const from = this.places[track] ?? 0, gain = this.audio.createGain()
      gain.gain.setValueAtTime(0, now)
      gain.gain.linearRampToValueAtTime(volume, now + CROSSFADE)
      gain.connect(this.audio.destination)
      this.tune = { gain, volume, round: this.files.rounds[track], sources: [this.begin(piece, 1, gain, now, from)], nextStart: now + this.files.rounds[track] - from }
    }
    const tune = this.tune
    if (tune.volume !== volume) {
      tune.volume = volume
      tune.gain.gain.cancelScheduledValues(now)
      tune.gain.gain.setTargetAtTime(volume, now, 0.05)
    }
    if (now > tune.nextStart - AHEAD) {
      const start = Math.max(tune.nextStart, now + 0.05)
      tune.sources = [tune.sources.at(-1), this.begin(piece, 1, tune.gain, start)]
      tune.nextStart = start + tune.round
    }
  }

  /** It remembers where it was, and goes on from there the next time. */
  fadeOut(now) {
    const { tune, track } = this
    if (!tune) return
    this.tune = null
    const sinceStart = now - (tune.nextStart - tune.round)
    this.places[track] = ((sinceStart % tune.round) + tune.round) % tune.round
    tune.gain.gain.cancelScheduledValues(now)
    tune.gain.gain.setTargetAtTime(0, now, CROSSFADE / 4)
    for (const source of tune.sources) source.stop(now + CROSSFADE)
  }

  /** A minute of music takes 20 MB once it is unpacked, so only the last three pieces are kept. */
  async load(track) {
    if (this.pieces.has(track)) return
    try {
      const piece = await this.decode(`music/${track}.mp3`)
      this.pieces.set(track, piece)
      for (const other of this.pieces.keys()) if (this.pieces.size > 3 && other !== this.track && other !== track) this.pieces.delete(other)
    } catch { /* The game goes on without this piece. */ }
  }
}

/** People hear loudness in steps, so the lower settings are closer together. */
function loudness(setting) { return (setting / 10) ** 2 }
