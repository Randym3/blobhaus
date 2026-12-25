// Draws the pictures that Sources/BlobhausWeb/PictureWriter.swift writes down as numbers.
// Everything is a character. The graphics chip stamps each one from a sheet that holds them all.
"use strict"

const FONT = 'Menlo, Consolas, "DejaVu Sans Mono", "Roboto Mono", monospace'
const SPACE = 32, SHEET_COLUMNS = 16, SHEET_ROWS = 6 // the characters on the sheet, from the space to the tilde
const NUMBERS_PER_LETTER = 6
const PAPER = [10 / 255, 11 / 255, 16 / 255]

/** Every character of the page is a small rectangle. Where it goes follows from its number. */
const PAGE = `#version 300 es
in uint cell;
uniform ivec2 grid;
out vec2 spot;
flat out vec3 ink;
flat out float strength;
void main() {
  vec2 corner = vec2(gl_VertexID & 1, gl_VertexID >> 1);
  vec2 place = (vec2(gl_InstanceID % grid.x, gl_InstanceID / grid.x) + corner) / vec2(grid);
  int code = int(cell >> 24) - ${SPACE};
  spot = (vec2(code % ${SHEET_COLUMNS}, code / ${SHEET_COLUMNS}) + corner) / vec2(${SHEET_COLUMNS}, ${SHEET_ROWS});
  ink = vec3((cell >> 16) & 255u, (cell >> 8) & 255u, cell & 255u) / 255.0;
  strength = 1.0;
  gl_Position = code <= 0 ? vec4(2, 2, 0, 1) : vec4(place.x * 2.0 - 1.0, 1.0 - place.y * 2.0, 0, 1);
}`

/** Letters on top can be anywhere and have any size. */
const TOP = `#version 300 es
in uint code;
in vec4 look; // x, y, size, opacity
in uint color;
uniform vec2 shape; // of a letter of size 1, in columns and rows
out vec2 spot;
flat out vec3 ink;
flat out float strength;
void main() {
  vec2 corner = vec2(gl_VertexID & 1, gl_VertexID >> 1);
  vec2 place = (look.xy + (corner - 0.5) * shape * look.z) / vec2(150, 46);
  int number = int(code) - ${SPACE};
  spot = (vec2(number % ${SHEET_COLUMNS}, number / ${SHEET_COLUMNS}) + corner) / vec2(${SHEET_COLUMNS}, ${SHEET_ROWS});
  ink = vec3((color >> 16) & 255u, (color >> 8) & 255u, color & 255u) / 255.0;
  strength = look.w;
  gl_Position = vec4(place.x * 2.0 - 1.0, 1.0 - place.y * 2.0, 0, 1);
}`

const INK = `#version 300 es
precision mediump float;
uniform sampler2D letters;
in vec2 spot;
flat in vec3 ink;
flat in float strength;
out vec4 color;
void main() { color = vec4(ink, texture(letters, spot).r * strength); }`

class Painter {
  constructor(canvas) {
    this.canvas = canvas
    canvas.addEventListener("webglcontextlost", event => event.preventDefault())
    canvas.addEventListener("webglcontextrestored", () => this.setUp())
    this.setUp()
  }

  setUp() {
    const gl = this.gl = this.canvas.getContext("webgl2", { alpha: false, antialias: false, powerPreference: "low-power" })
    if (!gl) throw new Error("This browser can't draw the game. It needs WebGL 2.")
    this.page = this.program(PAGE, ["cell"], ["grid"])
    this.top = this.program(TOP, ["code", "look", "color"], ["shape"])
    this.cells = this.stream(this.page.lists, [["cell", 1, gl.UNSIGNED_INT, 0]], 4)
    this.letters = this.stream(this.top.lists, [["code", 1, gl.UNSIGNED_INT, 0], ["look", 4, gl.FLOAT, 4], ["color", 1, gl.UNSIGNED_INT, 20]], NUMBERS_PER_LETTER * 4)
    this.smallSheet = this.bigSheet = null
    gl.enable(gl.BLEND)
    gl.blendFuncSeparate(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA, gl.ZERO, gl.ONE)
    gl.clearColor(...PAPER, 1)
  }

  program(place, lists, numbers) {
    const { gl } = this, program = gl.createProgram()
    for (const [kind, text] of [[gl.VERTEX_SHADER, place], [gl.FRAGMENT_SHADER, INK]]) {
      const shader = gl.createShader(kind)
      gl.shaderSource(shader, text)
      gl.compileShader(shader)
      gl.attachShader(program, shader)
    }
    gl.linkProgram(program)
    if (!gl.getProgramParameter(program, gl.LINK_STATUS) && !gl.isContextLost()) throw new Error(gl.getProgramInfoLog(program))
    const find = (names, how) => Object.fromEntries(names.map(name => [name, gl[how](program, name)]))
    return { program, lists: find(lists, "getAttribLocation"), numbers: find(numbers, "getUniformLocation") }
  }

