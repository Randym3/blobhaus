"""The camera, lights, and materials every picture shares."""
import math

import bpy
from mathutils import Matrix, Vector

# These match Sources/BlobhausCore/Stage/Projection.swift.
STAGE_WIDTH, STAGE_HEIGHT = 1200, 840
POINTS_PER_METER = 60
ORIGIN = (540, 176)
TILT = math.radians(34)
PIXELS_PER_POINT = 2


def spot(x, y, z=0.0):
    """Floor plan to Blender. Blender's axes are the plan's, mirrored."""
    return Vector((y, x, z))


def on_stage(x, y, z=0.0):
    """Where a point in the room lands on the stage, in points."""
    across = (x - y) * math.sqrt(0.5)
    down = (x + y) * math.sqrt(0.5) * math.sin(TILT) - z * math.cos(TILT)
    return ORIGIN[0] + across * POINTS_PER_METER, ORIGIN[1] + down * POINTS_PER_METER


def srgb(hex_color):
    channels = [int(hex_color[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels]


# MARK: Rendering

def empty_studio(samples, transparent=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _materials.clear()
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    scene.cycles.sample_clamp_indirect = 4
    scene.render.film_transparent = transparent
    scene.render.use_persistent_data = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA" if transparent else "RGB"
    scene.view_settings.view_transform = "Khronos PBR Neutral"
    world = bpy.data.worlds.new("World")
    world.use_nodes = True
    scene.world = world
    set_ambient("8fc0d0", 0.22)
    return scene


def set_ambient(hex_color, strength):
    background = bpy.context.scene.world.node_tree.nodes["Background"]
    background.inputs["Color"].default_value = (*srgb(hex_color), 1)
    background.inputs["Strength"].default_value = strength


def aim_camera(center, width, height):
    """Looks at a stage point. `width` and `height` are the picture's size in points."""
    scene = bpy.context.scene
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(width, height) / POINTS_PER_METER
    camera.data.clip_end = 200
    backward = Vector((math.cos(TILT) * math.sqrt(0.5), math.cos(TILT) * math.sqrt(0.5), math.sin(TILT)))
    right = Vector((-math.sqrt(0.5), math.sqrt(0.5), 0))
    up = backward.cross(right)
    across = (center[0] - ORIGIN[0]) / POINTS_PER_METER
    down = (center[1] - ORIGIN[1]) / POINTS_PER_METER
    place = right * across - up * down + backward * 60
    camera.matrix_world = Matrix.Translation(place) @ Matrix((right, up, backward)).transposed().to_4x4()
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.resolution_x = round(width * PIXELS_PER_POINT)
    scene.render.resolution_y = round(height * PIXELS_PER_POINT)


def render(path):
    bpy.context.scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def sun(hex_color, strength, x, y, z, softness=8):
    """Light from a direction given in floor plan axes."""
    light = bpy.data.lights.new("Sun", "SUN")
    light.color, light.energy, light.angle = srgb(hex_color), strength, math.radians(softness)
    lamp = bpy.data.objects.new("Sun", light)
    lamp.rotation_euler = spot(x, y, z).to_track_quat("Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(lamp)


def lamp(hex_color, watts, x, y, z, size=0.5):
    light = bpy.data.lights.new("Lamp", "AREA")
    light.color, light.energy, light.size = srgb(hex_color), watts, size
    thing = bpy.data.objects.new("Lamp", light)
    thing.location = spot(x, y, z)
    bpy.context.scene.collection.objects.link(thing)
    return thing


# MARK: Materials

_materials = {}


def paint(hex_color, roughness=0.5, metal=0.0, coat=0.0):
    key = (hex_color, roughness, metal, coat)
    if key not in _materials:
        material = bpy.data.materials.new("Paint")
        material.use_nodes = True
        surface = material.node_tree.nodes["Principled BSDF"].inputs
        surface["Base Color"].default_value = (*srgb(hex_color), 1)
        surface["Roughness"].default_value = roughness
        surface["Metallic"].default_value = metal
        surface["Coat Weight"].default_value = coat
        _materials[key] = material
    return _materials[key]


def glow(hex_color, strength=4.0):
    key = (hex_color, strength)
    if key not in _materials:
        material = bpy.data.materials.new("Glow")
        material.use_nodes = True
        surface = material.node_tree.nodes["Principled BSDF"].inputs
        surface["Base Color"].default_value = (0, 0, 0, 1)
        surface["Emission Color"].default_value = (*srgb(hex_color), 1)
        surface["Emission Strength"].default_value = strength
        _materials[key] = material
    return _materials[key]


# MARK: Shapes

def _finish(thing, material, bevel=0.0, smooth=True):
    thing.data.materials.append(material)
    if bevel:
        rounding = thing.modifiers.new("Bevel", "BEVEL")
        rounding.width, rounding.segments = bevel, 4
    if smooth:
        thing.data.shade_smooth()
        if bevel:
            thing.modifiers.new("Normals", "WEIGHTED_NORMAL")
    return thing


def box(x, y, z, material, bevel=0.03):
    """A box from three (from, to) pairs in floor plan axes."""
    half = spot(x[1] - x[0], y[1] - y[0], z[1] - z[0]) / 2
    corners = [(a * half.x, b * half.y, c * half.z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    mesh = bpy.data.meshes.new("Box")
    mesh.from_pydata(corners, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    thing = bpy.data.objects.new("Box", mesh)
    thing.location = spot(sum(x) / 2, sum(y) / 2, sum(z) / 2)
    bpy.context.scene.collection.objects.link(thing)
    return _finish(thing, material, min(bevel, 0.9 * min(half)))


def ball(x, y, z, radius, material, stretch=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, radius=radius, location=spot(x, y, z))
    thing = bpy.context.object
    thing.scale = spot(*stretch)
    return _finish(thing, material)


def cylinder(x, y, z, radius, material, bevel=0.03):
    """An upright cylinder. `z` is a (from, to) pair."""
    bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=radius, depth=z[1] - z[0], location=spot(x, y, sum(z) / 2))
    return _finish(bpy.context.object, material, min(bevel, 0.45 * (z[1] - z[0])))


def rod(start, end, radius, material):
    """A round bar between two (x, y, z) points."""
    a, b = spot(*start), spot(*end)
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=radius, depth=(b - a).length, location=(a + b) / 2)
    thing = bpy.context.object
    thing.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    return _finish(thing, material)


def writing(text, x, y, z, size, material, wall, depth=0.02, font=None):
    """Raised letters on a wall. `wall` is "left" (faces +x) or "right" (faces +y)."""
    curve = bpy.data.curves.new("Writing", "FONT")
    curve.body, curve.size, curve.extrude = text, size, depth
    curve.align_x, curve.align_y = "CENTER", "CENTER"
    if font:
        curve.font = bpy.data.fonts.load(font, check_existing=True)
    thing = bpy.data.objects.new("Writing", curve)
    reading = -spot(0, 1) if wall == "left" else spot(1, 0)
    up = Vector((0, 0, 1))
    thing.matrix_world = Matrix.Translation(spot(x, y, z)) @ Matrix((reading, up, reading.cross(up))).transposed().to_4x4()
    curve.materials.append(material)
    bpy.context.scene.collection.objects.link(thing)
    return thing
