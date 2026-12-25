"""Makes the app icon. Usage: swift run blobhaus-frames icon | python3 Tools/make_icon.py Resources/Blobhaus.icns"""
import sys

from PIL import Image, ImageDraw

from render_frames import draw, frames

SIZE, MARGIN = 1024, 100

side = SIZE - 2 * MARGIN
picture = draw(next(frames(sys.stdin.buffer)))
# The middle of the picture, as a square.
left = (picture.width - picture.height) // 2
picture = picture.crop((left, 0, left + picture.height, picture.height)).resize((side, side), Image.LANCZOS)

plate = Image.new("L", (SIZE, SIZE))
ImageDraw.Draw(plate).rounded_rectangle((MARGIN, MARGIN, SIZE - MARGIN, SIZE - MARGIN), radius=185, fill=255)
icon = Image.new("RGBA", (SIZE, SIZE))
icon.paste(picture, (MARGIN, MARGIN))
icon.putalpha(plate)
icon.save(sys.argv[1])
