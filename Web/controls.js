// Turns fingers, the mouse, and keys into what the game understands, and shows the buttons that make sense right now.
"use strict"

// The same order as in Sources/BlobhausWeb/WebGame.swift.
const [UP, DOWN, LEFT, RIGHT, CONFIRM, CLICK, BACK, BAG, SWAP, NOTEBOOK, SHOOT, RELOAD, DASH, STRIKE, FIRST, SECOND, FINALE, POTION] = Array(18).keys()
/** These sit around the trigger, where the right thumb reaches them. */
const POWERS = [STRIKE, FIRST, SECOND, FINALE, DASH]

// Where keys sit, not what is printed on them.
const KEYBOARD = {
  KeyW: UP, ArrowUp: UP, KeyS: DOWN, ArrowDown: DOWN, KeyA: LEFT, ArrowLeft: LEFT, KeyD: RIGHT, ArrowRight: RIGHT,
  // In menus, the sword and the trigger say yes as well.
  Space: STRIKE, KeyJ: SHOOT, Enter: CONFIRM, NumpadEnter: CONFIRM, Escape: BACK, Backspace: BACK, KeyI: BAG, KeyC: SWAP, KeyN: NOTEBOOK,
  KeyR: RELOAD, KeyF: FIRST, KeyE: SECOND, KeyQ: FINALE, Digit1: POTION, ShiftLeft: DASH, ShiftRight: DASH,
}

const element = id => document.getElementById(id)

class Controls {
  /** `game` has press, release, releaseAll, point, and stopPointing. `place` turns a spot on the screen into one on the stage and in the picture. */
  constructor(game, place, isTouch) {
    Object.assign(this, { game, place, isTouch })
    /** What the game offers right now. See Choices in Buttons.swift. */
    this.choices = {}
    /** Taps wait until the game has seen where the finger went down. */
    this.waiting = []
    this.stick = element("stick")
    this.listen()
  }

  listen() {
    const stage = element("stage")
    addEventListener("keydown", event => {
      const key = KEYBOARD[event.code]
      if (key === undefined || event.metaKey || event.ctrlKey || event.altKey || !element("cover").hidden) return
      event.preventDefault()
      if (!event.repeat) this.game.press(key)
    })
    addEventListener("keyup", event => { if (event.code in KEYBOARD) this.game.release(KEYBOARD[event.code]) })
    addEventListener("blur", () => this.letGo())

    const canvas = element("picture")
    canvas.addEventListener("pointerdown", event => this.touchDown(event))
    canvas.addEventListener("pointermove", event => this.touchMove(event))
    canvas.addEventListener("pointerup", event => this.touchUp(event, true))
    canvas.addEventListener("pointercancel", event => this.touchUp(event, false))
    // iPhones would otherwise scroll, zoom, or select.
    for (const kind of ["touchstart", "touchmove", "gesturestart", "contextmenu", "dblclick"]) stage.addEventListener(kind, event => { if (!element("cover").contains(event.target)) event.preventDefault() }, { passive: false })
    addEventListener("pointerup", event => { if (event.pointerType === "mouse") this.game.release(SHOOT) })
    this.makeButton(element("go"), () => (this.choices.fights ? SHOOT : CONFIRM))
    this.makeButton(element("back"), () => BACK)
  }

  letGo() {
    this.game.releaseAll()
    this.steering = this.finger = null
    this.waiting = []
    this.showStick()
  }

  // The picture

  touchDown(event) {
    event.preventDefault()
    const spot = this.place(event)
    if (event.pointerType !== "mouse" && this.choices.walks) {
      if (this.steering) return
      this.steering = { id: event.pointerId, x: spot.x, y: spot.y, held: [] }
      this.capture(event)
      return this.showStick(spot)
    }
    this.game.point(spot.column, spot.row)
    if (this.choices.fights) return this.game.press(SHOOT)
    // Outside of a list every tap counts right away. A block can't wait until the finger is up again.
    if (!this.choices.hasList) return this.click()
    this.finger = { id: event.pointerId, cursor: this.choices.cursor }
    this.capture(event)
  }

