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
        self.heaps, self.colors = [], {}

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
            if layer == "near":  # Close by, a thing now and then is enough.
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

    def render(self, order, count=64, sharp=0.7, color=1.1, after=None, thin=()):
        """Every layer onto the grid. after(name, image, mask) may paint more;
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
                image, mask, own = finish(path, 1 if DRAFT else 2, sharp, color)
            else:
                image = np.zeros((TALL + OVER, ROUND, 3), np.float32)
                mask = own = np.zeros((TALL + OVER, ROUND), bool)
            if after:
                image, mask = after(layer, np.float32(image), mask)
            for heap in self.heaps:
                if heap[0] == layer:
                    image, mask = billows(image, mask, own, self.horizon, *heap[1:])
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
    return np.float32(image), mask, mask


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
