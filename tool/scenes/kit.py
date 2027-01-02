"""What the scenes of tool/scenes share.

Each scene is a small place built here in Blender out of plain geometry, with
the camera where the ball is. A cylindrical camera takes it all the way round
in 1080 columns, a layer at a time, and `Scene.render` brings every layer onto
the pixel grid of the game with tool/panorama.py.

    uv venv -p 3.13 bl && uv pip install -p bl/bin/python bpy opencv-python-headless pillow OpenEXR
    bl/bin/python tool/scenes/<scene>.py [--draft] [--only layer,...]

A length of 1 is a metre or so. Places are given by the column of the panorama
they are seen in and their distance; at distance d something h tall takes
h / d * 171.9 rows.
"""

import math
import os
import sys
import time

import bpy
import cv2
import mathutils
import numpy as np
import OpenEXR

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import panorama  # noqa: E402

ROUND, TALL, OVER = 1080, 480, 160  # columns, rows, rows of sky above them
FOCUS = ROUND / math.tau
DRAFT = "--draft" in sys.argv
ONLY = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None
# Paint anew from the last renders in SCENES_TMP, where there are any.
AGAIN = "--again" in sys.argv
OUT = os.environ.get("SCENES_OUT")
if OUT:
    panorama.OUT = OUT + "/"


def rgb(code):
    """A colour as light, from its hexadecimal name."""
    part = np.array([int(code[i : i + 2], 16) for i in (0, 2, 4)]) / 255
    return np.where(part <= 0.04045, part / 12.92, ((part + 0.055) / 1.055) ** 2.4)


def at(column, far, up=0.0):
    turn = column / ROUND * math.tau
    return np.array((math.sin(turn) * far, math.cos(turn) * far, up))


def pool(column, far, middle, wide, near, beyond, seed=0):
    """How much of a place is under water: a round pool between two
    distances, seen as an oval with an uneven shore."""
    low, high = 1 / beyond, 1 / near
    across = (column - middle + ROUND / 2) % ROUND - ROUND / 2
    along = (1 / far.clip(1) - (low + high) / 2) / ((high - low) / 2)
    way = np.arctan2(along, across / wide)
    shore = 0.05 * np.sin(way * 3 + seed) + 0.035 * np.sin(way * 7 + seed * 2)
    return smooth(np.hypot(across / wide, along) + shore, 1.03, 0.93)


def beside(column, far, x, y, z=0.0):
    """A place x to the right and y nearer, seen from a thing in a column."""
    turn = column / ROUND * math.tau
    right, ahead = np.array((math.cos(turn), -math.sin(turn), 0)), at(column, 1)
    return at(column, far, z) + right * x - ahead * y


def facing(column, turn=0.0):
    """The turn about the upright that shows a thing's front (-Y) to the camera."""
    return -column / ROUND * math.tau + turn


# --- Noise.
def noise(x, y, seed=0):
    """Gradient noise, about -1 to 1."""
    x, y = np.broadcast_arrays(np.asarray(x, np.float64), np.asarray(y, np.float64))
    table = np.random.RandomState(seed).permutation(1024)
    turns = np.random.RandomState(seed + 1).rand(1024) * math.tau
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    u, v = x - i, y - j

    def corner(a, b):
        way = turns[table[(table[(i + a) & 1023] + j + b) & 1023]]
        return np.cos(way) * (u - a) + np.sin(way) * (v - b)

    s, t = (w * w * w * (w * (w * 6 - 15) + 10) for w in (u, v))
    low = corner(0, 0) * (1 - s) + corner(1, 0) * s
    high = corner(0, 1) * (1 - s) + corner(1, 1) * s
    return (low * (1 - t) + high * t) * 1.5


def rough(x, y, seed=0, octaves=5, gain=0.5):
    return sum(noise(x * 2**k, y * 2**k, seed + 7 * k) * gain**k for k in range(octaves))


def ridged(x, y, seed=0, octaves=6, gain=0.52):
    """Noise with sharp crests, 0 to about 1: mountains."""
    total, weight, size, norm = 0, 1, 1, 0
    for k in range(octaves):
        crest = (1 - np.abs(noise(x * 2**k, y * 2**k, seed + 7 * k))) ** 2
        total = total + crest * weight * size
        norm += size
        weight = np.clip(crest * 1.6, 0, 1)
        size *= gain
    return total / norm


def smooth(value, low, high):
    share = np.clip((value - low) / (high - low), 0, 1)
    return share * share * (3 - 2 * share)


# --- Mountains: one rock for all the worlds, in the light of each.
STONE = ("434A62", "70728A", "A29A9C", "CDBFAE")


def massif(x, y, wide, seed, detail=7):
    """Broad mountains with buttresses and gullies, 0 to about 1."""
    a = x / wide + noise(x / wide * 0.9, y / wide * 0.9, seed + 50) * 0.35
    b = y / wide + noise(x / wide * 0.9, y / wide * 0.9, seed + 51) * 0.35
    body = smooth(rough(a * 0.9, b * 0.9, seed + 52, 3), -0.75, 0.85)
    return (body * 0.62 + ridged(a * 1.5, b * 1.5, seed, detail, 0.44) * 0.62 - 0.3).clip(0)


def mountain(x, y, z, slope, tall, snow=None, turf=None, stone=STONE, seed=1, white="F7FAFF"):
    """What a mountain this tall is coloured: layers of warm and cool rock,
    snow that lies above a height where it is not too steep, green at the
    foot."""
    grain = rough(x / tall * 7, y / tall * 7, seed + 9, 5)
    bed = z / tall * 13 + rough(x / tall * 2, y / tall * 2, seed + 10, 4) * 2.2
    tone = 0.45 + 0.3 * np.sin(bed * 2.1) * (0.5 + 0.5 * np.sin(bed * 0.7 + 1)) + grain * 0.42
    tone = np.clip(tone - (slope - 0.4) * 0.35, 0, 1) * (len(stone) - 1)
    steps = np.array([rgb(c) for c in stone])
    color = np.stack([np.interp(tone, range(len(stone)), steps[:, k]) for k in range(3)], -1)
    if turf:
        low = smooth(z / tall + grain * 0.10 + slope * 0.16, 0.34, 0.16)[..., None]
        green = np.stack([rgb(turf[0])[k] + (rgb(turf[1]) - rgb(turf[0]))[k] * smooth(grain, -0.5, 0.5) for k in range(3)], -1)
        color = color * (1 - low) + green * low
    if snow is not None:
        high = smooth(z / tall - snow + grain * 0.2 - (slope - 0.45) * 0.75, -0.05, 0.07)[..., None]
        color = color * (1 - high) + rgb(white) * high
    return color


def haze(image, mask, color, top, foot, strength=0.7, thin=0.12):
    """Air before what is far away: thick at its foot, thin at its head, rows
    of the picture."""
    rows = np.arange(len(image))[:, None, None] - OVER
    share = (thin + (strength - thin) * smooth(rows, top, foot)) * mask[..., None]
    light = np.array([int(color[i : i + 2], 16) for i in (4, 2, 0)], np.float32)
    return np.float32(image * (1 - share) + light * share), mask


def lift(image, gamma=0.75, gain=1.0):
    """Brings out what lies in the dark, and leaves the lights as they are."""
    return np.float32(255 * np.clip(image / 255 * gain, 0, 1) ** gamma)


