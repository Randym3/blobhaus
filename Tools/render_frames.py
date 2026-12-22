"""Turns the output of `swift run blobhaus-frames` into pictures.

Usage: swift run blobhaus-frames 60 10 | python3 Tools/render_frames.py <folder> [every nth frame]
"""
import json
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFont

FONT_FILES = ["/System/Library/Fonts/Menlo.ttc", "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"]
FONT_SIZE = 14
LINE_HEIGHT = 17
MARGIN = 14
NIGHT = (17, 16, 27)


def load_font():
    path = next(path for path in FONT_FILES if pathlib.Path(path).exists())
    return ImageFont.truetype(path, FONT_SIZE)


def draw(frame, font):
    cell_width = font.getlength("M")
    columns = len(frame["text"][0])
    size = (int(columns * cell_width) + 2 * MARGIN, len(frame["text"]) * LINE_HEIGHT + 2 * MARGIN)
    image = Image.new("RGB", size, NIGHT)
    pen = ImageDraw.Draw(image)
    for row, (line, colors) in enumerate(zip(frame["text"], frame["colors"])):
        for column, character in enumerate(line):
            if character != " ":
                color = "#" + colors[column * 6 : column * 6 + 6]
                pen.text((MARGIN + column * cell_width, MARGIN + row * LINE_HEIGHT), character, font=font, fill=color)
    return image


def main():
    folder = pathlib.Path(sys.argv[1])
    every = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    folder.mkdir(parents=True, exist_ok=True)
    font = load_font()
    for index, line in enumerate(sys.stdin):
        if index % every == 0:
            draw(json.loads(line), font).save(folder / f"{index:05}.png")


main()
