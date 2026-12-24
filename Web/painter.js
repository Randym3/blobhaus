// Draws the pictures that Sources/BlobhausWeb/PictureWriter.swift writes down as numbers.
// Everything is measured in columns. A row is twice as tall as a column is wide.
"use strict"

const FONT = 'Menlo, Consolas, "DejaVu Sans Mono", "Roboto Mono", monospace'
const LETTERS = 0, SHAPES = 1, LINES = 2, GLOW = 3 // and stamps, 4
const FLAT = 0, FADE = 1 // and round, 2
const SPACE = 32

class Painter {
  constructor(canvas) {
    this.canvas = canvas
    this.context = canvas.getContext("2d", { alpha: false })
    /** The numbers of every backdrop and stamp so far. The game sends each only once. */
    this.stills = new Map()
    /** The same ones as images, for the current size. */
    this.images = new Map()
    this.lights = new Map()
    this.columnWidth = 1
    this.context.font = `700 100px ${FONT}`
    /** How wide a letter is in a font of size 1, and half the height of a capital. */
    this.letterWidth = this.context.measureText("M").width / 100
    this.halfCapital = (this.context.measureText("H").actualBoundingBoxAscent || 73) / 200
  }

  /** In real pixels. */
  resize(width, height) {
    if (this.canvas.width === width && this.canvas.height === height) return
    this.canvas.width = width
    this.canvas.height = height
    this.columnWidth = width / 150
    this.images.clear()
  }

  show(numbers) {
    this.numbers = numbers
    this.at = 0
    const [x, y, zoom, backdrop, isNew] = numbers
    this.at = 5
    if (isNew) this.keep(`backdrop ${backdrop}`)
    const context = this.context, width = this.columnWidth
    context.setTransform(1, 0, 0, 1, 0, 0)
    context.globalAlpha = 1
    context.fillStyle = color(numbers[this.at + 3])
    context.fillRect(0, 0, this.canvas.width, this.canvas.height)
    const image = this.image(`backdrop ${backdrop}`, width * zoom, true)
    if (image) context.drawImage(image, Math.round(x * width), Math.round(y * 2 * width))
    context.setTransform(width, 0, 0, width, 0, 0)
    this.paintPicture(context)
  }

  /** Remembers a picture that is sent only once, and steps over it. */
  keep(name) {
    const length = this.numbers[this.at]
    this.stills.set(name, this.numbers.slice(this.at, this.at + length))
    this.at += length
  }

  /** Something that stays the same, drawn once for each size. */
  image(name, columnWidth, isBackdrop = false) {
    const known = this.images.get(name)
    if (known?.columnWidth === columnWidth) return known.canvas
    const still = this.stills.get(name)
    if (!still) return null
    // Phones have little room for big images, and only one backdrop is on screen.
    if (isBackdrop) for (const [other, { canvas }] of this.images) if (other.startsWith("backdrop")) { canvas.width = 0; this.images.delete(other) }
    const canvas = document.createElement("canvas")
    canvas.width = Math.max(1, Math.ceil(still[1] * columnWidth))
    canvas.height = Math.max(1, Math.ceil(still[2] * 2 * columnWidth))
    const context = canvas.getContext("2d", { alpha: !isBackdrop })
    if (isBackdrop) {
      context.fillStyle = color(still[3])
      context.fillRect(0, 0, canvas.width, canvas.height)
    }
    context.setTransform(columnWidth, 0, 0, columnWidth, 0, 0)
    const { numbers, at } = this
    this.numbers = still
    this.at = 0
    this.paintPicture(context, columnWidth)
    Object.assign(this, { numbers, at })
    this.images.set(name, { canvas, columnWidth })
    return canvas
  }

  paintPicture(context, columnWidth = this.columnWidth) {
    const end = this.at + this.numbers[this.at]
    this.at += 4
    context.lineCap = context.lineJoin = "round"
    context.textAlign = "left"
    while (this.at < end) {
      switch (this.next()) {
        case LETTERS: this.paintLetters(context); break
        case SHAPES: this.paintShapes(context); break
        case LINES: this.paintLines(context); break
        case GLOW: this.paintGlow(context); break
        default: this.paintStamp(context, columnWidth)
      }
    }
    context.globalAlpha = 1
  }

  next() { return this.numbers[this.at++] }

  // Letters

  /** Letters next to each other are drawn as one word, which is many times faster than one by one. */
  paintLetters(context) {
    const n = this.numbers, end = this.at + 1 + n[this.at] * 6
    let i = this.at + 1
    while (i < end) {
      const x = n[i + 1], y = n[i + 2], size = n[i + 3], opacity = n[i + 4], ink = n[i + 5]
      let word = String.fromCharCode(n[i]), length = 1
      for (i += 6; i < end && n[i + 2] === y && n[i + 3] === size && n[i + 4] === opacity && n[i + 5] === ink; i += 6) {
        const steps = (n[i + 1] - x) / size, place = Math.round(steps)
        if (place < length || place > length + 4 || Math.abs(steps - place) > 0.02) break
        word += String.fromCharCode(...Array(place - length).fill(SPACE), n[i])
        length = place + 1
      }
      const points = size / this.letterWidth
      this.setFont(context, points)
      context.globalAlpha = opacity
      context.fillStyle = color(ink)
      context.fillText(word, x - size / 2, y * 2 + points * this.halfCapital)
    }
    this.at = end
  }

