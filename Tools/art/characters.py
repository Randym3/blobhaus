"""Models the blobs, their broom, and the roaches."""
import math

import bpy
from mathutils import Matrix, Vector

from studio import ball, box, glow, lamp, paint, rod, set_ambient, spot, srgb, sun

RADIUS = 0.54
SQUASH = 0.93
MIDDLE = RADIUS * SQUASH

# Angles on the floor plan. South faces the viewer. Side views turn a little toward the viewer, so both eyes show.
TURN = {
    "south": 45, "southEast": 10, "east": -8, "northEast": -90,
    "north": -135, "northWest": 180, "west": 98, "southWest": 80,
}
FACES_AWAY = {"north", "northEast", "northWest"}

EYE = "040b09"


def light_up():
    """A soft key light, a cool rim from behind, and a hint of green bounced off the floor."""
    set_ambient("5fa59a", 0.3)
    sun("fff6e8", 3.4, 0.1, 0.9, 1.5, softness=20)
    sun("7fe8ff", 2.6, -1.0, -0.5, 0.7, softness=25)
    lamp("5dffc0", 12, 1.6, 0.2, 0.2, 1.5)


def blob(top, bottom):
    """A round ball. The color runs from `bottom` at the floor to `top`."""
    skin = bpy.data.materials.new("Skin")
    skin.use_nodes = True
    nodes, links = skin.node_tree.nodes, skin.node_tree.links
    surface = nodes["Principled BSDF"]
    place, split = nodes.new("ShaderNodeNewGeometry"), nodes.new("ShaderNodeSeparateXYZ")
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = 0.1, (*srgb(bottom), 1)
    ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = 0.75, (*srgb(top), 1)
    links.new(place.outputs["Position"], split.inputs[0])
    links.new(split.outputs["Z"], ramp.inputs[0])
    links.new(ramp.outputs[0], surface.inputs["Base Color"])
    links.new(ramp.outputs[0], surface.inputs["Emission Color"])
    surface.inputs["Emission Strength"].default_value = 0.06
    surface.inputs["Roughness"].default_value = 0.42
    surface.inputs["Coat Weight"].default_value = 0.35
    surface.inputs["Coat Roughness"].default_value = 0.2
    return ball(0, 0, MIDDLE, RADIUS, skin, (1, 1, SQUASH))


def _on_face(turn, sideways, up, lift=0.0):
    """A point on the skin, in degrees from the middle of the face."""
    yaw, pitch = math.radians(turn + sideways), math.radians(up)
    reach = RADIUS + lift
    return (
        math.cos(yaw) * math.cos(pitch) * reach,
        math.sin(yaw) * math.cos(pitch) * reach,
        MIDDLE + math.sin(pitch) * reach * SQUASH,
    )


def open_eyes(turn, up=27, size=1.0):
    for side in (-20, 20):
        x, y, z = _on_face(turn, side, up, -0.012)
        eye = ball(x, y, z, 0.12 * size, paint(EYE, 0.08, coat=1), (1, 1, 1))
        _press_flat(eye, turn + side, up, (0.62, 1.15, 0.3))
        x, y, z = _on_face(turn, side + 3, up + 7 * size, 0.03)
        ball(x, y, z, 0.026 * size, glow("ffffff", 3))


def closed_eyes(turn, up=22):
    for side in (-19, 19):
        points = [_on_face(turn, side + 8 * (i / 4 - 1), up + 5 * (i / 4 - 1) ** 2, 0.002) for i in range(9)]
        for start, end in zip(points, points[1:]):
            rod(start, end, 0.017, paint(EYE, 0.2))
        for point in points:
            ball(*point, 0.017, paint(EYE, 0.2))


def _press_flat(eye, turn, up, scale):
    """Turns a ball into an oval that lies on the skin."""
    outward = spot(*(a - b for a, b in zip(_on_face(turn, 0, up), (0, 0, MIDDLE))))
    eye.scale = Vector(scale)
    eye.rotation_euler = outward.to_track_quat("Z", "Y").to_euler()


def book():
    """Held open in front of a blob that looks at the viewer."""
    for side in (-1, 1):
        cover = box((-0.012, 0.012), (0, 0.34 * side) if side > 0 else (0.34 * side, 0), (0, 0.4), paint("cfe3d2", 0.6), 0.008)
        _hold(cover, 45 + 14 * side)
        page = box((-0.03, -0.012), (0.01, 0.32) if side > 0 else (-0.32, -0.01), (0.015, 0.385), paint("ffffff", 0.7), 0.006)
        _hold(page, 45 + 14 * side)


