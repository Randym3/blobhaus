"""Models the office. Every piece of furniture is built inside its area on the floor plan."""
import math
import random
from dataclasses import dataclass

import bpy
from mathutils import Matrix

from studio import ball, box, cylinder, glow, lamp, paint, rod, set_ambient, spot, sun, writing

SIGN_FONT = "/usr/share/fonts/truetype/jetbrains-mono/JetBrainsMono-Bold.ttf"
WALL_HEIGHT = 3.0

DARK_METAL, STEEL = "12201f", "8fa8a3"
MINT, LIME, TEAL, WARM = "5dffc0", "b4ff6a", "3fd0ff", "ffb35c"


@dataclass(frozen=True)
class Style:
    """The colors that differ between the dark room and the light one."""
    floor: str
    floor_tile: str
    wall: str
    trim: str
    shell: str
    table: str
    wood: str
    cloth: str
    cushion: str
    fabric: str
    strip: str
    is_day: bool = False
    laptops_on: bool = False


NIGHT = Style(
    floor="1b2f33", floor_tile="22393d", wall="27474a", trim="10201f", shell="24504a", table="2b5a52", wood="20443f",
    cloth="266055", cushion="2f7a68", fabric="28594f", strip=MINT,
)
DAY = Style(
    floor="93aca4", floor_tile="a3bab3", wall="dbe8e3", trim="7d9c93", shell="a9c8bd", table="e3ece7", wood="8fb3a6",
    cloth="5fa893", cushion="7cc4ae", fabric="8dbfae", strip="14c48c", is_day=True,
)


def build(plan, style):
    """Returns the objects of each piece of furniture, by name."""
    chance = random.Random(7)
    _shell(plan, style)
    _decorations(plan, chance, style)
    _lights(style)
    pieces = {}
    for furniture in plan["furniture"]:
        name, x, y = furniture["name"], furniture["x"], furniture["y"]
        before = set(bpy.data.objects)
        kind = name.rstrip("0123456789").rstrip("-")
        _builders[kind](x, y, random.Random(name), style)
        pieces[name] = list(set(bpy.data.objects) - before)
    return pieces


# MARK: Floor and walls

def _shell(plan, style):
    width, depth = plan["width"], plan["depth"]
    box((0, width), (0, depth), (-0.35, -0.06), paint(style.trim, 0.6), 0.05)
    tile = 1.5
    for column in range(round(width / tile)):
        for row in range(round(depth / tile)):
            shade = style.floor if (column + row) % 2 else style.floor_tile
            box((column * tile, (column + 1) * tile), (row * tile, (row + 1) * tile), (-0.1, 0),
                paint(shade, 0.32, coat=0.25), 0.012)
    box((-0.25, 0), (-0.25, depth), (-0.35, WALL_HEIGHT), paint(style.wall, 0.7), 0.04)
    box((0, width), (-0.25, 0), (-0.35, WALL_HEIGHT), paint(style.wall, 0.7), 0.04)
    for y in _steps(0, depth, 1.5):
        box((0, 0.05), (y - 0.03, y + 0.03), (0, WALL_HEIGHT), paint(style.trim, 0.6), 0.01)
    for x in _steps(0, width, 1.5):
        box((x - 0.03, x + 0.03), (0, 0.05), (0, WALL_HEIGHT), paint(style.trim, 0.6), 0.01)
    box((0, 0.1), (0, depth), (0, 0.16), paint(style.trim, 0.5), 0.02)
    box((0, width), (0, 0.1), (0, 0.16), paint(style.trim, 0.5), 0.02)
    box((0, 0.06), (0, depth), (0.17, 0.2), glow(style.strip, 1.6), 0)
    box((0, width), (0, 0.06), (0.17, 0.2), glow(style.strip, 1.6), 0)
    box((-0.25, 0.06), (-0.25, depth), (WALL_HEIGHT, WALL_HEIGHT + 0.08), paint(style.trim, 0.4), 0.02)
    box((0.06, width), (-0.25, 0.06), (WALL_HEIGHT, WALL_HEIGHT + 0.08), paint(style.trim, 0.4), 0.02)


