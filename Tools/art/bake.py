"""Renders every picture into Resources/Art. Run it through bake.sh.

usage: bake.py <plan.json> <output folder> <job> ...
Jobs: night-room, night-room-lit, day-room, day-room-lit, cutouts, blobs, critters, manifest, icon
"""
import colorsys
import json
import sys
from dataclasses import replace
from pathlib import Path

import bpy
from PIL import Image, ImageDraw, ImageFilter

import characters
import room
import studio

SPRITE_SIZE = (132, 104)
SPRITE_ANCHOR = (66, 68)
ROOMS = {
    "night-room": room.NIGHT,
    "night-room-lit": replace(room.NIGHT, laptops_on=True),
    "day-room": room.DAY,
    "day-room-lit": replace(room.DAY, laptops_on=True),
}
ROOM_SAMPLES, SPRITE_SAMPLES, MASK_SAMPLES = 160, 96, 16


def render_room(plan, path, style):
    studio.empty_studio(ROOM_SAMPLES, transparent=True)
    room.build(plan, style)
    studio.aim_camera((studio.STAGE_WIDTH / 2, studio.STAGE_HEIGHT / 2), studio.STAGE_WIDTH, studio.STAGE_HEIGHT)
    studio.render(path)


# MARK: Cutouts

def cut_out_furniture(plan, art, drafts):
    """Cuts each piece of furniture out of the finished room, so blobs can walk behind it."""
    rooms = {name: Image.open(drafts / f"{name}.png").convert("RGB") for name in ROOMS}
    scene = studio.empty_studio(MASK_SAMPLES, transparent=True)
    scene.cycles.use_denoising = False
    pieces = room.build(plan, room.NIGHT)
    studio.aim_camera((studio.STAGE_WIDTH / 2, studio.STAGE_HEIGHT / 2), studio.STAGE_WIDTH, studio.STAGE_HEIGHT)
    for thing in scene.objects:
        thing.hide_render = thing.type != "CAMERA"

    places = {}
    for name, things in pieces.items():
        for thing in things:
            thing.hide_render = False
        studio.render(drafts / "mask.png")
        for thing in things:
            thing.hide_render = True
        mask = Image.open(drafts / "mask.png").getchannel("A")
        # Whole points, so the cutout lands exactly on the room behind it.
        left, top, right, bottom = mask.getbbox()
        frame = (left // 2 * 2, top // 2 * 2, (right + 1) // 2 * 2, (bottom + 1) // 2 * 2)
        for room_name, picture in rooms.items():
            if room_name.endswith("-lit") and not name.startswith("desk"):
                continue
            cutout = picture.copy()
            cutout.putalpha(mask)
            cutout_name = room_name.replace("room", name)
            cutout.crop(frame).save(art / f"{cutout_name}.png")
            places[cutout_name] = {"x": -(frame[0] // 2), "y": -(frame[1] // 2)}
    (drafts / "cutouts.json").write_text(json.dumps(places))


# MARK: Characters

def render_sprite(path, *model):
    studio.empty_studio(SPRITE_SAMPLES, transparent=True)
    characters.light_up()
    for build in model:
        build()
    middle = (
        studio.ORIGIN[0] + SPRITE_SIZE[0] / 2 - SPRITE_ANCHOR[0],
        studio.ORIGIN[1] + SPRITE_SIZE[1] / 2 - SPRITE_ANCHOR[1],
    )
    studio.aim_camera(middle, *SPRITE_SIZE)
    studio.render(path)


def bottom_shade(top):
    """Darker, fuller, and a little bluer."""
    hue, light, fullness = colorsys.rgb_to_hls(*(int(top[i:i + 2], 16) / 255 for i in (0, 2, 4)))
    channels = colorsys.hls_to_rgb(min(hue + 0.035, 0.56), light * 0.42, min(1, max(0.35, fullness * 0.8)))
    return "".join(f"{round(c * 255):02x}" for c in channels)


def render_blobs(plan, art):
    front = characters.TURN["south"]
    typing = characters.TURN["southEast"]

    def screen_light():
        studio.sun("7dffd0", 2.4, 1, 0.1, -0.12, softness=30)

    looks = {}
    for direction, turn in characters.TURN.items():
        if direction in characters.FACES_AWAY:
            looks[direction] = []
        else:
            looks[direction] = [lambda turn=turn: characters.open_eyes(turn)]
            looks[f"{direction}-blink"] = [lambda turn=turn: characters.closed_eyes(turn)]
    looks["typing"] = [lambda: characters.open_eyes(typing, up=16), screen_light]
    looks["typing-blink"] = [lambda: characters.closed_eyes(typing, up=12), screen_light]
    looks["reading"] = [lambda: characters.open_eyes(front, up=20), characters.book]
    looks["reading-blink"] = [lambda: characters.closed_eyes(front, up=16), characters.book]
    looks["asking"] = [lambda: characters.open_eyes(front, size=1.3)]

    for persona in plan["personas"]:
        name, top = persona["name"].lower(), persona["color"]
        for look, model in looks.items():
            render_sprite(art / f"{name}-{look}.png", lambda: characters.blob(top, bottom_shade(top)), *model)


def render_critters(art):
    for step in (0, 1):
        for direction in characters.TURN:
            turn = room_angle(direction)
            render_sprite(art / f"roach-{direction}-{step}.png", lambda: characters.roach(turn, step))
        render_sprite(art / f"roach-flipped-{step}.png", lambda: characters.roach(60, step, on_its_back=True))
        for side, name in [(-1, "left"), (1, "right")]:
            render_sprite(art / f"broom-{name}-{step}.png", lambda: characters.broom(side, 0.12 * step - 0.06))
    render_sprite(art / "roach-splat.png", characters.splat)
    draw_shadow(art / "shadow.png")


def room_angle(direction):
    clockwise = ["south", "southWest", "west", "northWest", "north", "northEast", "east", "southEast"]
    return 45 + 45 * clockwise.index(direction)


def draw_shadow(path):
    scale = studio.PIXELS_PER_POINT
    size = tuple(side * scale for side in SPRITE_SIZE)
    shade = Image.new("L", size)
    x, y = (side * scale for side in SPRITE_ANCHOR)
    ImageDraw.Draw(shade).ellipse((x - 27 * scale, y - 14 * scale, x + 27 * scale, y + 14 * scale), fill=170)
    shadow = Image.new("RGBA", size, (2, 8, 8, 0))
    shadow.putalpha(shade.filter(ImageFilter.GaussianBlur(6 * scale)))
    shadow.save(path)


# MARK: Manifest

def write_manifest(art, drafts):
    """Says which point of each picture sits on its place in the room."""
    places = json.loads((drafts / "cutouts.json").read_text())
    for name in ("night-room", "day-room"):
        Image.open(drafts / f"{name}.png").save(art / f"{name}.png")
    pictures = {}
    for file in sorted(art.glob("*.png")):
        width, height = Image.open(file).size
        if file.stem.endswith("-room"):
            anchor = {"x": 0, "y": 0}
        else:
            anchor = places.get(file.stem, {"x": SPRITE_ANCHOR[0], "y": SPRITE_ANCHOR[1]})
        pictures[file.stem] = {**anchor, "width": width / studio.PIXELS_PER_POINT, "height": height / studio.PIXELS_PER_POINT}
    (art / "manifest.json").write_text(json.dumps(pictures, indent=1, sort_keys=True))


# MARK: App icon

def render_icon(plan, drafts, path):
    size, margin = 1024, 100
    minty = next(persona["color"] for persona in plan["personas"] if persona["name"] == "Minty")
    scene = studio.empty_studio(SPRITE_SAMPLES, transparent=True)
    characters.light_up()
    characters.blob(minty, bottom_shade(minty))
    characters.open_eyes(characters.TURN["south"], size=1.15)
    studio.aim_camera((studio.ORIGIN[0], studio.ORIGIN[1] - 27), 100, 100)
    scene.render.resolution_x = scene.render.resolution_y = size
    studio.render(drafts / "icon.png")

    plate = Image.new("L", (size, size))
    ImageDraw.Draw(plate).rounded_rectangle((margin, margin, size - margin, size - margin), radius=185, fill=255)
    halo = Image.new("L", (size, size))
    ImageDraw.Draw(halo).ellipse((212, 300, 812, 900), fill=110)
    icon = Image.new("RGBA", (size, size), (9, 22, 23))
    icon.paste((32, 120, 96), mask=halo.filter(ImageFilter.GaussianBlur(120)))
    icon.alpha_composite(Image.open(drafts / "icon.png"))
    icon.putalpha(plate)
    icon.save(path)


def main():
    plan = json.loads(Path(sys.argv[1]).read_text())
    art = Path(sys.argv[2]).resolve()
    drafts = art.parent.parent / ".build" / "art"
    art.mkdir(parents=True, exist_ok=True)
    drafts.mkdir(parents=True, exist_ok=True)
    jobs = {
        **{name: lambda name=name: render_room(plan, drafts / f"{name}.png", ROOMS[name]) for name in ROOMS},
        "cutouts": lambda: cut_out_furniture(plan, art, drafts),
        "blobs": lambda: render_blobs(plan, art),
        "critters": lambda: render_critters(art),
        "manifest": lambda: write_manifest(art, drafts),
        "icon": lambda: render_icon(plan, drafts, art.parent / "Blobhaus.icns"),
    }
    for job in sys.argv[3:] or jobs:
        jobs[job]()


main()
