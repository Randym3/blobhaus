"""Turns `blobhaus-frames demo` output into JPEG frames, drawn the way the Mac app draws them.

usage: swift run blobhaus-frames demo 60 30 | python3 Tools/render_demo.py <output folder> [pixels per point]
"""
import json
import sys
from functools import lru_cache
from multiprocessing import Pool
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ART = Path(__file__).resolve().parent.parent / "Resources" / "Art"
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
WIDTH, HEIGHT = 1200, 840
OUTPUT = Path(sys.argv[1])
SCALE = float(sys.argv[2]) if len(sys.argv) > 2 else 1.6
ANCHORS = json.loads((ART / "manifest.json").read_text())


@lru_cache(maxsize=4000)
def picture(name, width, height, opacity):
    image = Image.open(ART / f"{name}.png").convert("RGBA").resize((width, height), Image.LANCZOS)
    if opacity < 100:
        image.putalpha(image.getchannel("A").point(lambda a: a * opacity // 100))
    return image


@lru_cache(maxsize=1000)
def text_image(text, color, size, style):
    font = ImageFont.truetype(FONT, size)
    left, top, right, bottom = font.getbbox(text)
    ascent, descent = font.getmetrics()
    pad = round(8 * SCALE)
    image = Image.new("RGBA", (right + 2 * pad, ascent + descent + 2 * pad), (*color, 0))
    draw = ImageDraw.Draw(image)
    inset = round(3 * SCALE)
    frame = (inset, pad - inset // 2, image.width - inset, image.height - pad + inset // 2)
    if style == "tag":
        draw.rounded_rectangle(frame, radius=(frame[3] - frame[1]) / 2, fill=(6, 16, 16, 175))
    if style == "bubble":
        draw.rounded_rectangle(frame, radius=5 * SCALE, fill=(10, 30, 28, 235), outline=(*color, 255), width=max(1, round(SCALE)))
    if style == "glowing":
        halo = Image.new("L", image.size)
        ImageDraw.Draw(halo).text((pad, pad), text, font=font, fill=255)
        image.putalpha(halo.filter(ImageFilter.GaussianBlur(3 * SCALE)))
        draw = ImageDraw.Draw(image)
    draw.text((pad, pad), text, font=font, fill=(*color, 255))
    return image


def draw(numbered_line):
    number, line = numbered_line
    scene = json.loads(line)
    frame = Image.new("RGB", (round(WIDTH * SCALE), round(HEIGHT * SCALE)), "#" + scene["backdrop"])
    for item in scene["pictures"]:
        anchor = ANCHORS[item["name"]]
        size = (round(anchor["width"] * item["across"] * SCALE), round(anchor["height"] * item["up"] * SCALE))
        image = picture(item["name"], *size, round(item["opacity"] * 100))
        place = (item["x"] - anchor["x"] * item["across"], item["y"] - anchor["y"] * item["up"])
        frame.paste(image, tuple(round(side * SCALE) for side in place), image)
    for item in scene["captions"]:
        color = tuple(int(item["color"][i:i + 2], 16) for i in (0, 2, 4))
        image = text_image(item["text"], color, round(item["size"] * SCALE), item["style"])
        left = item["x"] * SCALE - (image.width / 2 if item["alignment"] == "center" else 8 * SCALE)
        mask = image.getchannel("A").point(lambda a: int(a * item["opacity"]))
        frame.paste(image, (round(left), round(item["y"] * SCALE - image.height / 2)), mask)
    frame.save(OUTPUT / f"{number:05}.jpg", quality=93)


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with Pool() as workers:
        for _ in workers.imap_unordered(draw, enumerate(sys.stdin), chunksize=8):
            pass