  touchMove(event) {
    const spot = this.place(event)
    if (this.steering?.id === event.pointerId) return this.steer(spot)
    if (event.pointerType === "mouse" || this.finger?.id === event.pointerId) this.game.point(spot.column, spot.row)
  }

  touchUp(event, isDone) {
    if (this.steering?.id === event.pointerId) {
      this.steering.held.forEach(key => this.game.release(key))
      this.steering = null
      return this.showStick()
    }
    if (this.finger?.id !== event.pointerId) return
    const { cursor } = this.finger, isMouse = event.pointerType === "mouse"
    this.finger = null
    if (isDone) this.waiting.push(() => {
      // A mouse explained the row already, while it was over it. A finger does that with its first tap.
      if (isMouse || !this.choices.takesTwoTaps || this.choices.cursor === cursor) this.click()
    })
  }

  capture(event) { try { event.target.setPointerCapture(event.pointerId) } catch { /* The finger is up already. */ } }

  click() {
    this.game.press(CLICK)
    this.game.release(CLICK)
  }

  /** Call this once the game has seen everything so far. */
  finishTaps() { this.waiting.splice(0).forEach(tap => tap()) }

  // Steering, in eight directions

  steer({ x, y }) {
    const stick = this.steering, across = x - stick.x, down = y - stick.y, distance = Math.hypot(across, down)
    const wanted = []
    if (distance > 9) {
      if (across / distance > 0.38) wanted.push(RIGHT)
      if (across / distance < -0.38) wanted.push(LEFT)
      if (down / distance > 0.38) wanted.push(DOWN)
      if (down / distance < -0.38) wanted.push(UP)
    }
    for (const key of stick.held) if (!wanted.includes(key)) this.game.release(key)
    for (const key of wanted) if (!stick.held.includes(key)) this.game.press(key)
    stick.held = wanted
    const reach = Math.min(1, 44 / Math.max(1, distance))
    this.stick.firstElementChild.style.transform = `translate(${across * reach}px, ${down * reach}px)`
  }

  /** Under the finger, or waiting in its corner. */
  showStick(spot) {
    this.stick.style.left = spot ? `${spot.x - 62}px` : "calc(var(--left) + 18px)"
    this.stick.style.top = spot ? `${spot.y - 62}px` : "calc(100% - var(--bottom) - 142px)"
    this.stick.firstElementChild.style.transform = ""
  }

  // The buttons

  makeButton(button, key) {
    const letGo = () => {
      if (button.held === undefined) return
      this.game.release(button.held)
      button.held = undefined
      button.classList.remove("down")
    }
    button.addEventListener("pointerdown", event => {
      event.preventDefault()
      button.held = key()
      this.game.press(button.held)
      button.classList.add("down")
    })
    for (const kind of ["pointerup", "pointercancel", "pointerleave"]) button.addEventListener(kind, letGo)
  }

  offer(choices) {
    const before = this.choices
    this.choices = choices
    if (!this.isTouch) return
    if (before.walks && !choices.walks) {
      this.steering?.held.forEach(key => this.game.release(key))
      this.steering = null
    }
    // A thumb steers, so the revolver aims by itself.
    if (choices.fights && !before.fights) this.game.stopPointing()
    const { walks, fights, back, more } = choices, go = fights ? "Shoot" : choices.go, look = JSON.stringify([walks, go, back, more])
    if (look === this.look) return
    this.look = look
    this.stick.hidden = !walks
    if (walks && !before.walks) this.showStick()
    for (const [button, name] of [[element("go"), go], [element("back"), back]]) {
      button.hidden = !name
      button.textContent = name ?? ""
    }
    const isPower = ({ key }) => fights && POWERS.includes(key)
    element("powers").replaceChildren(...this.makeButtons(more.filter(isPower)))
    element("more").replaceChildren(...this.makeButtons(more.filter(button => !isPower(button))))
  }

  makeButtons(list) {
    return list.map(({ key, name }) => {
      const button = document.createElement("button")
      button.type = "button"
      button.textContent = name
      if (name.length === 1) {
        button.className = "arrow"
        button.setAttribute("aria-label", name === "<" ? "Walk back" : "Walk on")
      }
      button.dataset.key = key
      this.makeButton(button, () => key)
      return button
    })
  }
}