# --- Geometry.
class Shape:
    """Points and faces with a material each."""

    def __init__(self):
        self.points, self.faces, self.looks, self.flat, self.count = [], [], [], [], 0

    def add(self, points, faces, look=0, smooth=False):
        self.points.append(np.asarray(points, np.float64).reshape(-1, 3))
        for face in faces:
            self.faces.append(tuple(int(i) + self.count for i in face))
        self.looks += [look] * len(faces)
        self.flat += [smooth] * len(faces)
        self.count += len(self.points[-1])
        return self

    def join(self, other, place=(0, 0, 0), turn=0.0, size=1.0, tilt=0.0, look=None):
        points = np.concatenate(other.points) * size
        points = points @ rotation(turn, tilt).T + np.asarray(place)
        base = self.count
        self.points.append(points)
        self.faces += [tuple(i + base for i in face) for face in other.faces]
        self.looks += other.looks if look is None else [look] * len(other.faces)
        self.flat += other.flat
        self.count += len(points)
        return self

    def box(self, size, place=(0, 0, 0), look=0, turn=0.0, tilt=0.0, top=1.0):
        """Stands on its place; top tapers it."""
        x, y, z = size[0] / 2, size[1] / 2, size[2]
        points = [(-x, -y, 0), (x, -y, 0), (x, y, 0), (-x, y, 0)]
        points += [(a * top, b * top, z) for a, b, _ in points]
        points = np.array(points) @ rotation(turn, tilt).T + np.asarray(place)
        faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        return self.add(points, faces, look)

    def lathe(
        self,
        profile,
        sides=16,
        place=(0, 0, 0),
        look=0,
        smooth=True,
        turn=0.0,
        tilt=0.0,
        flutes=0,
        squash=1.0,
    ):
        """A profile of (radius, height) turned round the upright."""
        way = np.arange(sides) / sides * math.tau
        wave = 1 - 0.07 * (np.cos(way * flutes) < 0) if flutes else np.ones(sides)
        rings = [
            np.stack(
                [np.cos(way) * r * wave, np.sin(way) * r * wave * squash, np.full(sides, z)], 1
            )
            for r, z in profile
        ]
        points = np.concatenate(rings) @ rotation(turn, tilt).T + np.asarray(place)
        faces = []
        for k in range(len(profile) - 1):
            for i in range(sides):
                j = (i + 1) % sides
                faces.append(
                    (k * sides + i, k * sides + j, (k + 1) * sides + j, (k + 1) * sides + i)
                )
        faces.append(tuple(range(sides))[::-1])
        faces.append(tuple(range((len(profile) - 1) * sides, len(profile) * sides)))
        return self.add(points, faces, look, smooth)

    def ball(self, size, place=(0, 0, 0), look=0, sides=12, turn=0.0, tilt=0.0):
        """An ellipsoid with these half axes about its place."""
        size = np.broadcast_to(np.asarray(size, float), 3)
        rows = max(4, sides // 2)
        points = [
            (
                math.cos(a) * math.sin(b) * size[0],
                math.sin(a) * math.sin(b) * size[1],
                -math.cos(b) * size[2],
            )
            for b in np.linspace(0.02, math.pi - 0.02, rows)
            for a in np.arange(sides) / sides * math.tau
        ]
        points = np.array(points) @ rotation(turn, tilt).T + np.asarray(place)
        faces = [
            (
                k * sides + i,
                k * sides + (i + 1) % sides,
                (k + 1) * sides + (i + 1) % sides,
                (k + 1) * sides + i,
            )
            for k in range(rows - 1)
            for i in range(sides)
        ]
        return self.add(points, faces, look, True)

    def tube(self, path, thick, look=0, sides=8, smooth=True):
        """A tube along the points of a path, as thick as given at each."""
        path = np.asarray(path, float)
        thick = np.broadcast_to(np.asarray(thick, float), len(path))
        ways = np.gradient(path, axis=0)
        ways /= np.maximum(np.linalg.norm(ways, axis=1, keepdims=True), 1e-9)
        side = np.cross(ways[0], (0.3, 0.2, 1) if abs(ways[0][2]) < 0.9 else (1, 0.1, 0))
        points = []
        for spot, way, r in zip(path, ways, thick):
            side = side - way * (side @ way)
            side /= np.linalg.norm(side)
            other = np.cross(way, side)
            turn = np.arange(sides) / sides * math.tau
            points.append(spot + (np.outer(np.cos(turn), side) + np.outer(np.sin(turn), other)) * r)
        n = len(path)
        faces = [
            (
                k * sides + i,
                k * sides + (i + 1) % sides,
                (k + 1) * sides + (i + 1) % sides,
                (k + 1) * sides + i,
            )
            for k in range(n - 1)
            for i in range(sides)
        ]
        faces += [tuple(range(sides))[::-1], tuple(range((n - 1) * sides, n * sides))]
        return self.add(np.concatenate(points), faces, look, smooth)

    def slab(self, outline, thick, place=(0, 0, 0), look=0, turn=0.0):
        """An upright outline of (x, z), thick along y."""
        n = len(outline)
        points = [(x, -thick / 2, z) for x, z in outline] + [(x, thick / 2, z) for x, z in outline]
        points = np.array(points) @ rotation(turn).T + np.asarray(place)
        faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
        faces += [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
        return self.add(points, faces, look)

    def sheet(self, grid, look=0, smooth=True):
        """Points of rows and columns joined into a surface."""
        rows, columns = grid.shape[:2]
        i, j = np.mgrid[0 : rows - 1, 0 : columns - 1]
        a = (i * columns + j).ravel()
        faces = np.stack([a, a + 1, a + columns + 1, a + columns], 1)
        return self.add(grid.reshape(-1, 3), faces.tolist(), look, smooth)


def rotation(turn=0.0, tilt=0.0):
    """Tilted sideways about Y, then turned about the upright."""
    c, s = math.cos(tilt), math.sin(tilt)
    lean = np.array(((c, 0, s), (0, 1, 0), (-s, 0, c)))
    c, s = math.cos(turn), math.sin(turn)
    return np.array(((c, -s, 0), (s, c, 0), (0, 0, 1))) @ lean


# --- The scene.
class Scene:
    """fog: how far one sees and the colours of the air low down and high up."""

    def __init__(self, name, sun, fog, horizon=300, sky_light=(0.5, 0.6, 0.8), sky_power=0.6):
        self.name, self.started, self.horizon = name, time.time(), horizon
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.scene = scene = bpy.context.scene
        self.looks, self.layers, self.meshes = {}, {}, 0
        self.sparse = True
        self.fog = fog
        lens = bpy.data.cameras.new("eye")
        lens.type, lens.clip_end, lens.clip_start = "PANO", 100000, 0.05
        lens.panorama_type = "CENTRAL_CYLINDRICAL"
        lens.central_cylindrical_range_u_min = -math.pi
        lens.central_cylindrical_range_u_max = math.pi
        lens.central_cylindrical_range_v_min = -(TALL - horizon) / FOCUS
        lens.central_cylindrical_range_v_max = (OVER + horizon) / FOCUS
        lens.central_cylindrical_radius = 1
        eye = bpy.data.objects.new("eye", lens)
        eye.rotation_euler = (math.pi / 2, 0, math.pi)  # the middle column looks along -Y
        scene.collection.objects.link(eye)
        scene.camera = eye
        world = bpy.data.worlds.new("sky")
        scene.world = world
        world.use_nodes = True
        paint = world.node_tree.nodes["Background"]
        paint.inputs[0].default_value, paint.inputs[1].default_value = (*sky_light, 1), sky_power
        if sun:
            column, high, power, color = sun[:4]
            light = bpy.data.lights.new("sun", "SUN")
            light.energy, light.color, light.angle = power, color, sun[4] if len(sun) > 4 else 0.02
            lamp = bpy.data.objects.new("sun", light)
            turn = column / ROUND * math.tau
            # A sun lamp shines along its own -Z.
            lamp.rotation_euler = (math.pi / 2 - high, 0, math.pi - turn)
            scene.collection.objects.link(lamp)
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 12 if DRAFT else 8
        scene.cycles.use_denoising = True
        scene.cycles.max_bounces = 4
        scene.cycles.sample_clamp_indirect = 4
        scene.render.film_transparent = True
        scene.view_settings.view_transform = "Standard"
        scene.render.resolution_x = ROUND * (1 if DRAFT else 2)
        scene.render.resolution_y = (TALL + OVER) * (1 if DRAFT else 2)
        scene.render.image_settings.media_type = "MULTI_LAYER_IMAGE"
        scene.render.image_settings.file_format = "OPEN_EXR_MULTILAYER"
        scene.render.image_settings.color_depth = "16"
        passes = scene.view_layers[0]
        passes.use_pass_z = passes.use_pass_object_index = True
        self.heaps, self.colors, self.puffy = [], {}, False

    def fill(self, column, high, power):
        """A second, weaker sun without shadows, for what the first leaves dark."""
        lamp = self.scene.objects["sun"].copy()
        lamp.data = lamp.data.copy()
        lamp.data.energy, lamp.data.use_shadow = power, False
        lamp.rotation_euler = (math.pi / 2 - high, 0, math.pi - column / ROUND * math.tau)
        self.scene.collection.objects.link(lamp)

    def lamp(self, place, power, color, size=0.5):
        light = bpy.data.lights.new("lamp", "POINT")
        light.energy, light.color, light.shadow_soft_size = power, color, size
        thing = bpy.data.objects.new("lamp", light)
        thing.location = place
        self.scene.collection.objects.link(thing)

    def look(
        self,
        name,
        color="808080",
        other=None,
        grain=1.0,
        rough=0.8,
        metal=0.0,
        bump=0.3,
        glow=0.0,
        bricks=None,
        tinted=False,
        stretch=(1, 1, 1),
        sheer=0.0,
        fog=True,
        contrast=(0.35, 0.65),
    ):
        """A material: two colours mixed by noise with this many grains to a
        metre, or by courses of bricks (width, height), or the colours that
        its geometry carries."""
        if name in self.looks:
            return self.looks[name]
        self.colors[name] = color, other or color
        material = bpy.data.materials.new(name)
        material.use_nodes = True
        nodes, links = material.node_tree.nodes, material.node_tree.links
        skin = nodes["Principled BSDF"]
        skin.inputs["Roughness"].default_value = rough
        skin.inputs["Metallic"].default_value = metal
        spot = nodes.new("ShaderNodeTexCoord")
        scale = nodes.new("ShaderNodeMapping")
        scale.inputs["Scale"].default_value = stretch
        links.new(spot.outputs["Object"], scale.inputs["Vector"])
        speck = nodes.new("ShaderNodeTexNoise")
        speck.inputs["Scale"].default_value = grain
        speck.inputs["Detail"].default_value = 6
        speck.inputs["Roughness"].default_value = 0.62
        links.new(scale.outputs[0], speck.inputs["Vector"])
        ramp = nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = contrast
        ramp.color_ramp.elements[0].color = (*rgb(color), 1)
        ramp.color_ramp.elements[1].color = (*rgb(other or color), 1)
        links.new(speck.outputs[0], ramp.inputs[0])
        paint, height = ramp.outputs[0], speck.outputs[0]
        if tinted:
            carried = nodes.new("ShaderNodeVertexColor")
            carried.layer_name = "tint"
            blend = nodes.new("ShaderNodeMix")
            blend.data_type, blend.blend_type = "RGBA", "MULTIPLY"
            blend.inputs[0].default_value = 1
            links.new(carried.outputs[0], blend.inputs[6])
            links.new(paint, blend.inputs[7])
            paint = blend.outputs[2]
        if bricks:
            wall = nodes.new("ShaderNodeTexBrick")
            around = nodes.new("ShaderNodeCombineXYZ")
            apart = nodes.new("ShaderNodeSeparateXYZ")
            total = nodes.new("ShaderNodeMath")
            links.new(spot.outputs["Object"], apart.inputs[0])
            links.new(apart.outputs[0], total.inputs[0])
            links.new(apart.outputs[1], total.inputs[1])
            links.new(total.outputs[0], around.inputs[0])
            links.new(apart.outputs[2], around.inputs[1])
            links.new(around.outputs[0], wall.inputs["Vector"])
            wall.inputs["Scale"].default_value = 1
            wall.inputs["Brick Width"].default_value = bricks[0]
            wall.inputs["Row Height"].default_value = bricks[1]
            wall.inputs["Mortar Size"].default_value = bricks[1] * 0.07
            wall.inputs["Color1"].default_value = (1, 1, 1, 1)
            wall.inputs["Color2"].default_value = (0.62, 0.62, 0.62, 1)
            wall.inputs["Mortar"].default_value = (0.16, 0.16, 0.16, 1)
            blend = nodes.new("ShaderNodeMix")
            blend.data_type, blend.blend_type = "RGBA", "MULTIPLY"
            blend.inputs[0].default_value = 1
            links.new(paint, blend.inputs[6])
            links.new(wall.outputs[0], blend.inputs[7])
            paint = blend.outputs[2]
        links.new(paint, skin.inputs["Base Color"])
        if bump:
            dent = nodes.new("ShaderNodeBump")
            dent.inputs["Strength"].default_value = bump
            dent.inputs["Distance"].default_value = 0.6 / grain
            links.new(height, dent.inputs["Height"])
            links.new(dent.outputs[0], skin.inputs["Normal"])
        if glow:
            links.new(paint, skin.inputs["Emission Color"])
            skin.inputs["Emission Strength"].default_value = glow
        if sheer:
            skin.inputs["Alpha"].default_value = 1 - sheer
        end = nodes["Material Output"]
        if fog and self.fog:
            links.new(self._mist(nodes, links, skin.outputs[0]), end.inputs[0])
        self.looks[name] = material
        return material

    def _mist(self, nodes, links, surface):
        """The air between here and there."""
        reach, low, high = self.fog[:3]
        lens = nodes.new("ShaderNodeCameraData")
        thin = nodes.new("ShaderNodeMath")
        thin.operation = "DIVIDE"
        thin.inputs[1].default_value = -reach
        links.new(lens.outputs["View Distance"], thin.inputs[0])
        left = nodes.new("ShaderNodeMath")
        left.operation = "EXPONENT"
        links.new(thin.outputs[0], left.inputs[0])
        place = nodes.new("ShaderNodeNewGeometry")
        apart = nodes.new("ShaderNodeSeparateXYZ")
        links.new(place.outputs["Position"], apart.inputs[0])
        level = nodes.new("ShaderNodeMath")
        level.operation = "DIVIDE"
        links.new(apart.outputs[2], level.inputs[0])
        links.new(lens.outputs["View Distance"], level.inputs[1])
        spread = nodes.new("ShaderNodeMapRange")
        spread.inputs[1].default_value, spread.inputs[2].default_value = -0.2, 0.7
        links.new(level.outputs[0], spread.inputs[0])
        air = nodes.new("ShaderNodeMix")
        air.data_type = "RGBA"
        air.inputs[6].default_value, air.inputs[7].default_value = (*rgb(low), 1), (*rgb(high), 1)
        links.new(spread.outputs[0], air.inputs[0])
        shine = nodes.new("ShaderNodeEmission")
        links.new(air.outputs[2], shine.inputs[0])
        # Only for the eye: the mist lights nothing.
        ray = nodes.new("ShaderNodeLightPath")
        clear = nodes.new("ShaderNodeMath")
        clear.operation = "SUBTRACT"
        clear.inputs[0].default_value = 1
        links.new(left.outputs[0], clear.inputs[1])
        seen = nodes.new("ShaderNodeMath")
        seen.operation = "MULTIPLY"
        links.new(clear.outputs[0], seen.inputs[0])
        links.new(ray.outputs["Is Camera Ray"], seen.inputs[1])
        blend = nodes.new("ShaderNodeMixShader")
        links.new(seen.outputs[0], blend.inputs[0])
        links.new(surface, blend.inputs[1])
        links.new(shine.outputs[0], blend.inputs[2])
        return blend.outputs[0]

    def mesh(self, shape, looks, tints=None):
        """A Shape as a mesh that can stand in many places."""
        points = np.concatenate(shape.points)
        mesh = bpy.data.meshes.new(f"mesh{self.meshes}")
        self.meshes += 1
        sizes = np.fromiter(map(len, shape.faces), int, len(shape.faces))
        mesh.vertices.add(len(points))
        mesh.vertices.foreach_set("co", points.ravel().astype(np.float32))
        mesh.loops.add(int(sizes.sum()))
        mesh.loops.foreach_set("vertex_index", np.concatenate([np.array(f) for f in shape.faces]))
        mesh.polygons.add(len(sizes))
        mesh.polygons.foreach_set("loop_start", np.concatenate([[0], np.cumsum(sizes)[:-1]]))
        mesh.polygons.foreach_set("material_index", np.array(shape.looks, int))
        mesh.polygons.foreach_set("use_smooth", np.array(shape.flat, bool))
        for look in looks if isinstance(looks, (list, tuple)) else [looks]:
            mesh.materials.append(look)
        if tints is not None:
            colors = mesh.color_attributes.new("tint", "FLOAT_COLOR", "POINT")
            full = np.ones((len(points), 4), np.float32)
            full[:, :3] = tints
            colors.data.foreach_set("color", full.ravel())
        mesh.update(calc_edges=True)
        mesh.validate()
        return mesh

    def put(self, layer, mesh, place=(0, 0, 0), turn=0.0, size=1.0, tilt=0.0):
        thing = bpy.data.objects.new(mesh.name, mesh)
        thing.location, thing.rotation_euler = place, (0, tilt, turn)
        thing.scale = (size,) * 3 if np.isscalar(size) else size
        thing.pass_index = sum(map(len, self.layers.values())) + 1
        self.scene.collection.objects.link(thing)
        self.layers.setdefault(layer, []).append(thing)
        return thing

    def melt(self, thing, voxel, rounds=4):
        """Parts that overlap flow into one body."""
        fuse = thing.modifiers.new("fuse", "REMESH")
        fuse.mode, fuse.voxel_size, fuse.use_smooth_shade = "VOXEL", voxel, True
        soft = thing.modifiers.new("soft", "SMOOTH")
        soft.factor, soft.iterations = 0.5, rounds
        return thing

    def land(self, layer, height, tint, look, near, far, rows=260, columns=1080, span=(0, ROUND)):
        """Ground all the way round between two distances: height(x, y), and
        tint(x, y, z, slope) with slope 0 for flat ground."""
        away = near * (far / near) ** np.linspace(0, 1, rows)[:, None]
        turn = np.linspace(span[0], span[1], columns + 1)[None] / ROUND * math.tau
        x, y = np.sin(turn) * away, np.cos(turn) * away
        z = height(x, y)
        grid = np.dstack([x, y, z])
        across, along = np.gradient(grid, axis=1), np.gradient(grid, axis=0)
        normal = np.cross(across, along)
        normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
        slope = 1 - np.abs(normal[..., 2])
        shape = Shape().sheet(grid)
        colors = np.broadcast_to(tint(x, y, z, slope), (*z.shape, 3)).reshape(-1, 3)
        ground = self.put(layer, self.mesh(shape, look, colors))
        ground.pass_index = 0
        return ground

    def shoot(self, layer, path):
        for name, things in self.layers.items():
            for thing in things:
                thing.visible_camera = name == layer
                # What is close by sinks away faster than the land behind it, so
                # it must not leave its shadow there.
                thing.hide_render = name == "near" and layer != "near"
        self.scene.render.filepath = path
        bpy.ops.render.render(write_still=True)

    def thin_out(self, layers, room=8, big=3500):
        """Leaves out the smaller of two things that would stand before one
        another, so that everything that stays can be made out, with some
        columns of room between small ones. Things that touch are one thing."""
        bpy.context.view_layer.update()
        for layer in layers:
            things = [thing for thing in self.layers.get(layer, []) if thing.pass_index]
            boxes = []
            for thing in things:
                box = np.array([thing.matrix_world @ mathutils.Vector(c) for c in thing.bound_box])
                boxes.append((box.min(0), box.max(0)))
            group = list(range(len(things)))

            def root(i):
                while group[i] != i:
                    i = group[i]
                return i

            views = []
            for low, high in boxes:
                middle = (low + high) / 2
                far = np.hypot(*middle[:2])
                wide = np.hypot(*(high - low)[:2]) / math.sqrt(2) / max(far, 1) * FOCUS
                column = math.atan2(middle[0], middle[1]) / math.tau * ROUND % ROUND
                rows = self.horizon - np.array((high[2], low[2])) / max(far, 1) * FOCUS
                views.append((column, wide / 2, *rows, far, wide * (rows[1] - rows[0])))
            free = [i for i, view in enumerate(views) if view[1] * 2 < 240 and view[4] > 3]
            for n, i in enumerate(free):
                for j in free[n + 1 :]:
                    if (boxes[i][0] < boxes[j][1]).all() and (boxes[j][0] < boxes[i][1]).all():
                        group[root(j)] = root(i)
            whole = {}
            for i in free:
                whole.setdefault(root(i), []).append(i)
            kept, gone = [], 0
            if layer == "near" and self.sparse:  # Close by, a thing now and then is enough.
                for n, part in enumerate(sorted(whole)):
                    if n % 2:
                        for i in whole.pop(part):
                            self.layers[layer].remove(things[i])
                            bpy.data.objects.remove(things[i])
            for parts in sorted(whole.values(), key=lambda some: -max(views[i][5] for i in some)):
                clash = False
                for i in parts:
                    column, half, top, foot, far, area = views[i]
                    more = room if area < 900 else 0
                    for other in kept:
                        across = abs((other[0] - column + ROUND / 2) % ROUND - ROUND / 2)
                        shared = min(2 * half + more, 2 * other[1], half + more + other[1] - across)
                        high = min(foot, other[3]) - max(top, other[2])
                        near = max(far, other[4]) < 3 * min(far, other[4])
                        if near and shared > 0 and high > 0:
                            clash |= shared * high > 0.22 * max(area, 1)
                # What is large is there on purpose.
                if clash and max(views[i][5] for i in parts) < big:
                    gone += len(parts)
                    for i in parts:
                        self.layers[layer].remove(things[i])
                        bpy.data.objects.remove(things[i])
                else:
                    kept += [views[i] for i in parts]
            print(self.name, layer, "left out", gone, "of", len(things), flush=True)

    def render(self, order, count=64, sharp=0.7, color=1.1, after=None, thin=(), style=None):
        """Every layer onto the grid. after(name, image, mask) may paint more;
        style(name, image, mask, things) is the hand of the world: see below;
        the layers in thin are cleared of what stands before something else."""
        done = {}
        self.thin_out(thin)
        for layer in order:
            if ONLY and layer not in ONLY:
                continue
            if layer in self.layers:
                path = f"{os.environ.get('SCENES_TMP', '/tmp')}/scene-{self.name}-{layer}.exr"
                if not (AGAIN and os.path.exists(path)):
                    self.shoot(layer, path)
                image, mask, own, things = finish(path, 1 if DRAFT else 2, sharp, color)
            else:
                image = np.zeros((TALL + OVER, ROUND, 3), np.float32)
                mask = own = np.zeros((TALL + OVER, ROUND), bool)
                things = np.full(mask.shape, -1)
            if after:
                image, mask = after(layer, np.float32(image), mask)
            for heap in self.heaps:
                if heap[0] == layer:
                    draw = heaps if self.puffy else billows
                    image, mask = draw(image, mask, own, self.horizon, *heap[1:])
            if style:
                image = style(layer, np.float32(image), mask, things)
            palette = panorama.tones(image[mask][::3], count)
            painted = panorama.paint(image, palette)
            done[layer] = painted, mask
            print(self.name, layer, round(time.time() - self.started), "s", flush=True)
            if mask.all():
                panorama.save(f"{self.name}_{layer}", painted)
            else:
                panorama.layer(f"{self.name}_{layer}", painted, mask)
        if done and OUT:
            view = np.zeros((TALL + OVER, ROUND, 3), np.uint8)
            for painted, mask in done.values():
                view[mask] = painted[mask]
            cv2.imwrite(f"{OUT}/{self.name}.png", view[..., ::-1])
        return done


# --- From the picture to pixel art.
def finish(path, scale, sharp, color):
    """A rendered layer on the grid: every pixel belongs to one thing, takes
    its colour from that alone, and the rim of a thing is dark, so that what
    stands in front of something else stays clear of it. Gives the image as
    blue, green, red, where there is something, and the same again."""
    part = {}
    for piece in OpenEXR.File(path).parts:
        part |= {name.split(".")[1]: channel.pixels for name, channel in piece.channels.items()}
    light = np.float32(part["Combined"])
    cover = light[..., 3]
    light = np.clip(light[..., 2::-1] / np.maximum(cover, 0.02)[..., None], 0, 1)
    image = np.where(light < 0.0031308, light * 12.92, 1.055 * light ** (1 / 2.4) - 0.055) * 255
    which = np.round(part["Object Index"]).astype(np.int64).squeeze()
    far = np.float32(part["Depth"]).squeeze()
    high, wide = which.shape[0] // scale, which.shape[1] // scale

    def cells(values):
        shape = (high, scale, wide, scale, *values.shape[2:])
        return np.moveaxis(values.reshape(shape), 2, 1).reshape(
            high, wide, scale * scale, *values.shape[2:]
        )

    # Fine grain goes, edges stay.
    image = cv2.bilateralFilter(np.float32(image), 5, 26, 2.0)
    solid, which, far, image = map(cells, (cover > 0.5, which, far, image))
    votes = (which[..., None] == which[..., None, :]).sum(-1) * solid - far * 1e-9
    best = votes.argmax(-1)[..., None]
    own = np.take_along_axis(which, best, -1)
    share = ((which == own) & solid).astype(np.float32)
    mask = solid.sum(-1) * 2 > scale * scale
    image = (image * share[..., None]).sum(2) / np.maximum(share.sum(-1), 1)[..., None]
    own = np.where(mask, own[..., 0], -1)
    far = np.where(mask, np.take_along_axis(far, best, -1)[..., 0], 1e9)
    # Single pixels are dust: they go to what is around them.
    same = np.zeros(own.shape, int)
    for down in (-1, 0, 1):
        for along in (-1, 0, 1):
            same += np.roll(own, (down, along), (0, 1)) == own
    for step in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        fresh = (same <= 2) & (np.roll(same, step, (0, 1)) > 3)
        for value in (image, own, far, mask, same):
            value[fresh] = np.roll(value, step, (0, 1))[fresh]
    wrapped = np.concatenate([image[:, -8:], image, image[:, :8]], 1)
    image = panorama.crisp(np.float32(wrapped), sharp * 0.6, color)[:, 8:-8]

    # Rims, but not of what is tiny or far off in the haze.
    size = np.bincount(own[own > 0].ravel(), minlength=2)
    big = (own > 0) & (size[np.maximum(own, 0)] >= 40) & (same >= 5)
    rim = np.zeros_like(mask)
    for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
        other, behind = np.roll(own, step, axis), np.roll(far, step, axis)
        rim |= big & (other != own) & (behind > far * 1.004)
    dark = np.clip(1.25 - far / 190, 0, 1) * 0.62
    image = np.where(rim[..., None], image * (1 - dark[..., None]), image)
    return np.float32(image), mask, mask, own


# --- Skies.
def clouds(s, layer, look, spots, seed=1, *_, **__):
    """Heaps of cloud with a flat foot, painted on the grid. spots: column, row
    of the picture, width in columns, and how high they tower."""
    lit = next(s.colors[name][1] for name, made in s.looks.items() if made == look)
    s.heaps.append((layer, [int(lit[i : i + 2], 16) for i in (4, 2, 0)], spots, seed))


def billows(image, mask, own, horizon, lit, spots, seed):
    """Clouds of round billows in five flat tones: the light comes from above,
    the foot takes on the colour of the sky. Nothing of the layer's own is
    painted over."""
    image, mask = image.copy(), mask.copy()
    lit = np.array(lit, np.float32)
    for k, (column, row, wide, flat) in enumerate(spots):
        dice = np.random.RandomState(seed * 31 + k)
        high = wide * min(flat, 0.62) * 0.62
        balls = []
        for t in np.linspace(-0.5, 0.5, max(4, int(wide / 11))):
            crown = max(0.0, 1 - abs(t * 2 + dice.randn() * 0.12) ** 1.7)
            r = wide * 0.05 + high * 0.34 * crown * (0.7 + dice.rand() * 0.6)
            balls.append((t * wide, r * 0.55 + crown * high * 0.55, r))
            if crown > 0.4:
                balls.append((t * wide + dice.randn() * 4, r * 0.4 + crown * high * 0.2, r * 1.05))
        reach = int(wide / 2 + high)
        y, x = np.mgrid[-int(high * 1.7) - 6 : 5, -reach : reach + 1].astype(np.float32)
        height = np.full(x.shape, 0.0, np.float32)
        for bx, up, r in balls:
            u, v = (x - bx) / r, (y + up) / r
            height = np.maximum(height, np.sqrt(np.maximum(0, 1 - u * u - v * v)) * r)
        whole = (height > 0) & (y <= 0)
        soft = cv2.GaussianBlur(height, (0, 0), 1.3 + wide / 120)
        down, across = np.gradient(soft)
        light = (down * 0.8 + across * 0.35) / np.sqrt(1 + down**2 + across**2)
        light = 0.42 + light * 0.75 + (-y / max(high, 1) - 0.4) * 0.35
        tone = np.where(whole, np.clip(light, 0, 1), -1)
        rows, columns = np.where(tone >= 0)
        to = rows + row + OVER + int(y[0, 0]), (columns + column - reach) % ROUND
        kept = (to[0] >= 0) & (to[0] < len(image))
        to = to[0][kept], to[1][kept]
        free = ~own[to]
        to = to[0][free], to[1][free]
        step = np.floor(tone[rows, columns][kept][free] * 4.99) / 4
        share = (0.34 + 0.62 * step)[:, None]
        below = np.where(mask[to][:, None], image[to], lit)
        image[to], mask[to] = below * (1 - share) + lit * share, True
    return np.float32(image), mask


def heaven(stops, glows=(), rows=TALL + OVER):
    """A smooth sky: stops of (row of the picture, colour), and lights of
    (column, row, reach, colour, strength), as blue, green, red."""
    y, x = np.mgrid[-OVER : rows - OVER, 0:ROUND].astype(np.float32)
    colors = np.array([[int(c[i : i + 2], 16) for i in (4, 2, 0)] for _, c in stops], np.float32)
    image = np.dstack([np.interp(y, [r for r, _ in stops], colors[:, k]) for k in range(3)])
    for column, row, reach, color, strength in glows:
        dx = (x - column + ROUND / 2) % ROUND - ROUND / 2
        share = np.exp(-np.hypot(dx, y - row) / reach)[..., None] * strength
        light = np.array([int(color[i : i + 2], 16) for i in (4, 2, 0)], np.float32)
        image = image * (1 - share) + light * share
    return np.float32(image)


def over(image, mask, below):
    """The picture where it is, else what lies behind."""
    return np.where(mask[..., None], image, below), np.ones_like(mask)


def cloud_bank(image, mask, tones, first, size, ranks=3, seed=1, gap=0.9, last=None):
    """Banks of round billows all the way round, one before the other: the
    first has its crest about this row of the picture, and every next one is
    larger and lower. tones run from the light to the shade. All that lies
    below the first bank is covered."""
    image, mask = image.copy(), mask.copy()
    dice = np.random.RandomState(seed)
    colors = np.array([[int(c[i : i + 2], 16) for i in (4, 2, 0)] for c in tones], np.float32)
    rows = np.arange(len(image))[:, None].astype(np.float32)
    across = np.arange(ROUND).astype(np.float32)
    row = first + OVER
    for rank in range(ranks):
        r = size * (1 + 0.55 * rank)
        heaps = noise(np.cos(across / ROUND * math.tau) * 5 + 9, np.sin(across / FOCUS) * 5, seed)
        heaps = row - heaps * r * 0.9
        crest = np.full(ROUND, 1e9, np.float32)
        middle, x = np.zeros((2, ROUND), np.float32), 0.0
        while x < ROUND:
            # Heaps of a few billows, the largest in the middle, and gaps.
            count, whole = dice.randint(2, 6), r * (0.7 + dice.rand() ** 2 * 1.1)
            for k in range(count):
                lift = math.sin((k + 0.5) / count * math.pi)
                wide = whole * (0.4 + 0.6 * lift) * (0.85 + dice.rand() * 0.3)
                off = (across - x + ROUND / 2) % ROUND - ROUND / 2
                inside = np.abs(off) < wide
                top = heaps[int(x) % ROUND] + wide * 0.4 - whole * lift * 0.35
                top = top - np.sqrt(np.maximum(0, wide**2 - off**2)) * 0.85
                shown = inside & (top < crest)
                crest[shown], middle[0][shown], middle[1][shown] = top[shown], off[shown], wide
                x += wide * (0.7 + dice.rand() * 0.5)
            x += r * dice.rand() * 0.8
        crest = np.minimum(crest, heaps + r * 0.3)
        crest = np.round(crest)
        # The light comes from above and from the left of every billow.
        deep = (rows - crest) / (r * gap * 1.5) + middle[0] / np.maximum(middle[1], 1) * 0.08
        deep += noise(across / 9, rows / 6, seed + rank) * 0.07
        tone = np.clip(np.floor(deep * (len(colors) - 1) + 0.55), 0, len(colors) - 1)
        inside = rows >= crest
        inside &= True if last is None else rows <= last + OVER
        image[inside], mask[inside] = colors[tone.astype(int)][inside], True
        row += r * 1.15
    return np.float32(image), mask


def tower(balls, tones, rows=TALL + OVER, sun=(-0.45, -0.72, 0.53), seed=1, deep=90.0, base=None):
    """Clouds with a body: balls of (column, row, depth, radius), lit as round
    things are, with small billows on the large ones. Gives the image and
    where it is cloud."""
    front = np.full((rows, ROUND), -1e9, np.float32)
    light = np.zeros((rows, ROUND), np.float32)
    dice = np.random.RandomState(seed)
    every = []
    for x, y, z, r in balls:
        every.append((x, y, z, r))
        for _ in range(int(5 + r * 0.5) if r > 5 else 0):
            a, b = -dice.rand() * math.pi, dice.rand() ** 0.7
            out = (math.cos(a) * b, math.sin(a) * b)
            lift_ = math.sqrt(max(0, 1 - b * b)) * 0.8
            small = r * (0.24 + dice.rand() * 0.24)
            every.append((x + out[0] * r * 0.92, y + out[1] * r * 0.92, z + lift_ * r, small))
    sun = np.array(sun) / np.linalg.norm(sun)
    for x, y, z, r in every:
        k = int(r) + 2
        v, u = np.mgrid[int(y) - k : int(y) + k + 1, int(x) - k : int(x) + k + 1]
        dx, dy = (u - x) / r, (v - y) / r
        up = np.sqrt(np.maximum(0, 1 - dx * dx - dy * dy))
        here = (dx * dx + dy * dy < 1) & (v >= 0) & (v < rows)
        v, u = v[here], u[here] % ROUND
        height = z + up[here] * r
        shown = height > front[v, u]
        v, u = v[shown], u[shown]
        front[v, u] = height[shown]
        lit = dx[here][shown] * sun[0] + dy[here][shown] * sun[1] + up[here][shown] * sun[2]
        light[v, u] = lit * min(1, 0.55 + r / 40)
    mask = front > -1e8
    around_ = np.concatenate([light[:, -20:], light, light[:, :20]], 1)
    solid = np.concatenate([mask[:, -20:], mask, mask[:, :20]], 1).astype(np.float32)
    soft = cv2.GaussianBlur(around_ * solid, (0, 0), 2.2) / np.maximum(cv2.GaussianBlur(solid, (0, 0), 2.2), 0.05)
    light = light * 0.6 + soft[:, 20:-20] * 0.4
    y = np.arange(rows)[:, None]
    low = np.zeros((1, ROUND)) if base is None else np.asarray(base)[None]
    fall = np.clip((y - low) / deep, 0, 1) if base is not None else 0
    # Cotton, not soap: the edge of a billow frays and its light is uneven.
    u = np.arange(ROUND)[None]
    fray = [noise(u / 7 + 40, y / 6, seed + k) * 2.6 + noise(u / 2.6, y / 2.6 + 9, seed + k) * 1.5 for k in (11, 12)]
    v, u = np.mgrid[0:rows, 0:ROUND]
    v, u = np.clip(np.rint(v + fray[0]), 0, rows - 1).astype(int), np.rint(u + fray[1]).astype(int) % ROUND
    light, mask = light[v, u], mask[v, u]
    grain = noise(np.arange(ROUND)[None] / 5, y / 4, seed + 3) * 0.1
    tone = np.clip(0.56 - light * 0.62 + fall * 0.5 + grain, 0, 1) * (len(tones) - 1)
    steps = np.array([[int(c[i : i + 2], 16) for i in (4, 2, 0)] for c in tones], np.float32)
    image = np.dstack([np.interp(tone, range(len(tones)), steps[:, k]) for k in range(3)])
    return np.float32(image), mask


def heaps(image, mask, own, horizon, lit, spots, seed):
    """Clouds of the sky, as `billows` but with a body."""
    image, mask = image.copy(), mask.copy()
    for k, (column, row, wide, flat) in enumerate(spots):
        dice = np.random.RandomState(seed * 31 + k)
        high = wide * min(flat, 0.62) * 0.8
        balls = []
        for t in np.linspace(-0.5, 0.5, max(5, int(wide / 8))):
            crown = max(0.05, 1 - abs(t * 2 + dice.randn() * 0.16) ** 1.6)
            r = wide * 0.045 + high * 0.3 * crown * (0.6 + dice.rand() * 0.7)
            foot = row + OVER
            balls.append((column + t * wide, foot - r * 0.5, 0, r * 0.9))
            balls.append((column + t * wide, foot - r * 0.5 - crown * high * 0.45, -r * 0.4, r))
        color = np.array(lit, np.float32)
        below = image[np.clip(row + OVER, 0, len(image) - 1), int(column) % ROUND]
        steps = [color, color * 0.82 + below * 0.18, color * 0.5 + below * 0.5, color * 0.22 + below * 0.72]
        codes = ["%02X%02X%02X" % tuple(int(np.clip(v, 0, 255)) for v in c[::-1]) for c in steps]
        body, there = tower(balls, codes, len(image), seed=seed + k)
        there &= ~own & (np.arange(len(image))[:, None] < row + OVER + 2)
        image[there], mask[there] = body[there], True
    return image, mask


def cloud_sea(image, mask, tones, first, size, ranks=3, seed=1, gap=1.2, tall=1.0):
    """A sea of cloud all the way round, in ranks that come nearer, each a
    range of towers and hollows of its own."""
    image, mask = image.copy(), mask.copy()
    dice = np.random.RandomState(seed)
    across = np.arange(ROUND) / ROUND * math.tau
    row = first + OVER
    for rank in range(ranks):
        r = size * (1 + 0.5 * rank)
        swell = noise(np.cos(across) * 3 + 9 + rank * 5, np.sin(across) * 3 + 5, seed + rank)
        crest = row - swell * r * 2.2 * tall
        balls, x = [], 0.0
        while x < ROUND:
            own = r * (0.55 + dice.rand() ** 2 * 1.0)
            top = crest[int(x) % ROUND]
            for k in range(4):
                balls.append((x + dice.randn() * own * 0.4, top + k * own * 1.05 + own * 0.6, k * own * 0.55, own * (1 + 0.1 * k)))
            x += own * (0.75 + dice.rand() * 0.6)
        body, there = tower(balls, tones, len(image), seed=seed + rank * 7, deep=r * 4.2, base=crest)
        # What lies under the first billows is cloud as well.
        fill = np.arange(len(image))[:, None] > crest[None] + r * 2.4
        dark = [int(tones[-1][i : i + 2], 16) for i in (4, 2, 0)]
        body[fill & ~there] = dark
        there |= fill
        image[there], mask[there] = body[there], True
        row += r * gap
    return np.float32(image), mask


def shine(image, mask, column, row, reach, color, strength):
    """Light that stands behind something."""
    y, x = np.mgrid[-OVER : len(image) - OVER, 0:ROUND].astype(np.float32)
    dx = (x - column + ROUND / 2) % ROUND - ROUND / 2
    share = (np.exp(-((np.hypot(dx, (y - row) * 1.15) / reach) ** 1.5)) * strength * mask)[..., None]
    light = np.array([int(color[i : i + 2], 16) for i in (4, 2, 0)], np.float32)
    return 255 - (255 - image) * (1 - share * light / 255), mask


# --- The hand of a world. Every one is drawn in a way of its own, always on
# the same grid of pixels.
def _rim(things, grey, edge=26):
    line = np.zeros(things.shape, bool)
    for axis, step in ((0, 1), (1, 1)):
        line |= (np.roll(things, step, axis) != things) & (things > 0)
        line |= np.abs(np.roll(grey, step, axis) - grey) > edge
    return line


def ink(line="200810", bands=5, dots=0.5, edge=24, strength=0.85, span=(30, 235)):
    """A comic: flat tones, black contours, and dots of the printer in the
    half-dark."""

    def draw(layer, image, mask, things):
        flat = cv2.bilateralFilter(image, 7, 40, 4)
        grey = flat.mean(-1)
        step = (span[1] - span[0]) / bands
        want = span[0] + (np.floor((grey - span[0]) / step) + 0.5) * step
        out = flat * (np.clip(want, 8, 250) / np.maximum(grey, 6))[..., None]
        y, x = np.mgrid[0 : image.shape[0], 0 : image.shape[1]]
        dot = ((x + y) % 4 < 1) & ((x - y) % 4 < 1)
        half = (grey < span[0] + step * 2.2) & (grey > span[0] + step * 0.4)
        out = np.where((dot & half)[..., None], out * (1 + dots), out)
        color = np.array([int(line[i : i + 2], 16) for i in (4, 2, 0)], np.float32)
        black = (_rim(things, grey, edge) & mask)[..., None]
        return np.float32(np.where(black, out * (1 - strength) + color * strength, out))

    return draw


def engraving(dark="08201C", light="E8FFDC", gap=4, strength=0.55):
    """An old print: strokes that follow the shade, crossed where it is
    darkest."""

    def draw(layer, image, mask, things):
        grey = cv2.GaussianBlur(image.mean(-1), (0, 0), 0.8)
        y, x = np.mgrid[0 : image.shape[0], 0 : image.shape[1]]
        bend = np.sin(x / ROUND * math.tau * 9) * 5
        one = (x + y * 2 + bend).astype(int) % gap == 0
        two = (x - y * 2 + bend).astype(int) % gap == 0
        level = (grey - np.percentile(grey[mask], 4)) / max(1, np.ptp(np.percentile(grey[mask], (4, 92))))
        a = np.array([int(dark[i : i + 2], 16) for i in (4, 2, 0)], np.float32)
        b = np.array([int(light[i : i + 2], 16) for i in (4, 2, 0)], np.float32)
        out = image.copy()
        lines = (one & (level < 0.5)) | (two & (level < 0.2))
        out = np.where(lines[..., None], out * (1 - strength) + a * strength, out)
        shiny = one & (level > 0.78) & (level < 1.1)
        out = np.where(shiny[..., None], out * 0.6 + b * 0.4, out)
        return np.float32(out)

    return draw


def dabs(size=5, seed=1, wild=16, layers=("sky", "far", "land"), swirl=0.0):
    """Dabs of a broad brush, each of one colour, along the way things run;
    with swirl they curl round one another where nothing else leads them."""

    def draw(layer, image, mask, things):
        if layer not in layers:
            return image
        dice = np.random.RandomState(seed)
        high, wide = mask.shape
        out = image.copy()
        big = np.maximum(np.bincount(np.maximum(things, 0).ravel()), 1)
        loose = (things <= 0) | (big[np.maximum(things, 0)] > 2500)
        grey = cv2.GaussianBlur(image.mean(-1), (0, 0), 2)
        down, along = np.gradient(grey)
        count = int(high * wide / size * 0.9)
        v, u = np.mgrid[0:high, 0:wide].astype(np.float32)
        bend = np.cos(u / ROUND * math.tau), np.sin(u / ROUND * math.tau)
        curl = noise(bend[0] * 4 + 9 + v / 110, bend[1] * 4 + 9 + v / 70, seed + 5) * swirl
        for y, x in zip(dice.randint(0, high, count), dice.randint(0, wide, count)):
            if not (mask[y, x] and loose[y, x]):
                continue
            a = math.atan2(along[y, x], -down[y, x]) if abs(down[y, x]) + abs(along[y, x]) > 1.2 else 0.15 + curl[y, x]
            color = image[y, x] + dice.randn() * wild * 0.5 + dice.randn(3) * wild * 0.35
            for t in range(-size, size + 1):
                v, u = int(y + math.sin(a) * t), int(x + math.cos(a) * t) % wide
                for w in (0, 1):
                    if v + w < high and v >= 0 and mask[v + w, u] and things[v + w, u] == things[y, x]:
                        out[v + w, u] = color
        return np.float32(out)

    return draw


def facets(size=9, seed=1, vivid=1.5):
    """Everything wide is cut like ice: cells of one tone with bright edges."""

    def draw(layer, image, mask, things):
        if layer == "sky":
            return image
        dice = np.random.RandomState(seed)
        cell = _cells(mask.shape, size, seed, 1.25)
        sizes = np.bincount(np.maximum(things, 0).ravel())
        loose = mask & ((things <= 0) | (sizes[np.maximum(things, 0)] > 6000))
        mean = _mean(image, cell, loose)
        grey = mean.mean(1, keepdims=True)
        mean = np.clip((grey + (mean - grey) * vivid - 150) * 1.2 + 150, 0, 255)
        mean = mean * (0.88 + dice.rand(len(mean), 1) * 0.24)
        out = image.copy()
        out[loose] = (mean[cell] * 0.85 + image * 0.15)[loose]
        rim = loose & (np.roll(cell, 1, 1) != cell)
        out[rim] = out[rim] * 0.72 + 255 * 0.28 * np.array((1, 0.97, 0.9))
        return np.float32(out)

    return draw


def paper(tones=9, shadow=3, layers=("far", "land"), seed=1):
    """Cut out of coloured paper and laid in layers: flat shapes, a shadow
    under every edge, the grain of the sheet."""

    def draw(layer, image, mask, things):
        flat = image
        for _ in range(3):
            flat = cv2.bilateralFilter(np.float32(flat), 9, 34, 6)
        grey = flat.mean(-1)
        step = 255 / tones
        out = flat * ((np.floor(grey / step) + 0.55) * step / np.maximum(grey, 5))[..., None]
        level = np.floor(grey / step)
        edge = (np.roll(level, shadow, 0) > level) | ((np.roll(things, shadow, 0) != things) & (np.roll(things, shadow, 0) > 0))
        out = np.where((edge & mask)[..., None], out * 0.86, out)
        lip = (np.roll(level, 1, 0) != level) & mask
        out = np.where(lip[..., None], out * 0.8 + 255 * 0.2, out)
        grain = np.random.RandomState(seed).randn(*mask.shape)
        grain = cv2.GaussianBlur(grain, (0, 0), 0.7)
        return np.float32(out * (1 + grain[..., None] * 0.05))

    return draw


def neon(reach=7, strength=0.9, floor=170, edge=None):
    """Lights bleed into the dark round them."""

    def draw(layer, image, mask, things):
        peak = image.max(-1, keepdims=True)
        lit = image * np.clip((peak - floor) / (255 - floor), 0, 1)
        lit = np.concatenate([lit[:, -40:], lit, lit[:, :40]], 1)
        glow = sum(cv2.GaussianBlur(np.float32(lit), (0, 0), reach * k) for k in (1, 2.6))[:, 40:-40]
        out = 255 - (255 - image) * (1 - np.clip(glow * strength / 255, 0, 1))
        if edge:
            color = np.array([int(edge[i : i + 2], 16) for i in (4, 2, 0)], np.float32)
            top = (np.roll(things, 1, 0) != things) & (things > 0) & mask
            out = np.where(top[..., None], out * 0.45 + color * 0.55, out)
        return np.float32(out)

    return draw


def several(*hands):
    def draw(layer, image, mask, things):
        for hand in hands:
            image = hand(layer, image, mask, things)
        return image

    return draw


def _color(code):
    return np.array([int(code[i : i + 2], 16) for i in (4, 2, 0)], np.float32)


def _loose(things, mask, big=5000):
    """What is ground, sky or mountain, and not a thing that must stay clear."""
    sizes = np.bincount(np.maximum(things, 0).ravel())
    return mask & ((things <= 0) | (sizes[np.maximum(things, 0)] > big))


def _cells(shape, size, seed, flat=1.0):
    """Which cell each pixel is in, closed all the way round."""
    dice = np.random.RandomState(seed)
    high, wide = shape
    rows, columns = high // size + 2, wide // size
    py = (np.arange(rows)[:, None] + dice.rand(rows, columns)) * size
    px = (np.arange(columns)[None] + dice.rand(rows, columns)) * wide / columns
    y, x = np.mgrid[0:high, 0:wide].astype(np.float32)
    cell, best = np.zeros(shape, int), np.full(shape, 1e9)
    cy, cx = (y / size).astype(int), (x * columns / wide).astype(int)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            r, c = np.clip(cy + a, 0, rows - 1), (cx + b) % columns
            dx = (x - px[r, c] + wide / 2) % wide - wide / 2
            d = np.hypot(dx, (y - py[r, c]) * flat)
            near = d < best
            best[near], cell[near] = d[near], (r * columns + c)[near]
    return cell


def _mean(image, cell, where):
    count = np.maximum(np.bincount(cell[where], minlength=cell.max() + 1), 1)
    return np.stack([np.bincount(cell[where], image[..., k][where], cell.max() + 1) / count for k in range(3)], 1)


def _round(image, how):
    """A filter on a picture that closes on itself."""
    wide = np.concatenate([image[:, -40:], image, image[:, :40]], 1)
    return how(np.float32(wide))[:, 40:-40]


def clay(seed=1, gloss=0.5):
    """Modelled in clay: soft lumps, a shine on top, prints of the fingers."""

    def draw(layer, image, mask, things):
        soft = _round(image, lambda a: cv2.bilateralFilter(a, 9, 46, 4))
        y, x = np.mgrid[0 : mask.shape[0], 0 : mask.shape[1]].astype(np.float32)
        warp = noise(x / 46, y / 30, seed) * 15 + noise(x / 15, y / 12, seed + 1) * 2.4
        print_ = np.sin(warp * 4.4) * smooth(noise(x / 30, y / 22, seed + 2), 0.05, 0.3)
        lump = noise(x / 9, y / 7, seed + 3)
        relief = print_ * 0.7 + lump * 2.0
        slope = relief - np.roll(np.roll(relief, 1, 0), 1, 1)
        loose = _loose(things, mask)
        depth = 0.05 if layer == "sky" else 0.12
        out = soft * (1 - slope * depth * np.where(loose, 1, 0.3))[..., None]
        top = mask & (things > 0) & (np.roll(things, 2, 0) != things) & (np.roll(things, 1, 0) == things)
        return np.float32(np.where(top[..., None], out * (1 - 0.3 * gloss) + 255 * 0.3 * gloss, out))

    return draw


def duotone(stops, keep=34, steps=9, share=0.85):
    """A theatre of shadows: everything in steps of one scale, only what
    shines or is bright in colour keeps its own."""

    def draw(layer, image, mask, things):
        grey = _round(image, lambda a: cv2.bilateralFilter(a, 7, 30, 4)).mean(-1)
        fine = steps * 2 if layer == "sky" else steps
        level = np.round(grey / 255 * fine) / fine
        scale = np.array([_color(code) for _, code in stops])
        where = [at_ for at_, _ in stops]
        tone = np.dstack([np.interp(level, where, scale[:, k]) for k in range(3)])
        warm = image[..., 2] - np.minimum(image[..., 0], image[..., 1])
        bright = np.maximum(smooth(warm, keep, keep * 2.2), smooth(grey, 205, 240))[..., None] * (things > 0)[..., None]
        part = share * (1 - bright)
        return np.float32(image * (1 - part) + tone * part)

    return draw


def scratch(light="E8F4FF", gap=4, strength=0.6):
    """Scratched out of black: strokes of light that follow what is lit."""

    def draw(layer, image, mask, things):
        soft = _round(image, lambda a: cv2.GaussianBlur(a, (0, 0), 1.2)).mean(-1)
        y, x = np.mgrid[0 : mask.shape[0], 0 : mask.shape[1]].astype(np.float32)
        bend = noise(x / 40, y / 40, 5) * 9
        level = soft / max(30, np.percentile(soft[mask], 97))
        out = image * np.clip(0.42 + level * 0.75, 0, 1.15)[..., None]
        ray = _color(light) * 0.35 + image * 1.05 + 14
        for a, b, low in ((1, 2.4, 0.2), (1, -2.4, 0.42), (0.1, 2, 0.7)):
            line = ((x * a + y * b + bend) % (gap * 2)) < 1.1
            out = np.where((line & (level > low))[..., None], out * (1 - strength) + ray * strength, out)
        return np.float32(np.clip(out, 0, 255))

    return draw


def glass(size=13, line="2A1A10", seed=1, strength=0.9, glow=0.0, flat=1.0, layers=("sky", "land", "far"), vivid=1.18):
    """A window of coloured glass: panes of one colour each, set in lead."""

    def draw(layer, image, mask, things):
        if layer not in layers:
            return image
        loose = _loose(things, mask, 2600)
        sky = layer == "sky"
        cell = _cells(mask.shape, size * 2 if sky else size, seed, flat)
        dice = np.random.RandomState(seed)
        pane = _mean(image, cell, loose)
        grey = pane.mean(1, keepdims=True)
        pane = np.clip(grey + (pane - grey) * vivid, 0, 255) * (0.46 if glow else 1) * (0.88 + dice.rand(len(pane), 1) * 0.24)
        out = image.copy()
        out[loose] = (pane[cell] * 0.88 + image * 0.12)[loose]
        lead = loose & ((np.roll(cell, 1, 1) != cell) | (np.roll(cell, 1, 0) != cell))
        edge = mask & (things > 0) & ((np.roll(things, 1, 1) != things) | (np.roll(things, 1, 0) != things)) & ~loose
        color = _color(line)
        part = strength * (0.35 + 0.65 * smooth(noise(np.arange(mask.shape[1])[None] / 30, np.arange(mask.shape[0])[:, None] / 22, seed), -0.3, 0.4)) if glow else strength
        part = np.broadcast_to(part, mask.shape)[..., None] * (0.6 if sky else 1)
        out = np.where(lead[..., None], out * (1 - part) + color * part, out)
        out = np.where(edge[..., None] & (glow == 0), out * 0.4 + color * 0.6, out)
        if glow:
            shine_ = np.where(lead[..., None], color * part, 0)
            out = 255 - (255 - out) * (1 - _round(np.float32(shine_), lambda a: cv2.GaussianBlur(a, (0, 0), 2.2)) * glow / 255)
        return np.float32(out)

    return draw


def weave(warp=3, strength=0.16, tones=11):
    """Woven on a loom: threads across and along, colours in steps."""

    def draw(layer, image, mask, things):
        flat = _round(image, lambda a: cv2.bilateralFilter(a, 7, 36, 4))
        loose = _loose(things, mask, 12000)
        y, x = np.mgrid[0 : mask.shape[0], 0 : mask.shape[1]]
        # Each thread is two rows high and keeps its colour for a stitch.
        u, v = (x // warp) * warp, (y // 2) * 2
        u = np.where((y // 2) % 2 == 0, u, np.minimum(u + warp // 2, mask.shape[1] - 1))
        held = np.where((mask[v, u] & loose[v, u] & loose)[..., None], flat[v, u], flat)
        grey = held.mean(-1)
        step = 255 / tones
        held = held * ((np.floor(grey / step) + 0.5) * step / np.maximum(grey, 6))[..., None]
        over_ = ((x // warp + y // 2) % 2 == 0).astype(np.float32)
        thread = (over_ - 0.5) * strength + np.where(y % 2 == 0, strength * 0.35, -strength * 0.35)
        out = np.where(loose[..., None], held * 0.85 + image * 0.15, image)
        return np.float32(out * (1 + thread * np.where(loose, 1, 0.55))[..., None])

    return draw


def knit(strength=0.2):
    """Knitted of wool: rows of stitches like small hearts."""

    def draw(layer, image, mask, things):
        loose = _loose(things, mask, 12000)
        y, x = np.mgrid[0 : mask.shape[0], 0 : mask.shape[1]]
        high, wide = mask.shape
        arm = np.abs(x % 6 - 2.5).astype(int)
        row = (y + arm) // 4
        v = np.clip(row * 4 - arm + 1, 0, high - 1)
        u = (x // 6) * 6 + np.where(x % 6 < 3, 1, 4)
        u = np.minimum(u, wide - 1)
        held = np.where((loose & loose[v, u])[..., None], image[v, u], image)
        part = (y + arm) % 4
        shade = np.choose(part, (0.55, 0.2, 0.0, -1.0)) * strength + np.where((x % 6 == 0) | (x % 6 == 5), -strength * 0.35, 0)
        return np.float32(held * (1 + shade * np.where(loose, 1, 0.5))[..., None])

    return draw


def mosaic(size=5, grout="3A2452", seed=1, layers=("sky", "far", "land"), gold=0.05):
    """Small glazed tiles, laid in waves, some of them gold."""

    def draw(layer, image, mask, things):
        if layer not in layers:
            return image
        loose = _loose(things, mask, 15000)
        y, x = np.mgrid[0 : mask.shape[0], 0 : mask.shape[1]]
        wave = np.round(np.sin(x / ROUND * math.tau * 6) * 7 + np.sin(x / ROUND * math.tau * 11 + 1) * 3).astype(int)
        r, c = (y + wave + 40) // size, x // size
        cell = r * (ROUND // size + 2) + c
        dice = np.random.RandomState(seed)
        tile = _mean(image, cell, loose)
        luck = dice.rand(len(tile), 1)
        tile = tile * (0.86 + dice.rand(len(tile), 1) * 0.28)
        tile = np.where(luck < gold, tile * 0.45 + _color("F4C860") * 0.55, tile)
        seam = ((y + wave + 40) % size == 0) | (x % size == 0)
        gleam = ((y + wave + 40) % size == 1) & (x % size < size - 1) & (x % size > 0)
        out = np.where(loose[..., None], tile[cell], image)
        out = np.where((loose & seam)[..., None], out * 0.55 + _color(grout) * 0.45, out)
        return np.float32(np.where((loose & gleam)[..., None], out * 1.1 + 8, out))

    return draw


def fresco(seed=1, plaster="F4E8D0"):
    """Painted on wet plaster: chalky colours, fine cracks, bare spots."""

    def draw(layer, image, mask, things):
        y, x = np.mgrid[0 : mask.shape[0], 0 : mask.shape[1]].astype(np.float32)
        loose = _loose(things, mask)
        chalk = _color(plaster)
        flat = _round(image, lambda a: cv2.bilateralFilter(a, 9, 30, 5))
        share = (0.16 + 0.1 * noise(x / 60, y / 40, seed))[..., None]
        out = flat * (1 - share) + chalk * share
        out = out * (1 + 0.07 * noise(x / 2.2, y / 2.2, seed + 1) + 0.06 * noise(x / 17, y / 3, seed + 4))[..., None]
        cell = _cells(mask.shape, 46, seed, 1.3)
        bent = cell[np.clip(y + noise(x / 7, y / 7, seed + 2) * 7, 0, mask.shape[0] - 1).astype(int), ((x + noise(x / 7, y / 7, seed + 3) * 7) % ROUND).astype(int)]
        crack = loose & ((np.roll(bent, 1, 1) != bent) | (np.roll(bent, 1, 0) != bent)) & (noise(x / 40, y / 40, seed + 5) > -0.05)
        out = np.where(crack[..., None], out * 0.74, out)
        bare = loose & (noise(x / 26, y / 20, seed + 6) + 0.3 * noise(x / 5, y / 5, seed + 7) > 0.62)
        return np.float32(np.where(bare[..., None], out * 0.55 + chalk * 0.42, out))

    return draw


def charcoal(seed=1, paper_="D8CCC0", dark="0E0A0C", hot=46):
    """Charcoal on rough paper, and one red chalk for all that burns."""

    def draw(layer, image, mask, things):
        y, x = np.mgrid[0 : mask.shape[0], 0 : mask.shape[1]].astype(np.float32)
        soft = _round(image, lambda a: cv2.bilateralFilter(a, 7, 30, 4))
        grey = soft.mean(-1)
        low, high = np.percentile(grey[mask], (3, 97))
        level = np.clip((grey - low) / max(20, high - low), 0, 1)
        tooth = noise(x / 1.6, y / 1.6, seed) * 0.5 + noise(x / 4 + y / 4, (y - x) / 1.5, seed + 1) * 0.5
        level = np.clip(level * 0.8 + 0.06 + tooth * 0.2, 0, 1)
        level = np.round(level * 8) / 8
        out = _color(dark) + (_color(paper_) - _color(dark)) * (level * (0.62 if layer != "sky" else 0.7))[..., None]
        heat = image[..., 2] - image[..., 1] * 0.55 - image[..., 0] * 0.55
        burns = smooth(heat, hot, hot * 2)[..., None] * (1 if layer != "sky" else 0.75)
        red = np.clip(image * np.array((0.45, 0.6, 1.25)), 0, 255)
        return np.float32(out * (1 - burns) + red * burns)

    return draw


def wash(seed=1, white=0.2):
    """Water colours: washes that pool at their edges on a white sheet."""

    def draw(layer, image, mask, things):
        y, x = np.mgrid[0 : mask.shape[0], 0 : mask.shape[1]].astype(np.float32)
        v = np.clip(y + noise(x / 11, y / 11, seed) * 3, 0, mask.shape[0] - 1).astype(int)
        u = ((x + noise(x / 11, y / 11, seed + 1) * 3) % ROUND).astype(int)
        loose = _loose(things, mask)
        moved = np.where((loose & loose[v, u])[..., None], image[v, u], image)
        flat = moved
        for _ in range(3):
            flat = _round(flat, lambda a: cv2.bilateralFilter(a, 9, 30, 6))
        grey = flat.mean(-1)
        level = np.floor(grey / 20)
        flat = flat * ((level + 0.5) * 20 / np.maximum(grey, 6))[..., None]
        pool_ = (np.roll(level, 1, 0) > level) | (np.roll(level, 1, 1) > level) | (np.roll(level, -1, 1) > level)
        bloom = noise(x / 38, y / 30, seed + 2) * 0.5 + noise(x / 9, y / 9, seed + 3) * 0.25
        share = np.clip(white + bloom * 0.2, 0, 0.6)[..., None]
        flat = flat.mean(-1, keepdims=True) + (flat - flat.mean(-1, keepdims=True)) * 1.3
        out = flat * (1 - share) + np.array((240, 250, 255)) * share
        out = np.where((pool_ & mask)[..., None], out * 0.86, out)
        return np.float32(out * (1 + 0.035 * noise(x / 1.8, y / 1.8, seed + 4))[..., None])

    return draw


def woodblock(line="101C38", bands=6, seed=1):
    """Printed from blocks of wood: flat colours, a blue contour, the grain
    of the block in every wide field."""

    def draw(layer, image, mask, things):
        y, x = np.mgrid[0 : mask.shape[0], 0 : mask.shape[1]].astype(np.float32)
        flat = image
        for _ in range(3):
            flat = _round(flat, lambda a: cv2.bilateralFilter(a, 9, 36, 6))
        grey = flat.mean(-1)
        step = 255 / bands / 1.6
        level = np.floor(grey / step)
        out = flat * (((level + 0.5) * step) / np.maximum(grey, 6))[..., None]
        loose = _loose(things, mask)
        ring = noise(x / 90, y / 7, seed) * 7 + noise(x / 40, y / 3, seed + 1)
        grain = np.abs(ring % 1 - 0.5) < 0.1
        out = np.where((loose & grain)[..., None], out * 0.91 + 6, out)
        contour = mask & (things > 0) & ((np.roll(things, 1, 1) != things) | (np.roll(things, 1, 0) != things))
        contour |= mask & loose & (np.roll(level, 1, 0) > level + 1)
        return np.float32(np.where(contour[..., None], out * 0.3 + _color(line) * 0.7, out))

    return draw


def poster(inks, dot=4, seed=1, slip=1):
    """An old box of a board game: a few inks, dots for what lies between
    them, and one plate that has slipped."""
    plates = np.array([_color(code) for code in inks])

    def draw(layer, image, mask, things):
        y, x = np.mgrid[0 : mask.shape[0], 0 : mask.shape[1]]
        flat = _round(image, lambda a: cv2.bilateralFilter(a, 7, 34, 4))
        gap = np.stack([((flat - ink_) ** 2 * (0.8, 1.3, 1.0)).sum(-1) for ink_ in plates], -1)
        order = np.argsort(gap, -1)
        first, second = plates[order[..., 0]], plates[order[..., 1]]
        a, b = np.sqrt(np.take_along_axis(gap, order[..., :2], -1)).transpose(2, 0, 1)
        share = a / np.maximum(a + b, 1)
        cx, cy = (x + y) % dot - dot / 2 + 0.5, (x - y) % dot - dot / 2 + 0.5
        round_ = np.hypot(cx, cy) / (dot * 0.72)
        out = np.where((round_ < share * 1.25)[..., None], second, first)
        edge = (np.roll(things, (slip, slip), (0, 1)) != things) & (things > 0) & mask
        out = np.where(edge[..., None], plates[0] * 0.8 + out * 0.2, out)
        return np.float32(out * 0.72 + image * 0.28)

    return draw
