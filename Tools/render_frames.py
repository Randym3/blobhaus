"""Turns the output of `swift run blobhaus-frames` into pictures. Needs `pip install pillow numpy`.

Usage: swift run blobhaus-frames 60 15 | python3 Tools/render_frames.py <folder>
"""
import pathlib
import struct
import sys
from functools import lru_cache
from multiprocessing import Pool

import numpy as np
from PIL import Image, ImageDraw, ImageFont

FONT_FILES = [("/System/Library/Fonts/Menlo.ttc", 1), ("/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf", 0)]
FONT_FILE, FONT_INDEX = next(font for font in FONT_FILES if pathlib.Path(font[0]).exists())
# The width of a letter, for a font of size 1.
LETTER = 0.602
# Places are measured in these cells. A row is twice as tall as a column is wide.
COLUMNS, ROWS = 150, 46
WIDTH = 1500
PAPER = (10, 11, 16)


@lru_cache(maxsize=None)
def character(code, width, height, size):
    """How much ink each pixel of a character gets."""
    font = ImageFont.truetype(FONT_FILE, max(4, round(size)), index=FONT_INDEX)
    _, top, _, bottom = font.getbbox("H")
    image = Image.new("L", (width, height))
    ImageDraw.Draw(image).text(((width - font.getlength(chr(code))) / 2, height / 2 - (top + bottom) / 2), chr(code), font=font, fill=255)
    return image


@lru_cache(maxsize=2)
def all_characters(width, height):
    sheet = np.zeros((128, height, width), np.uint8)
    for code in range(33, 127):
        sheet[code] = np.asarray(character(code, width * 4, height * 4, width * 4 / LETTER).resize((width, height), Image.BOX))
    return sheet


def draw_page(columns, rows, cells):
    width, height = round(WIDTH / columns), round(WIDTH * ROWS * 2 / COLUMNS / rows)
    ink = all_characters(width, height)[(cells >> 24).reshape(rows, columns)]
    ink = ink.transpose(0, 2, 1, 3).reshape(rows * height, columns * width).astype(np.uint16)
    picture = np.empty((*ink.shape, 3), np.uint8)
    for channel, shift in enumerate((16, 8, 0)):
        color = ((cells >> shift) & 255).astype(np.uint16).reshape(rows, columns).repeat(height, 0).repeat(width, 1)
        picture[..., channel] = np.maximum(ink * color // 255, PAPER[channel])
    return Image.fromarray(picture)


def draw(frame):
    """`frame` is what `frames` gives."""
    _, columns, rows, cells, letters = frame
    picture = draw_page(columns, rows, cells)
    across, down = picture.width / COLUMNS, picture.height / ROWS
    for code, x, y, size, opacity, color in letters:
        width = size * across
        ink = character(int(code), round(width * 1.4) + 4, round(width * 2.4) + 4, width / LETTER)
        if opacity < 0.995:
            ink = ink.point(lambda value: int(value * opacity))
        color = int(color)
        corner = (round(x * across - ink.width / 2), round(y * down - ink.height / 2))
        picture.paste((color >> 16, color >> 8 & 255, color & 255), corner, ink)
    return picture


def frames(stream):
    """Reads what `write` in Sources/blobhaus-frames/main.swift writes: notes, columns, rows, characters, letters."""
    while head := stream.read(16):
        notes_length, columns, rows, count = struct.unpack("<4I", head)
        notes = stream.read(notes_length)
        cells = np.frombuffer(stream.read(columns * rows * 4), "<u4")
        letters = np.frombuffer(stream.read(count * 24), "<f4").reshape(count, 6)
        yield notes, columns, rows, cells, letters


def save(job):
    path, frame = job
    draw(frame).save(path, quality=92)


def main():
    folder = pathlib.Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    jobs = ((folder / f"{index:05}.jpg", frame) for index, frame in enumerate(frames(sys.stdin.buffer)))
    with Pool() as workers:
        for _ in workers.imap_unordered(save, jobs, chunksize=8):
            pass


if __name__ == "__main__":
    main()