def _hold(thing, turn):
    reach = RADIUS + 0.13
    middle = math.radians(45)
    place = spot(math.cos(middle) * reach, math.sin(middle) * reach, 0.12)
    # Floor plan angles run the other way around in Blender.
    thing.matrix_world = Matrix.Translation(place) @ Matrix.Rotation(-math.radians(turn), 4, "Z") @ Matrix.Rotation(0.35, 4, "X") @ thing.matrix_basis


def broom(side, lean):
    """`side` is -1 for the viewer's left and 1 for the right. `lean` swings the handle, in meters."""
    def place(right, toward_viewer, z):
        return ((right + toward_viewer) * math.sqrt(0.5), (toward_viewer - right) * math.sqrt(0.5), z)

    foot = side * (0.72 + lean)
    rod(place(side * 0.5, 0.3, 1.15), place(foot, 0.3, 0.26), 0.028, paint("cfe3d2", 0.5))
    rod(place(foot - 0.02 * side, 0.3, 0.32), place(foot, 0.3, 0.22), 0.065, paint("3fa06a", 0.5))
    for i in range(9):
        spread = (i - 4) * 0.045
        rod(place(foot + spread * 0.5, 0.3, 0.25), place(foot + spread + lean * 0.5, 0.3, 0.01), 0.026, paint("b4ff6a", 0.8))


# MARK: Roaches

SHELL, SHELL_DARK, LEG = "b4501e", "6e2a10", "4a1c0c"


def roach(turn, step, on_its_back=False):
    """`step` is 0 or 1 and swaps which legs reach forward."""
    direction = math.radians(turn)

    def place(ahead, left, z):
        if on_its_back:
            z = 0.3 - z
        return (
            math.cos(direction) * ahead - math.sin(direction) * left,
            math.sin(direction) * ahead + math.cos(direction) * left,
            z,
        )

    def lump(ahead, left, z, radius, material, stretch):
        thing = ball(*place(ahead, left, z), radius, material, (1, 1, 1))
        thing.scale = Vector((stretch[1], stretch[0], stretch[2]))
        thing.rotation_euler = (0, 0, -direction)

    shine = paint(SHELL, 0.2, coat=1)
    lump(-0.06, 0, 0.15, 0.2, shine, (1.35, 0.85, 0.55))
    lump(-0.12, 0, 0.16, 0.19, paint(SHELL_DARK, 0.2, coat=1), (1.3, 0.12, 0.6))
    lump(0.2, 0, 0.15, 0.13, paint(SHELL_DARK, 0.2, coat=1), (0.8, 1.05, 0.65))
    lump(0.31, 0, 0.13, 0.075, shine, (1, 1, 0.9))
    for side in (-1, 1):
        ball(*place(0.355, side * 0.05, 0.15), 0.026, glow("ffd05c", 5))
        rod(place(0.34, side * 0.03, 0.17), place(0.5, side * 0.13, 0.33), 0.011, paint(LEG, 0.4))
        rod(place(0.5, side * 0.13, 0.33), place(0.64, side * 0.2, 0.3), 0.009, paint(LEG, 0.4))
        for index, ahead in enumerate((0.17, 0.0, -0.17)):
            swing = 0.07 if (index + step + (side > 0)) % 2 else -0.07
            knee = place(ahead + swing * 0.5, side * 0.24, 0.2)
            rod(place(ahead, side * 0.1, 0.12), knee, 0.018, paint(LEG, 0.4))
            rod(knee, place(ahead + swing - 0.03, side * 0.36, 0.0), 0.013, paint(LEG, 0.4))


def splat():
    goo = paint("b4ff6a", 0.12, coat=1)
    ball(0, 0, 0, 0.24, goo, (1.1, 0.95, 0.16))
    for i in range(9):
        turn, reach = i * 2.4, 0.24 + 0.13 * (i * 7 % 5) / 5
        ball(math.cos(turn) * reach, math.sin(turn) * reach, 0, 0.05 + 0.05 * (i * 3 % 4) / 4, goo, (1, 1, 0.3))
    for side in (-1, 1):
        rod((0.05, 0.08 * side, 0.04), (0.2, 0.2 * side, 0.05), 0.016, paint(LEG, 0.4))
        rod((-0.05, 0.06 * side, 0.04), (-0.22, 0.17 * side, 0.03), 0.016, paint(LEG, 0.4))
