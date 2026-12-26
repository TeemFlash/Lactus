"""What the scenes of tool/scenes share.

Each scene is a small place built here in Blender out of plain geometry, with
the camera where the ball is. A cylindrical camera takes it all the way round
in 1080 columns, a layer at a time, and `Scene.render` brings every layer onto
the pixel grid of the game with tool/panorama.py.

    uv venv -p 3.13 bl && uv pip install -p bl/bin/python bpy opencv-python-headless pillow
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
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import panorama  # noqa: E402

ROUND, TALL, OVER = 1080, 480, 160  # columns, rows, rows of sky above them
FOCUS = ROUND / math.tau
DRAFT = "--draft" in sys.argv
ONLY = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None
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
        scene.cycles.samples = 12 if DRAFT else 16
        scene.cycles.use_denoising = True
        scene.cycles.max_bounces = 4
        scene.cycles.sample_clamp_indirect = 4
        scene.render.film_transparent = True
        scene.view_settings.view_transform = "Standard"
        scene.render.resolution_x = ROUND * (1 if DRAFT else 2)
        scene.render.resolution_y = (TALL + OVER) * (1 if DRAFT else 2)
        scene.render.image_settings.file_format = "PNG"
        scene.render.image_settings.color_mode = "RGBA"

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
        return self.put(layer, self.mesh(shape, look, colors))

    def shoot(self, layer, path):
        for name, things in self.layers.items():
            for thing in things:
                thing.visible_camera = name == layer
                # What is close by sinks away faster than the land behind it, so
                # it must not leave its shadow there.
                thing.hide_render = name == "near" and layer != "near"
        self.scene.render.filepath = path
        bpy.ops.render.render(write_still=True)

    def render(self, order, count=64, sharp=0.7, color=1.1, after=None, keep=()):
        """Every layer onto the grid. after(name, image, mask) may paint more."""
        done = {}
        for layer in order:
            if ONLY and layer not in ONLY:
                continue
            path = f"{os.environ.get('SCENES_TMP', '/tmp')}/scene-{'draft-' if DRAFT else ''}{self.name}-{layer}.png"
            self.shoot(layer, path)
            image = cv2.imread(path, cv2.IMREAD_UNCHANGED).astype(np.float32)
            cover = image[..., 3:] / 255
            if not DRAFT:
                size = ROUND, TALL + OVER
                image = cv2.resize(image[..., :3] * cover, size, interpolation=cv2.INTER_AREA)
                cover = cv2.resize(cover, size, interpolation=cv2.INTER_AREA)[..., None]
                image /= np.maximum(cover, 0.02)
            image, mask = np.float32(image[..., :3]), cover[..., 0] > 0.5
            # What is sharpened at the rim must not take in the void beyond.
            mean = cv2.blur(image * mask[..., None], (5, 5)), cv2.blur(np.float32(mask), (5, 5))
            image = np.where(mask[..., None], image, mean[0] / np.maximum(mean[1], 0.01)[..., None])
            wrapped = np.concatenate([image[:, -8:], image, image[:, :8]], 1)
            image = panorama.crisp(np.float32(wrapped), sharp, color)[:, 8:-8]
            if after:
                image, mask = after(layer, np.float32(image), mask)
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


# --- Skies.
def clouds(s, layer, look, spots, seed=1, puffs=60, detail=1.6):
    """Heaps of cloud with a flat foot. spots: column, row of the picture,
    width in columns, and how high they tower."""
    billow, fine = (bpy.data.textures.new(name, "CLOUDS") for name in ("billow", "fine"))
    billow.noise_scale, billow.noise_depth, fine.noise_scale, fine.noise_depth = 14, 4, 5, 3
    for k, (column, row, wide, flat) in enumerate(spots):
        # On a cylinder one column round the eye the lens bends nothing.
        dice, shape = np.random.RandomState(seed + k), Shape()

        def puff(x, z, r, squash=1.0):
            here = column + x * wide
            size = np.array((1.15, 0.25, squash)) * r * wide
            shape.ball(
                size, at(here, FOCUS + k * 0.5, s.horizon - row + z * wide), 0, 14, facing(here)
            )

        for _ in range(puffs):
            x = float(np.clip(dice.randn() * 0.2, -0.45, 0.45))
            high = max(0.0, 1 - (abs(x) / 0.5) ** 1.5)
            r = 0.035 + 0.075 * high * dice.rand()
            puff(x, dice.rand() * high * flat * 0.72 + r * 0.35, r)
        for x in np.linspace(-0.48, 0.48, 15):
            r = 0.05 * (1.15 - abs(x) * 1.3)
            puff(x, r * 0.3, r * 1.4, 0.45)
        thing = s.put(layer, s.mesh(shape, look))
        s.melt(thing, max(0.6, wide / 110) / detail * 1.4, 0)
        for texture, strength in ((billow, 0.1), (fine, 0.05)):
            push = thing.modifiers.new("push", "DISPLACE")
            push.texture_coords = "GLOBAL"
            push.texture, push.strength, push.mid_level = texture, strength * wide, 0.45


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
