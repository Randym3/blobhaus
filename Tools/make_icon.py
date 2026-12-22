"""Draws the app icon: Mochi on a night background. Usage: python3 Tools/make_icon.py <output.icns>"""
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFont

FONT_FILES = ["/System/Library/Fonts/Menlo.ttc", "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"]
SIZE = 1024
MARGIN = 100
NIGHT = (17, 16, 27)
MOCHI = (255, 138, 184)
CHALK = (236, 236, 244)
BLOB = [
    "  .---.  ",
    " / o o \\ ",
    "(   u   )",
    "`-.___.-'",
]

image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
pen = ImageDraw.Draw(image)
pen.rounded_rectangle((MARGIN, MARGIN, SIZE - MARGIN, SIZE - MARGIN), radius=185, fill=NIGHT)

path = next(path for path in FONT_FILES if pathlib.Path(path).exists())
font = ImageFont.truetype(path, 125)
cell_width = font.getlength("M")
line_height = 135
left = (SIZE - cell_width * len(BLOB[0])) / 2
top = (SIZE - line_height * len(BLOB)) / 2 - 10
for row, line in enumerate(BLOB):
    for column, character in enumerate(line):
        color = CHALK if character in "ou" else MOCHI
        pen.text((left + column * cell_width, top + row * line_height), character, font=font, fill=color)

image.save(sys.argv[1])
