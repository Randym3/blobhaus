"""Turns the output of `swift run blobhaus-frames` into pictures. Needs `pip install skia-python`.

Usage: swift run blobhaus-frames 60 15 | python3 Tools/render_frames.py <folder>
"""
import json
import pathlib
import sys
from functools import lru_cache
from multiprocessing import Pool

import skia

FONT_FILES = ["/System/Library/Fonts/Menlo.ttc", "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"]
FONT_FILE = next(path for path in FONT_FILES if pathlib.Path(path).exists())
# Pixels for each column. A row is twice as tall.
COLUMN = 10
# The width of a letter, for a font of size 1.
LETTER = 0.602


@lru_cache(maxsize=None)
def font(size):
    font = skia.Font(typeface(), size)
    font.setSubpixel(True)
    font.setEdging(skia.Font.Edging.kAntiAlias)
    return font


@lru_cache(maxsize=1)
def typeface():
    return skia.Typeface.MakeFromFile(FONT_FILE, 1 if FONT_FILE.endswith("ttc") else 0)


def ink(color, opacity=1.0):
    return skia.Color(*bytes.fromhex(color), round(255 * min(1, opacity)))


def paint(color=skia.ColorBLACK, **more):
    return skia.Paint(AntiAlias=True, Color=color, **more)


def path_of(outlines, is_closed):
    """Smooth outlines pass through the middle between each two points, and bend toward the points."""
    path = skia.Path()
    for smooth, *numbers in outlines:
        points = [(numbers[i] / 100, numbers[i + 1] / 50) for i in range(0, len(numbers), 2)]
        if not smooth:
            path.addPoly([skia.Point(*point) for point in points], is_closed)
            continue
        between = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(points, points[1:] + points[:1])]
        if is_closed:
            path.moveTo(*between[-1])
            for point, middle in zip(points, between):
                path.quadTo(*point, *middle)
            path.close()
        else:
            path.moveTo(*points[0])
            for point, middle in zip(points[1:-1], between[1:-1]):
                path.quadTo(*point, *middle)
            path.lineTo(*points[-1])
    return path


def shader(mark):
    colors = [ink(color, opacity) for color, opacity, _ in mark["stops"]]
    shares = [share for _, _, share in mark["stops"]]
    if "fade" in mark:
        x, y, end_x, end_y = mark["fade"]
        return skia.GradientShader.MakeLinear([(x, y * 2), (end_x, end_y * 2)], colors, shares)
    x, y, radius, squash = mark["round"]
    matrix = skia.Matrix().setScale(1, squash, x, y * 2)
    return skia.GradientShader.MakeRadial((x, y * 2), radius, colors, shares, localMatrix=matrix)


def draw_letters(canvas, mark):
    styles = {}
    numbers, colors = mark["letters"], mark["colors"]
    for index in range(len(numbers) // 5):
        code, x, y, size, opacity = numbers[index * 5:index * 5 + 5]
        points = styles.setdefault((colors[index * 6:index * 6 + 6], size, opacity), ([], []))
        points[0].append(code)
        points[1].append(skia.Point(x / 100 - size / 200, y / 50 + size / 100 * 0.605))
    for (color, size, opacity), (codes, points) in styles.items():
        letters = font(size / 100 / LETTER)
        builder = skia.TextBlobBuilder()
        builder.allocRunPos(letters, letters.textToGlyphs(bytes(codes).decode()), points)
        canvas.drawTextBlob(builder.make(), 0, 0, paint(ink(color, opacity / 100)))


def draw_marks(canvas, marks):
    """One unit is one column, in both directions."""
    for mark in marks:
        if "letters" in mark:
            draw_letters(canvas, mark)
        elif "shapes" in mark:
            brush = paint(ink(mark["color"], mark["opacity"])) if "color" in mark else paint(Shader=shader(mark))
            canvas.drawPath(path_of(mark["shapes"], True), brush)
        elif "lines" in mark:
            brush = paint(
                ink(mark["color"], mark["opacity"]), Style=skia.Paint.kStroke_Style, StrokeWidth=mark["width"],
                StrokeCap=skia.Paint.kRound_Cap, StrokeJoin=skia.Paint.kRound_Join,
            )
            canvas.drawPath(path_of(mark["lines"], mark["isClosed"]), brush)
        elif "stamp" in mark:
            x, y = mark["corner"]
            canvas.save()
            canvas.translate(x, y * 2)
            canvas.clipRect(skia.Rect.MakeWH(mark["stamp"]["columns"], mark["stamp"]["rows"] * 2))
            draw_marks(canvas, mark["stamp"]["marks"])
            canvas.restore()
        else:
            x, y, radius, squash, strength = mark["glow"]
            shares = [0, 0.25, 0.5, 0.75, 1]
            light = {"stops": [(mark["color"], strength * (1 - share) ** 2, share) for share in shares], "round": (x, y, radius, squash)}
            canvas.drawOval(skia.Rect.MakeLTRB(x - radius, y * 2 - radius * squash, x + radius, y * 2 + radius * squash), paint(Shader=shader(light)))


def surface(columns, rows, scale, background):
    surface = skia.Surface(round(columns * scale), round(rows * 2 * scale))
    canvas = surface.getCanvas()
    canvas.clear(ink(background))
    canvas.scale(scale, scale)
    return surface, canvas


@lru_cache(maxsize=4)
def still(line, scale):
    backdrop = json.loads(line)
    picture, canvas = surface(backdrop["columns"], backdrop["rows"], scale, backdrop["background"])
    draw_marks(canvas, backdrop["marks"])
    return picture.makeImageSnapshot()


def draw(job):
    path, line, backdrop = job
    frame = json.loads(line)
    picture, canvas = surface(frame["columns"], frame["rows"], COLUMN, frame["background"])
    if backdrop:
        x, y = frame["offset"]
        canvas.save()
        canvas.resetMatrix()
        canvas.drawImage(still(backdrop, COLUMN * frame["zoom"]), x * COLUMN, y * 2 * COLUMN)
        canvas.restore()
    draw_marks(canvas, frame["marks"])
    kind = skia.kPNG if path.suffix == ".png" else skia.kJPEG
    picture.makeImageSnapshot().save(str(path), kind)


def jobs(folder, lines):
    backdrop = None
    for index, line in enumerate(lines):
        if '"newBackdrop"' in line:
            backdrop = json.dumps(json.loads(line)["newBackdrop"])
        yield folder / f"{index:05}.jpg", line, backdrop


def main():
    folder = pathlib.Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    with Pool() as workers:
        for _ in workers.imap_unordered(draw, jobs(folder, sys.stdin), chunksize=8):
            pass


if __name__ == "__main__":
    main()