def _steps(start, end, step):
    return [start + step * i for i in range(1, math.ceil((end - start) / step))]


def _decorations(plan, chance, style):
    # The name in lights.
    writing("BLOBHAUS", 0.12, 6.35, 1.95, 0.8, glow(MINT, 2.6), "left", 0.015, SIGN_FONT)
    box((0.02, 0.07), (4.35, 8.35), (1.42, 2.5), paint(DARK_METAL, 0.35, coat=0.5), 0.06)

    # The door.
    door = plan["door"]["y"]
    box((0, 0.1), (door - 0.75, door + 0.75), (0, 2.25), paint(DARK_METAL, 0.4, 0.6), 0.05)
    box((0.06, 0.15), (door - 0.6, door + 0.6), (0.05, 2.1), paint(style.shell, 0.45), 0.05)
    box((0.13, 0.17), (door - 0.35, door + 0.35), (1.35, 1.8), glow(MINT, 1.2), 0.03)
    ball(0.2, door - 0.45, 1.0, 0.07, paint(STEEL, 0.2, 1))
    cylinder(1.0, door, (0, 0.03), 0.62, paint(style.fabric, 0.9))
    cylinder(1.0, door, (0, 0.036), 0.5, paint(style.cushion, 0.9))

    # Wall screens: one plots, one lists.
    _wall_screen((10.6, 14.4), (1.35, 2.65), chance)

    # House rules.
    writing("NO BUGS", 1.9, 0.12, 2.1, 0.46, glow("ff9a3c", 2), "right", 0.015, SIGN_FONT)
    box((0.75, 3.05), (0.02, 0.07), (1.75, 2.45), paint(DARK_METAL, 0.35, coat=0.5), 0.05)

    # Rugs.
    cylinder(12.6, 2.4, (0, 0.03), 2.15, paint(style.trim, 0.95))
    cylinder(12.6, 2.4, (0, 0.036), 2.02, paint(style.fabric, 0.95))
    box((10.6, 14.5), (6.6, 11.3), (0, 0.035), paint(style.trim, 0.95), 0.015)
    box((10.75, 14.35), (6.75, 11.15), (0, 0.042), paint(style.fabric, 0.95), 0.015)

    for cushion in plan["cushions"]:
        x, y = cushion["x"], cushion["y"]
        ball(x, y, 0.12, 0.62, paint(style.cushion, 0.85), (1, 1, 0.3))
        ball(x, y, 0.23, 0.42, paint(style.fabric, 0.85), (1, 1, 0.2))


def _wall_screen(x, z, chance):
    box(x, (0.02, 0.14), z, paint(DARK_METAL, 0.3, 0.7), 0.05)
    left, right, low, high = x[0] + 0.1, x[1] - 0.1, z[0] + 0.1, z[1] - 0.1
    box((left, right), (0.13, 0.15), (low, high), glow("0c3a33", 0.9), 0)
    for i in range(1, 5):
        height = low + (high - low) * i / 5
        box((left, right), (0.15, 0.155), (height, height + 0.008), glow("1f7a68", 0.8), 0)
    level, points = 0.3, []
    for i in range(24):
        level = min(0.92, max(0.1, level + chance.uniform(-0.12, 0.17)))
        points.append((left + (right - left) * (i + 0.5) / 24, low + (high - low) * level))
    for (x0, z0), (x1, z1) in zip(points, points[1:]):
        rod((x0, 0.17, z0), (x1, 0.17, z1), 0.018, glow(LIME, 4))
    for px, pz in points[::3]:
        box((px - 0.05, px + 0.05), (0.15, 0.16), (low, pz - 0.05), glow(MINT, 0.7), 0)


