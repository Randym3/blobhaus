"""Turns the output of `swift run blobhaus-frames` into pictures.

Usage: swift run blobhaus-frames 60 15 | python3 Tools/render_frames.py <folder>
"""
import json
import pathlib
import sys
from functools import lru_cache
from multiprocessing import Pool

from PIL import Image, ImageDraw, ImageFont

FONT_FILES = ["/System/Library/Fonts/Menlo.ttc", "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"]
FONT_FILE = next(path for path in FONT_FILES if pathlib.Path(path).exists())
CELL = (10, 20)
# Letters can stand between pixels, so each is drawn at a few offsets.
STEPS = 4


@lru_cache(maxsize=None)
def grid_letter(character):
    mask = Image.new("L", CELL)
    ImageDraw.Draw(mask).text((0, 0), character, font=ImageFont.truetype(FONT_FILE, 16), fill=255)
    return mask


@lru_cache(maxsize=None)
def free_letter(code, size, right, down):
    """A letter around its own middle, moved by a fraction of a pixel."""
    side = int(size * 24) + 4
    large = Image.new("L", (side * STEPS, side * STEPS))
    font = ImageFont.truetype(FONT_FILE, max(4, round(16 * size * STEPS)))
    middle = side * STEPS / 2
    ImageDraw.Draw(large).text((middle + right, middle + down + 5.6 * size * STEPS), chr(code), font=font, fill=255, anchor="ms")
    return large.resize((side, side), Image.BOX)


@lru_cache(maxsize=64)
def light(radius):
    side = 64
    mask = Image.new("L", (side, side))
    mask.putdata([
        int(255 * max(0, 1 - ((x + 0.5 - side / 2) ** 2 + (y + 0.5 - side / 2) ** 2) ** 0.5 / (side / 2)) ** 2)
        for y in range(side) for x in range(side)
    ])
    return mask.resize((2 * radius, 2 * radius))


def rgb(color):
    return tuple(bytes.fromhex(color))


def draw_marks(picture, marks, scale=1.0):
    width, height = CELL[0] * scale, CELL[1] * scale
    for mark in marks:
        if "letters" in mark:
            numbers, colors = mark["letters"], mark["colors"]
            for index in range(len(numbers) // 4):
                code, x, y, size = numbers[index * 4:index * 4 + 4]
                x, y = x / 100 * width, y / 100 * height
                letter = free_letter(code, round(size / 100 * scale, 2), int(x % 1 * STEPS), int(y % 1 * STEPS))
                spot = (int(x) - letter.width // 2, int(y) - letter.height // 2)
                picture.paste(rgb(colors[index * 6:index * 6 + 6]), (*spot, spot[0] + letter.width, spot[1] + letter.height), letter)
        elif "shape" in mark:
            corners = mark["shape"]
            points = [(corners[i] / 100 * width, corners[i + 1] / 100 * height) for i in range(0, len(corners), 2)]
            ImageDraw.Draw(picture).polygon(points, fill=rgb(mark["color"]))
        else:
            x, y, radius, strength = mark["glow"]
            reach = int(radius / 100 * width)
            mask = light(reach).point(lambda value: int(value * strength / 100))
            left, top = int(x / 100 * width) - reach, int(y / 100 * height) - reach
            picture.paste(rgb(mark["color"]), (left, top, left + 2 * reach, top + 2 * reach), mask)


def draw_grid(frame):
    columns, rows = len(frame["text"][0]), len(frame["text"])
    size = (columns * CELL[0], rows * CELL[1])
    colors = Image.frombytes("RGB", (columns, rows), bytes.fromhex("".join(frame["colors"])))
    letters = Image.new("L", size)
    for row, text in enumerate(frame["text"]):
        for column, character in enumerate(text):
            if character != " ":
                letters.paste(grid_letter(character), (column * CELL[0], row * CELL[1]))
    picture = Image.new("RGB", size, rgb(frame["background"]))
    picture.paste(colors.resize(size, Image.NEAREST), mask=letters)
    return picture


def draw_picture(frame, backdrop):
    picture = Image.new("RGB", (int(frame["columns"] * CELL[0]), int(frame["rows"] * CELL[1])), rgb(frame["background"]))
    if backdrop:
        x, y = frame["offset"]
        picture.paste(still(backdrop, frame["zoom"]), (round(x * CELL[0]), round(y * CELL[1])))
    draw_marks(picture, frame["marks"])
    return picture


@lru_cache(maxsize=8)
def still(line, zoom):
    backdrop = json.loads(line)
    size = (int(backdrop["columns"] * CELL[0] * zoom), int(backdrop["rows"] * CELL[1] * zoom))
    picture = Image.new("RGB", size, rgb(backdrop["background"]))
    draw_marks(picture, backdrop["marks"], zoom)
    return picture


def draw(job):
    path, line, backdrop = job
    frame = json.loads(line)
    picture = draw_grid(frame) if "text" in frame else draw_picture(frame, backdrop)
    picture.save(path, quality=93)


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
