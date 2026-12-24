// Keeps the saved game: right away in this browser, and in the owner's private Claude storage when the page has it,
// so that a phone and a computer share one game.
"use strict"

const PLACE = "blobhaus.save"

class Saves {
  /** `whenNewer` gets a game from another device that is newer than the one here, and says whether it was taken. */
  constructor(whenNewer) {
    this.whenNewer = whenNewer
    this.newest = this.readHere()
    /** False when this browser keeps nothing, for example in a private window. */
    this.staysHere = this.newest !== undefined
    this.connect()
  }

  get game() { return this.newest?.game ?? "" }

  readHere() {
    try {
      localStorage.setItem(PLACE + ".test", "1")
      return JSON.parse(localStorage.getItem(PLACE) ?? "null")
    } catch { return undefined }
  }

  keep(game) {
    this.newest = { game, savedAt: Date.now() }
    this.writeHere()
    this.writeAway()
  }

  writeHere() { try { localStorage.setItem(PLACE, JSON.stringify(this.newest)) } catch { this.staysHere = false } }

  /** Finds the private storage. Without it, the game stays in this browser. */
  async connect() {
    try {
      const [db, user] = await Promise.all([window.claude?.use("db"), window.claude?.use("user")])
      const id = await user?.id()
      if (!db || !id) return
      const folder = db.collection(`data/users/${id}`), away = folder.doc("save"), there = await away.get()
      const other = there.exists ? there.data() : null
      if (other && other.game !== this.newest?.game) {
        const isNewer = other.savedAt > (this.newest?.savedAt ?? 0)
        if (isNewer && this.whenNewer(other.game)) {
          this.newest = { game: other.game, savedAt: other.savedAt }
          this.writeHere()
        } else {
          // Two devices went on without each other. The other game is kept next to this one, so nothing is lost for good.
          await folder.doc("save-before").set({ game: other.game, savedAt: other.savedAt })
        }
      }
      this.away = away
      this.writeAway()
    } catch (problem) { console.warn("Saving only in this browser.", problem) }
  }

  /** One write at a time, and always the newest game. */
  async writeAway() {
    if (!this.away || !this.newest || this.isWriting || this.written === this.newest.savedAt) return
    this.isWriting = true
    const { game, savedAt } = this.newest
    try {
      await this.away.set({ game, savedAt })
      this.written = savedAt
    } catch (problem) { console.warn("The game is only saved in this browser for now.", problem) }
    this.isWriting = false
    if (this.written === savedAt) this.writeAway()
  }
}