def _lights(style):
    lamp(MINT, 34, 0.9, 6.35, 2.3, 1.2)
    if style.is_day:
        set_ambient("eaf6ff", 0.6)
        sun("fff1d8", 3.0, 0.5, 0.95, 1.5, softness=6)
        return
    sun("d5f5ea", 3.2, 0.55, 0.9, 1.5, softness=14)
    sun("6fc8ff", 0.9, -0.6, 0.5, 0.8, softness=30)
    lamp("8fffd6", 220, 5.5, 6.5, 6.5, 4)
    lamp(MINT, 26, 12.5, 1.0, 3.2, 1.2)
    lamp(WARM, 45, 12.4, 9.0, 3.2, 1.5)


# MARK: Furniture

def _desk(x, y, chance, style):
    top = 0.62
    box(x, y, (top - 0.08, top), paint(style.table, 0.4, coat=0.4), 0.035)
    box((x[0] + 0.12, x[1] - 0.1), (y[0] + 0.06, y[0] + 0.14), (0, top - 0.06), paint(DARK_METAL, 0.4, 0.5), 0.02)
    box((x[0] + 0.12, x[1] - 0.1), (y[1] - 0.14, y[1] - 0.06), (0, top - 0.06), paint(DARK_METAL, 0.4, 0.5), 0.02)
    box((x[1] - 0.12, x[1] - 0.07), (y[0] + 0.1, y[1] - 0.1), (0.2, top - 0.06), paint(style.shell, 0.6), 0.02)
    _laptop(x[0] + 0.1, sum(y) / 2, top, chance, style.laptops_on)
    _mug(x[0] + 0.3, y[0] + 0.16, top, chance, style)


def _laptop(x, y, z, chance, is_on):
    """The keyboard starts at `x` and the screen stands at the far end, facing back toward `x`."""
    aluminum = paint("d3dedb", 0.35, 0.6)
    deep, half, thick = 0.7, 0.58, 0.045
    box((x, x + deep), (y - half, y + half), (z, z + thick), aluminum, 0.015)
    for row in range(5):
        for column in range(11):
            key_x, key_y = x + 0.24 + row * 0.06, y - 0.44 + column * 0.081
            material = glow(MINT, 0.9) if is_on and chance.random() < 0.5 else paint("0e1716", 0.5)
            box((key_x, key_x + 0.048), (key_y, key_y + 0.064), (z + thick, z + thick + 0.012), material, 0.004)
    box((x + 0.05, x + 0.2), (y - 0.13, y + 0.13), (z + thick, z + thick + 0.004), paint("9fb0ab", 0.2, 0.8), 0.002)

    # The lid is built lying flat on the origin, then stood up.
    before = set(bpy.data.objects)
    height = 0.8
    box((0, thick), (-half, half), (0, height), aluminum, 0.015)
    box((-0.004, 0.002), (-half + 0.03, half - 0.03), (0.03, height - 0.03), glow("0b4a3c", 1.6) if is_on else paint("060c0b", 0.1), 0)
    if is_on:
        for line in range(11):
            indent, length = chance.choice([0, 0.06, 0.12]), chance.uniform(0.15, 0.5)
            line_z = height - 0.09 - line * 0.055
            start = half - 0.08 - indent
            box((-0.01, -0.005), (start - length, start), (line_z, line_z + 0.022), glow(chance.choice([MINT, LIME, "ffffff"]), 6), 0)
    badge = glow("9dffd8", 1.5) if is_on else paint("5f7a74", 0.2, 0.6)
    _face_badge(thick, height * 0.52, badge, aluminum)
    lean = math.radians(17)
    for thing in set(bpy.data.objects) - before:
        thing.matrix_world = Matrix.Translation(spot(x + deep - thick, y, z + thick * 0.6)) @ Matrix.Rotation(-lean, 4, spot(0, 1)) @ thing.matrix_basis


def _face_badge(x, z, light, shell):
    """The Blobhaus logo: a circle with two eyes."""
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=0.16, depth=0.008, location=spot(x + 0.004, 0, z), rotation=(math.pi / 2, 0, 0))
    bpy.context.object.data.materials.append(light)
    for side in (-0.04, 0.04):
        box((x + 0.006, x + 0.012), (side - 0.014, side + 0.014), (z - 0.025, z + 0.045), shell, 0.005)