  setFont(context, points) {
    const font = `700 ${points.toFixed(2)}px ${FONT}`
    if (context.wantedFont === font) return
    context.font = context.wantedFont = font
  }

  // Shapes and lines

  paintShapes(context) {
    const kind = this.next()
    context.globalAlpha = 1
    if (kind === FLAT) {
      context.globalAlpha = Math.min(1, this.next())
      context.fillStyle = color(this.next())
      this.trace(context, true)
      return context.fill()
    }
    const x = this.next(), y = this.next() * 2, a = this.next(), b = this.next()
    if (kind === FADE) {
      context.fillStyle = this.stops(context.createLinearGradient(x, y, a, b * 2))
      this.trace(context, true)
      return context.fill()
    }
    // Rings, flattened by `b`. The clip keeps the shape as it is while the paint is flattened.
    const fill = this.stops(context.createRadialGradient(0, 0, 0, 0, 0, Math.max(0.001, a)))
    context.save()
    this.trace(context, true)
    context.translate(x, y)
    context.scale(1, b)
    context.fillStyle = fill
    context.fill()
    context.restore()
  }

  stops(fade) {
    for (let count = this.next(); count > 0; count--) {
      const opacity = this.next(), share = this.next()
      fade.addColorStop(Math.min(1, Math.max(0, share)), color(this.next(), opacity))
    }
    return fade
  }

  paintLines(context) {
    context.lineWidth = this.next()
    context.globalAlpha = Math.min(1, this.next())
    const isClosed = this.next() === 1
    context.strokeStyle = color(this.next())
    this.trace(context, isClosed)
    context.stroke()
  }

  /** Smooth outlines go through the middle between each two points, and bend toward the points. */
  trace(context, isClosed) {
    const n = this.numbers
    context.beginPath()
    for (let outlines = this.next(); outlines > 0; outlines--) {
      const isSmooth = this.next() === 1, count = this.next(), start = this.at, last = start + (count - 1) * 2
      this.at += count * 2
      if (count < 2) continue
      if (!isSmooth || count < 3) {
        context.moveTo(n[start], n[start + 1] * 2)
        for (let i = start + 2; i <= last; i += 2) context.lineTo(n[i], n[i + 1] * 2)
      } else if (isClosed) {
        context.moveTo((n[last] + n[start]) / 2, n[last + 1] + n[start + 1])
        for (let i = start; i <= last; i += 2) {
          const after = i === last ? start : i + 2
          context.quadraticCurveTo(n[i], n[i + 1] * 2, (n[i] + n[after]) / 2, n[i + 1] + n[after + 1])
        }
      } else {
        context.moveTo(n[start], n[start + 1] * 2)
        for (let i = start + 2; i < last; i += 2) context.quadraticCurveTo(n[i], n[i + 1] * 2, (n[i] + n[i + 2]) / 2, n[i + 1] + n[i + 3])
        context.lineTo(n[last], n[last + 1] * 2)
      }
      if (isClosed) context.closePath()
    }
  }

  // Light and stamps

  paintGlow(context) {
    const x = this.next(), y = this.next() * 2, radius = this.next(), squash = this.next(), strength = this.next(), ink = this.next()
    context.globalAlpha = Math.min(1, strength)
    context.drawImage(this.light(ink), x - radius, y - radius * squash, radius * 2, radius * 2 * squash)
  }

  /** One soft spot for each color. Stretching it is much faster than a new fade every time. */
  light(ink) {
    const known = this.lights.get(ink)
    if (known) return known
    if (this.lights.size > 120) this.lights.clear()
    const canvas = document.createElement("canvas"), context = canvas.getContext("2d"), half = 64
    canvas.width = canvas.height = half * 2
    const fade = context.createRadialGradient(half, half, 0, half, half, half)
    for (const share of [0, 0.25, 0.5, 0.75, 1]) fade.addColorStop(share, color(ink, (1 - share) ** 2))
    context.fillStyle = fade
    context.fillRect(0, 0, half * 2, half * 2)
    this.lights.set(ink, canvas)
    return canvas
  }

  paintStamp(context, columnWidth) {
    const name = `stamp ${this.next()}`, x = this.next(), y = this.next() * 2, isNew = this.next()
    if (isNew) this.keep(name)
    const image = this.image(name, columnWidth)
    if (!image) return
    // Whole pixels on whole pixels, so its lines stay sharp.
    context.save()
    context.setTransform(1, 0, 0, 1, 0, 0)
    context.globalAlpha = 1
    context.drawImage(image, Math.round(x * columnWidth), Math.round(y * columnWidth))
    context.restore()
  }
}

const colors = new Map()

/** A number such as 0xFFD23F as a web color. */
function color(ink, opacity = 1) {
  if (opacity < 1) return `rgba(${ink >> 16},${(ink >> 8) & 255},${ink & 255},${Math.max(0, opacity).toFixed(3)})`
  let known = colors.get(ink)
  if (!known) colors.set(ink, (known = "#" + (ink | 0).toString(16).padStart(6, "0")))
  return known
}
