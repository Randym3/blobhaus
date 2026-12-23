"""Makes the app icon. Usage: swift run blobhaus-frames icon | python3 Tools/make_icon.py Resources/Blobhaus.icns"""
import pathlib
import sys
import tempfile

from PIL import Image, ImageDraw

from render_frames import draw

SIZE, MARGIN = 1024, 100

with tempfile.TemporaryDirectory() as folder:
    path = pathlib.Path(folder) / "icon.png"
    draw((path, sys.stdin.read(), None))
    side = SIZE - 2 * MARGIN
    picture = Image.open(path).resize((side, side), Image.LANCZOS)

plate = Image.new("L", (SIZE, SIZE))
ImageDraw.Draw(plate).rounded_rectangle((MARGIN, MARGIN, SIZE - MARGIN, SIZE - MARGIN), radius=185, fill=255)
icon = Image.new("RGBA", (SIZE, SIZE))
icon.paste(picture, (MARGIN, MARGIN))
icon.putalpha(plate)
icon.save(sys.argv[1])