def _mug(x, y, z, chance, style):
    color = chance.choice([style.cushion, "d5e8e0", "7fae5a"])
    cylinder(x, y, (z, z + 0.15), 0.06, paint(color, 0.3, coat=0.6), 0.012)
    cylinder(x, y, (z + 0.12, z + 0.152), 0.048, paint("1a0f08", 0.2), 0.002)


def _partition(x, y, chance, style):
    box(x, y, (0, 0.62), paint(style.shell, 0.6), 0.02)
    box(x, y, (0.62, 0.66), paint(style.trim, 0.3), 0.01)
    if x[1] - x[0] > y[1] - y[0]:
        box(x, (y[1] - 0.01, y[1] + 0.02), (0.5, 0.54), glow(style.strip, 1.6), 0)
    else:
        box((x[0] - 0.02, x[1] + 0.02), y, (0.5, 0.54), glow(style.strip, 1.6), 0)


def _servers(x, y, chance, style):
    racks = 3
    for rack in range(racks):
        y0 = y[0] + (y[1] - y[0]) * rack / racks
        y1 = y0 + (y[1] - y[0]) / racks - 0.05
        box((x[0], x[1]), (y0, y1), (0, 2.25), paint(DARK_METAL, 0.35, 0.6), 0.04)
        for unit in range(10):
            z = 0.15 + unit * 0.2
            box((x[1] - 0.02, x[1] + 0.02), (y0 + 0.07, y1 - 0.07), (z, z + 0.16), paint("1c302d", 0.4, 0.5), 0.012)
            for light in range(chance.randint(3, 7)):
                light_y = y1 - 0.14 - light * 0.07
                color = chance.choice([MINT, MINT, LIME, TEAL])
                box((x[1] + 0.015, x[1] + 0.03), (light_y - 0.02, light_y + 0.02), (z + 0.06, z + 0.1), glow(color, 5), 0)


def _bookshelf(x, y, chance, style):
    height, bays, shelves = 2.1, 4, 4
    wood = paint(style.wood, 0.55)
    box(x, (y[0], 0.05), (0, height), paint(style.trim, 0.8), 0.01)
    for i in range(bays + 1):
        side = x[0] + (x[1] - x[0]) * i / bays
        box((side - 0.04, side + 0.04), y, (0, height), wood, 0.02)
    for shelf in range(shelves + 1):
        z = shelf * (height - 0.08) / shelves
        box(x, y, (z, z + 0.07), wood, 0.02)
    covers = ["3f8f78", "2c6a72", "8fb08a", "cfe3d2", "1f5148", "6f9a4e", "4c7f94", "17635a"]
    for bay in range(bays):
        for shelf in range(shelves):
            left = x[0] + (x[1] - x[0]) * bay / bays + 0.08
            end = x[0] + (x[1] - x[0]) * (bay + 1) / bays - 0.08
            floor = shelf * (height - 0.08) / shelves + 0.07
            while left < end - 0.1:
                thick = chance.uniform(0.06, 0.13)
                if chance.random() < 0.12:
                    left += thick * 1.5
                    continue
                tall = chance.uniform(0.27, 0.4)
                box((left, left + thick), (0.12, y[1] - chance.uniform(0.06, 0.14)), (floor, floor + tall), paint(chance.choice(covers), 0.6), 0.012)
                left += thick + 0.008


def _vending(x, y, chance, style):
    box(x, y, (0, 2.2), paint(style.shell, 0.35, coat=0.6), 0.06)
    box((x[0] + 0.1, x[1] - 0.3), (y[1] - 0.02, y[1] + 0.015), (0.65, 2.0), glow("8fffd6", 1.3), 0.02)
    for row in range(4):
        for can in range(3):
            can_x = x[0] + 0.21 + can * 0.18
            color = chance.choice(["1c6b58", "2c6a72", "5f8f3e", "e4fff4"])
            cylinder(can_x, y[1] + 0.03, (0.72 + row * 0.32, 0.92 + row * 0.32), 0.055, paint(color, 0.3), 0.01)
    box((x[1] - 0.24, x[1] - 0.08), (y[1] - 0.02, y[1] + 0.02), (1.2, 1.6), paint(DARK_METAL, 0.3, 0.5), 0.01)
    box((x[1] - 0.21, x[1] - 0.11), (y[1], y[1] + 0.03), (1.45, 1.55), glow(LIME, 4), 0)
    box((x[0] + 0.12, x[1] - 0.3), (y[1] - 0.02, y[1] + 0.02), (0.22, 0.46), paint(DARK_METAL, 0.4), 0.02)