  /** Numbers that change with every picture, `stride` bytes for each character. */
  stream(lists, parts, stride) {
    const { gl } = this, list = gl.createVertexArray(), buffer = gl.createBuffer()
    gl.bindVertexArray(list)
    gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
    for (const [name, count, type, start] of parts) {
      gl.enableVertexAttribArray(lists[name])
      if (type === gl.FLOAT) gl.vertexAttribPointer(lists[name], count, type, false, stride, start)
      else gl.vertexAttribIPointer(lists[name], count, type, stride, start)
      gl.vertexAttribDivisor(lists[name], 1)
    }
    return { list, buffer }
  }

  /** In real pixels. */
  resize(width, height) {
    if (this.canvas.width === width && this.canvas.height === height) return
    this.canvas.width = width
    this.canvas.height = height
    this.smallSheet = null
  }

  /** All characters, drawn once at the size they are needed in, so they stay sharp. */
  makeSheet(width, height, letterWidth) {
    const { gl } = this, canvas = document.createElement("canvas"), context = canvas.getContext("2d", { willReadFrequently: true })
    canvas.width = width * SHEET_COLUMNS
    canvas.height = height * SHEET_ROWS
    context.font = `700 100px ${FONT}`
    const size = letterWidth / context.measureText("M").width * 100, halfCapital = (context.measureText("H").actualBoundingBoxAscent || 73) / 200
    context.font = `700 ${size}px ${FONT}`
    context.textAlign = "center"
    context.fillStyle = "white"
    for (let i = 1; i < 95; i++) {
      context.save()
      context.beginPath()
      context.rect((i % SHEET_COLUMNS) * width, Math.floor(i / SHEET_COLUMNS) * height, width, height)
      context.clip()
      context.fillText(String.fromCharCode(SPACE + i), (i % SHEET_COLUMNS + 0.5) * width, (Math.floor(i / SHEET_COLUMNS) + 0.5) * height + halfCapital * size)
      context.restore()
    }
    const dots = context.getImageData(0, 0, canvas.width, canvas.height).data, ink = new Uint8Array(canvas.width * canvas.height)
    for (let i = 0; i < ink.length; i++) ink[i] = dots[i * 4 + 3]
    const sheet = gl.createTexture()
    gl.bindTexture(gl.TEXTURE_2D, sheet)
    gl.pixelStorei(gl.UNPACK_ALIGNMENT, 1)
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.R8, canvas.width, canvas.height, 0, gl.RED, gl.UNSIGNED_BYTE, ink)
    gl.generateMipmap(gl.TEXTURE_2D)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE)
    return sheet
  }

  /** `numbers` are whole numbers, except for the places and sizes of letters, which the graphics chip reads as fractions. */
  show(numbers) {
    const { gl, canvas } = this
    if (gl.isContextLost()) return
    const [columns, rows, count] = numbers, cells = columns * rows
    if (!this.smallSheet || this.columns !== columns) {
      const width = Math.max(3, Math.round(canvas.width / columns)), height = Math.max(4, Math.round(canvas.height / rows))
      if (this.smallSheet) gl.deleteTexture(this.smallSheet)
      this.smallSheet = this.makeSheet(width, height, width)
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR)
      this.columns = columns
    }
    // Words come in many sizes, so they share one big sheet that shrinks well.
    if (!this.bigSheet) {
      this.bigSheet = this.makeSheet(64, 128, 48)
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR)
    }
    gl.viewport(0, 0, canvas.width, canvas.height)
    gl.clear(gl.COLOR_BUFFER_BIT)

    gl.useProgram(this.page.program)
    gl.uniform2i(this.page.numbers.grid, columns, rows)
    this.stamp(this.cells, this.smallSheet, numbers.subarray(3, 3 + cells), cells)
    if (!count) return
    gl.useProgram(this.top.program)
    gl.uniform2f(this.top.numbers.shape, 64 / 48, 128 / 48 / 2)
    this.stamp(this.letters, this.bigSheet, numbers.subarray(3 + cells, 3 + cells + count * NUMBERS_PER_LETTER), count)
  }

  stamp({ list, buffer }, sheet, numbers, count) {
    const { gl } = this
    gl.bindVertexArray(list)
    gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
    gl.bufferData(gl.ARRAY_BUFFER, numbers, gl.DYNAMIC_DRAW)
    gl.bindTexture(gl.TEXTURE_2D, sheet)
    gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, count)
  }
}
