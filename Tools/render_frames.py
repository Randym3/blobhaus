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
CELL = (10, 20)
FONT = ImageFont.truetype(next(path for path in FONT_FILES if pathlib.Path(path).exists()), 16)


@lru_cache(maxsize=None)
def glyph(character):
    mask = Image.new("L", CELL)
    ImageDraw.Draw(mask).text((0, 0), character, font=FONT, fill=255)
    return mask


def draw(job):
    path, line = job
    frame = json.loads(line)
    columns, rows = len(frame["text"][0]), len(frame["text"])
    backgrounds = Image.frombytes("RGB", (columns, rows), bytes.fromhex("".join(frame["backgrounds"])))
    colors = Image.frombytes("RGB", (columns, rows), bytes.fromhex("".join(frame["colors"])))
    size = (columns * CELL[0], rows * CELL[1])
    letters = Image.new("L", size)
    for row, text in enumerate(frame["text"]):
        for column, character in enumerate(text):
            if character != " ":
                letters.paste(glyph(character), (column * CELL[0], row * CELL[1]))
    picture = backgrounds.resize(size, Image.NEAREST)
    picture.paste(colors.resize(size, Image.NEAREST), mask=letters)
    picture.save(path, quality=93)


def main():
    folder = pathlib.Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    with Pool() as workers:
        jobs = ((folder / f"{index:05}.jpg", line) for index, line in enumerate(sys.stdin))
        for _ in workers.imap_unordered(draw, jobs, chunksize=8):
            pass


if __name__ == "__main__":
    main()