def _meeting_table(x, y, chance, style):
    cx, cy, radius = sum(x) / 2, sum(y) / 2, (x[1] - x[0]) / 2
    cylinder(cx, cy, (0, 0.08), 0.5, paint(DARK_METAL, 0.4, 0.6))
    cylinder(cx, cy, (0.05, 0.5), 0.16, paint(DARK_METAL, 0.4, 0.6))
    cylinder(cx, cy, (0.48, 0.58), radius, paint(style.table, 0.35, coat=0.5), 0.04)
    cylinder(cx, cy, (0.57, 0.588), radius * 0.45, paint(style.trim, 0.2, coat=0.8), 0.005)
    bpy.ops.mesh.primitive_torus_add(major_radius=radius * 0.45, minor_radius=0.014, major_segments=96, location=spot(cx, cy, 0.59))
    bpy.context.object.data.materials.append(glow(MINT, 5))


def _couch_half(end):
    def build(x, y, chance, style):
        cloth, seat = paint(style.cloth, 0.9), paint(style.cushion, 0.9)
        back, front = y[0], y[0] + 1.1
        box(x, (back, front), (0.06, 0.28), cloth, 0.06)
        box((x[0] + 0.01, x[1] - 0.01), (back + 0.28, front + 0.03), (0.26, 0.44), seat, 0.08)
        box((x[0] + 0.01, x[1] - 0.01), (back, back + 0.32), (0.2, 0.92), cloth, 0.12)
        arm = (x[0] - 0.12, x[0] + 0.14) if end == "left" else (x[1] - 0.14, x[1] + 0.12)
        box(arm, (back, front), (0.04, 0.62), cloth, 0.1)
    return build


def _coffee_table(x, y, chance, style):
    cx, cy = sum(x) / 2, sum(y) / 2
    cylinder(cx, cy, (0, 0.24), 0.18, paint(DARK_METAL, 0.4, 0.5))
    cylinder(cx, cy, (0.24, 0.3), 0.44, paint(style.table, 0.35, coat=0.5), 0.02)
    _mug(cx - 0.15, cy + 0.1, 0.3, chance, style)
    box((cx, cx + 0.24), (cy - 0.2, cy + 0.02), (0.3, 0.34), paint("cfe3d2", 0.6), 0.01)


def _plant(x, y, chance, style):
    cx, cy = sum(x) / 2, sum(y) / 2
    cylinder(cx, cy, (0, 0.38), 0.24, paint("d5e8e0", 0.5), 0.05)
    cylinder(cx, cy, (0.33, 0.385), 0.2, paint("120d08", 0.95), 0.01)
    for i in range(16):
        turn, reach, rise = i * 2.4, chance.uniform(0.2, 0.42), chance.uniform(0.45, 1.05)
        leaf = ball(cx + math.cos(turn) * reach, cy + math.sin(turn) * reach, 0.35 + rise * 0.6, 0.2,
                    paint(chance.choice(["2f8a5c", "3fa06a", "226b4c"]), 0.45, coat=0.3), (0.45, 0.45, 1.3))
        lean = spot(math.cos(turn) * reach, math.sin(turn) * reach, 0.45)
        leaf.rotation_euler = lean.to_track_quat("Z", "Y").to_euler()


_builders = {
    "desk": _desk,
    "partition": _partition,
    "servers": _servers,
    "bookshelf": _bookshelf,
    "vending": _vending,
    "meeting-table": _meeting_table,
    "couch-left": _couch_half("left"),
    "couch-right": _couch_half("right"),
    "coffee-table": _coffee_table,
    "plant": _plant,
}
