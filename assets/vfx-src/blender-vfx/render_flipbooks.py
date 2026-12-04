"""Animate white-layer meshes in Blender and render black/white background pairs."""

import argparse
from math import atan2, cos, exp, hypot, pi, sin, tau
from pathlib import Path
import sys

import bpy
import numpy as np
from PIL import Image


ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "build/vfx-blender"
PREVIEW = ROOT / "build/screenshots/phase11/blender/agent5"
LAYERS = ("rim", "body", "core", "glow")
CELL = 256
ATLAS = CELL * 8


def ease(value):
    t = min(max(0.0, float(value)), 1.0)
    return t * t * (3 - 2 * t)


def envelope(age, enter=0.18, leave=0.71):
    return ease(age / enter) * ease((1 - age) / (1 - leave))


def taper(t, head=1.2, tail=0.54):
    return 3.12 * t ** head * (1 - t) ** tail


def steps(count):
    return [i / count for i in range(count + 1)]


class Layer:
    def __init__(self):
        self.vertices = []
        self.opacity = []
        self.faces = []

    def ribbon(self, path, width, opacity, feather, count=28):
        if opacity < 0.003:
            return
        base = len(self.vertices)
        cross = (-1, -0.72, -0.38, 0, 0.38, 0.72, 1) if feather else (-1, 0, 1)
        profile = tuple(max(0, (exp(-4 * across * across) - exp(-4)) / (1 - exp(-4))) for across in cross) if feather else (0.98, 1, 0.98)
        points = [path(t) for t in steps(count)]
        for i, (x, y) in enumerate(points):
            px, py = points[max(0, i - 1)]
            nx, ny = points[min(count, i + 1)]
            norm = max(1e-6, hypot(nx - px, ny - py))
            half = max(0.00038, width(i / count))
            for across, alpha in zip(cross, profile):
                self.vertices.append((x - (ny - py) / norm * across * half, y + (nx - px) / norm * across * half, base * 0.000002))
                self.opacity.append(opacity * alpha)
        step = len(cross)
        for i in range(count):
            for j in range(step - 1):
                a = base + i * step + j
                self.faces.append((a, a + 1, a + step + 1, a + step))

    def disc(self, x, y, rx, ry, angle, opacity, phase, sharp=False):
        if opacity < 0.003 or min(rx, ry) <= 0.001:
            return
        base = len(self.vertices)
        sides = 34
        aa = cos(angle)
        bb = sin(angle)
        fractions = (0.02, 0.31, 0.52, 0.71, 0.83, 0.92, 1.0)
        for ring in fractions:
            for j in range(sides):
                theta = j * tau / sides
                wave = 1 + ring * (0.071 * sin(5 * theta + phase) + 0.049 * cos(9 * theta - phase * 2))
                u, v = cos(theta) * rx * ring * wave, sin(theta) * ry * ring * wave
                self.vertices.append((x + aa * u - bb * v, y + bb * u + aa * v, base * 0.000002))
                alpha = (1 - ease((ring - 0.84) / 0.16)) if sharp else (1 - ease(ring)) ** 1.67
                self.opacity.append(alpha * opacity)
        self.faces.append(tuple(base + i for i in range(sides)))
        for ring in range(len(fractions) - 1):
            for j in range(sides):
                a = base + ring * sides + j
                b = base + ring * sides + (j + 1) % sides
                self.faces.append((a, b, b + sides, a + sides))


class Cel:
    def __init__(self):
        self.layers = [Layer() for _ in LAYERS]

    def mark(self, path, width, opacity, core_shift=(0.008, 0.012), broad=1.28, count=27):
        for i, (size, power) in enumerate(((broad, 0.70), (0.94, 0.97), (0.32, 0.98), (2.8, 0.48))):
            dx, dy = core_shift if i == 2 else (0.0, 0.0)
            self.layers[i].ribbon(lambda t: (path(t)[0] + dx, path(t)[1] + dy),
                                  lambda t: width(t) * size, opacity * power, i == 3, count)

    def arc(self, x, y, a, span, radius, thickness, opacity, phase, oval=0.86, count=24):
        def path(t):
            theta = a + t * span
            r = radius * (1 + 0.102 * sin(theta * 3.1 + phase) + 0.026 * cos(theta * 11 - phase * 2))
            return x + cos(theta) * r, y + sin(theta) * r * oval
        self.mark(path, lambda t: thickness * taper(t, 0.86, 0.67) * (0.87 + 0.13 * cos(17 * t + phase)),
                  opacity, count=count)

    def ray(self, x, y, angle, length, width, opacity, curl=0, count=12):
        u, v = cos(angle), sin(angle)
        self.mark(lambda t: (x + u * t * length - v * curl * sin(pi * t), y + v * t * length + u * curl * sin(pi * t)),
                  lambda t: width * taper(t, 0.74, 1.29), opacity, count=count)

    def sparkle(self, x, y, angle, size, opacity):
        for j, radial in enumerate((1.0, 0.49, 0.62, 0.38)):
            a = angle + pi * j / 2
            self.ray(x - 0.041 * size * cos(a), y - 0.041 * size * sin(a), a, size * radial,
                     size * (0.16 if j == 0 else 0.11), opacity, 0.014 * sin(j), 7)
        for i, (scale, opacity_factor) in enumerate(((0.15, 0.77), (0.111, 1), (0.092, 1), (0.46, 0.50))):
            self.layers[i].disc(x, y, size * scale, size * scale, angle, opacity * opacity_factor, i, i < 2)

    def cloud(self, x, y, rx, ry, angle, opacity, phase):
        for i, (scale, power) in enumerate(((1.14, 0.53), (0.9, 0.73), (0.58, 0.64), (1.53, 0.39))):
            dx = -0.17 * rx if i == 2 else 0
            dy = 0.17 * ry if i == 2 else 0
            self.layers[i].disc(x + dx, y + dy, rx * scale, ry * scale, angle, opacity * power, phase, False)


def wisp(t, cel):
    for i in range(5):
        age = (t + i * 0.213) % 1
        p = (i - 2) * 0.20
        phase = tau * t + i * 1.72
        reach = (0.60 + 0.57 * age) * (1 - abs(i - 2) * 0.12)
        x = p * 0.56
        bottom = -0.60 + 0.27 * age
        power = envelope(age, 0.18, 0.61)
        def path(u):
            return x + (p * 0.73 + 0.18 * sin(phase + u * 4.94)) * u + 0.10 * u * u, bottom + reach * u
        cel.mark(path, lambda u: (0.166 - abs(p) * 0.076) * taper(u, 0.42, 1.02)
                 * (1 + 0.16 * sin(19 * u + phase) + 0.056 * sin(49 * u + i)),
                 power, (0.026 + p * 0.02, -0.037), count=32)
        if age > 0.55:
            tip_x, tip_y = path(0.9)
            cel.ray(tip_x, tip_y + 0.02, 1.13 + p, 0.105 + 0.13 * (age - 0.55),
                    0.016, envelope((age - 0.55) / 0.45, 0.32, 0.55) * 0.74, 0.035)


def sparkle(t, cel):
    for i in range(13):
        angle = i * 2.39996 + sin(i * 1.7) * 0.23
        age = max(0, t - (i % 4) * 0.022)
        radius = (0.12 + 0.67 * (1 - (1 - age) ** 2.3)) * (0.58 + 0.42 * sin(i * 8.17) ** 2)
        x, y = cos(angle) * radius, sin(angle) * radius * 0.91
        power = envelope(age, 0.11 + 0.025 * (i % 3), 0.59) * ease((1 - t) / 0.19)
        length = (0.15 + 0.15 * sin(i * 3) ** 2) * (1 - 0.78 * age)
        cel.ray(x, y, angle + pi, length, 0.046 * (1 - 0.71 * age), power, sin(i) * 0.039)
        if i % 3 != 1:
            cel.sparkle(x, y, angle + 0.16, 0.049 + 0.091 * power, power)
    flash = envelope(t, 0.115, 0.15) * (1 - t) ** 2.0
    cel.sparkle(-0.011, 0.022, 0.99, flash * 0.76, flash)


def spiral(t, cel):
    for i in range(3):
        age = (t + i * 0.333) % 1
        phase = t * tau + i * 2.1
        power = envelope(age, 0.28, 0.61)
        def path(u):
            theta = phase + u * (3.86 + i * 0.37)
            r = (0.15 + 0.65 * u) * (0.70 + 0.26 * age) * (1 + 0.092 * sin(theta * 2.2 + i))
            return -0.04 + r * cos(theta), 0.022 + r * sin(theta) * 0.86
        cel.mark(path, lambda u: taper(u, 1.56, 0.58) * (0.138 - 0.022 * i) * (0.83 + 0.17 * sin(19.3 * u + age * 4)),
                 power, (-0.014, 0.009), count=42)
        cel.arc(-0.032, 0.03, phase + 3.24, 0.95, 0.56 + 0.17 * age, 0.035,
                power * 0.79, phase)


def orb(t, cel):
    p = t * tau
    x, y = -0.031 + 0.064 * cos(p), 0.014 * sin(p)
    r = 0.44 + 0.074 * cos(p - 0.65)
    cel.cloud(x, y, r, r * 0.88, -p, 1.12, p)
    cel.cloud(x - 0.083, y + 0.028, r * 0.72, r * 0.61, 0.2 + p, 0.70, p)
    cel.layers[3].disc(x, y, r * 1.62, r * 1.49, -p, 0.41, p)
    for i in range(3):
        age = (t + i / 3) % 1
        cel.arc(x, y, p + i * 2.07, 1.4 + i * 0.25, r * (1.03 + age * 0.18), 0.035,
                0.74 * envelope(age, 0.34, 0.58), p + i, 0.85)


def shockwave(t, cel):
    r = 0.084 + 0.70 * (1 - (1 - t) ** 1.72)
    life = envelope(t, 0.16, 0.58)
    for i in range(6):
        angle = i * tau / 6 + 0.11 * sin(i * 2) + t * 0.44
        width = 0.014 + (1 - t) ** 1.62 * (0.073 + 0.012 * sin(i))
        cel.arc(0.064 * t - 0.031, -0.026, angle, 1.67 - 1.03 * t,
                r * (0.97 + (i % 2) * 0.072), width, life, t * 3.6, 0.81)
        if i % 2 == 0:
            cel.ray(r * cos(angle), r * sin(angle) * 0.83, angle + 0.69,
                    0.13 + 0.04 * sin(i), width * 0.55, life * 0.6, -0.052)


def crackle(t, cel):
    for i in range(7):
        age = (t * (2 if i % 2 else 1) + i * 0.237) % 1
        phase = i * tau / 7 + 0.24 * sin(t * tau + i)
        visible = envelope(age, 0.20, 0.46)
        def path(u):
            angle = phase + u * (0.58 + age * 0.55)
            j = u * 10
            k = int(j)
            grain = sin(k * 2.39 + i + age * tau) * (1 - j % 1) + sin((k + 1) * 2.39 + i + age * tau) * (j % 1)
            r = 0.58 + 0.096 * sin(3.6 * angle + i * 1.4) + grain * (0.033 + age * 0.064)
            return r * cos(angle), r * sin(angle) * 1.05
        cel.mark(path, lambda u: taper(u, 0.68, 0.93) * (0.027 + 0.011 * cos(u * 23 + i)),
                 visible, count=34)
        for u in (0.25, 0.59):
            x, y = path(u)
            cel.ray(x, y, phase + u * 0.95 + (0.85 if u < 0.5 else -0.39), 0.16 - age * 0.056,
                    0.019, visible * 0.75, 0.023)


def rune(t, cel):
    p = t * tau
    glyph = [(-0.34, -0.55), (-0.35, 0.09), (0.14, 0.58), (0.43, 0.30),
             (0.028, -0.06), (0.19, -0.49), (0.41, -0.30)]
    fork = [(-0.49, 0.39), (-0.27, 0.26), (-0.06, -0.085), (-0.37, -0.34)]
    for j, poly in enumerate((glyph, fork)):
        for i, ((x, y), (u, v)) in enumerate(zip(poly, poly[1:])):
            x += y * (0.17 + 0.094 * sin(p))
            u += v * (0.17 + 0.094 * sin(p))
            shine = 0.64 + 0.36 * cos(p - 0.89 * i + 1.3 * j)
            angle, distance = atan2(v - y, u - x), hypot(u - x, v - y)
            cel.ray(x, y, angle, distance * 1.04, 0.055 - 0.013 * j, 0.58 + 0.42 * shine, 0.018 * sin(p + i), 16)
    for i in range(5):
        age = (t + i * 0.2) % 1
        cel.arc(-0.025, 0.012, i * 1.29 + age * 0.48, 0.72, 0.69,
                0.031, envelope(age, 0.30, 0.51) * 0.89, p, 0.94)
    cel.sparkle(0.04, -0.035, 1.32, 0.09 + 0.091 * cos(p * 0.5) ** 2, 0.9)


def petal(t, cel):
    p = t * tau
    breadth = 0.14 + 0.134 * (0.5 + 0.5 * cos(p + 0.29))
    def path(u):
        return (u - 0.32) * (0.26 + 0.17 * cos(p)) + 0.086 * sin(pi * u + p), -0.51 + u * 1.06
    cel.mark(path, lambda u: breadth * taper(u, 1.23, 0.58) * (1 - 0.31 * exp(-((u - 0.88) / 0.15) ** 2)),
             0.96, (breadth * 0.22, 0.026), count=35)
    for n in (0.38, 0.55, 0.69):
        x, y = path(n)
        cel.layers[2].ribbon(lambda u: (x + u * breadth * 0.55 + 0.032 * sin(pi * u),
                                            y + u * 0.109 + 0.035 * sin(pi * u)),
                             lambda u: 0.013 * taper(u, 0.44, 0.67), 0.75 + 0.2 * cos(p + n), False, 15)


def star(t, cel):
    p = t * tau
    radius = 0.27 + 0.41 * (0.5 + 0.5 * cos(p)) ** 1.15
    cel.sparkle(-0.029, 0.013, 1.31 + 0.19 * sin(p), radius, 0.91)
    for i in range(3):
        age = (t + i / 3) % 1
        a = i * 2.38
        distance = 0.26 + 0.37 * age
        life = envelope(age, 0.28, 0.53)
        cel.sparkle(distance * cos(a), distance * sin(a), a + 0.69, 0.041 + 0.15 * life, life)


def smoke(t, cel):
    for i in range(9):
        phase = i * 2.39996
        age = max(0, t - i * 0.027)
        p = 1 - (1 - age) ** 1.76
        strength = envelope(age, 0.30, 0.62) * ease((1 - t) / 0.16)
        reach = (0.09 + p * 0.56) * (0.63 + 0.37 * sin(i * 2.4) ** 2)
        x = -0.062 + reach * cos(phase + p * 1.28)
        y = -0.39 + p * 0.67 + reach * sin(phase + p * 1.28) * 0.69
        radius = (0.133 + 0.061 * cos(i * 7.3) ** 2) * (0.69 + 1.28 * p)
        cel.cloud(x, y, radius, radius * (0.65 + 0.4 * sin(i) ** 2),
                  phase + p * 2, strength, t * 7 + i)
        if i % 3 == 0:
            cel.arc(x, y, phase + t * 2.9, 1.87, radius * 0.85, radius * 0.21, strength * 0.24, tau * age)


EFFECTS = (
    ("wisp", wisp, True), ("sparkle", sparkle, False), ("spiral", spiral, True),
    ("orb", orb, True), ("shockwave", shockwave, False), ("crackle", crackle, True),
    ("rune", rune, True), ("petal", petal, True), ("star", star, True), ("smoke", smoke, False),
)


def matte_material():
    mat = bpy.data.materials.new("White light | authored opacity")
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()
    output = nodes.new("ShaderNodeOutputMaterial")
    attr = nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Matte"
    emission = nodes.new("ShaderNodeEmission")
    emission.inputs["Color"].default_value = (1, 1, 1, 1)
    transparent = nodes.new("ShaderNodeBsdfTransparent")
    shader = nodes.new("ShaderNodeMixShader")
    links.new(attr.outputs["Alpha"], shader.inputs[0])
    links.new(transparent.outputs[0], shader.inputs[1])
    links.new(emission.outputs[0], shader.inputs[2])
    links.new(shader.outputs[0], output.inputs["Surface"])
    return mat


def model(name, drawing, mat):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(drawing.vertices, [], drawing.faces)
    mesh.materials.append(mat)
    alpha = mesh.color_attributes.new(name="Matte", type="FLOAT_COLOR", domain="POINT")
    alpha.data.foreach_set("color", [component for value in drawing.opacity for component in (1, 1, 1, min(value, 1))])
    mesh.update()
    return mesh


def stage(scene, size=2, resolution=256):
    camera = bpy.data.objects.new("Orthographic sprite camera", bpy.data.cameras.new("Sprite lens"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = size
    camera.location.z = 14
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.world = bpy.data.worlds.new("Matte backdrop")
    scene.world.use_nodes = True
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 5
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.seed = 711
    scene.cycles.transparent_max_bounces = 32
    scene.render.resolution_x = scene.render.resolution_y = resolution
    scene.render.resolution_percentage = 100
    scene.render.dither_intensity = 0
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.image_settings.color_depth = "8"
    scene.view_settings.view_transform = "Raw"
    scene.render.fps = 25
    scene.frame_start, scene.frame_end = 1, 16
    return next(node for node in scene.world.node_tree.nodes if node.type == "BACKGROUND")


def keep_animation(scene, name, frames):
    stage(scene)
    scene.name = name
    collections = []
    for layer in LAYERS:
        collection = bpy.data.collections.new(f"{name} | {layer}")
        scene.collection.children.link(collection)
        collections.append(collection)
    for i, cel in enumerate(frames, 1):
        for j, mesh in enumerate(cel):
            if not mesh.polygons:
                continue
            sprite = bpy.data.objects.new(f"{name} {LAYERS[j]} pose {i:02}", mesh)
            collections[j].objects.link(sprite)
            sprite.location.z = 0.04 * j
            for frame, hidden in ((max(0, i - 1), True), (i, False), (i + 1, True)):
                sprite.scale = (0, 0, 0) if hidden else (1, 1, 1)
                sprite.keyframe_insert("scale", frame=frame)
    scene.frame_set(5 if name in ("sparkle", "shockwave", "smoke") else 1)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.region_3d.view_perspective = "CAMERA"


def capture(name, frames):
    scene = bpy.data.scenes.new(f"Matte capture {name}")
    background = stage(scene, 16, ATLAS)
    for i, cel in enumerate(frames):
        for j, mesh in enumerate(cel):
            if not mesh.polygons:
                continue
            item = bpy.data.objects.new(f"{LAYERS[j]} pose {i + 1:02}", mesh)
            scene.collection.objects.link(item)
            item.location = (-7 + 2 * (i % 4 + (j % 2) * 4), 7 - 2 * (i // 4 + (j // 2) * 4), 0)
    paths = []
    for label, value in (("black", 0), ("white", 1)):
        background.inputs["Color"].default_value = (value, value, value, 1)
        background.inputs["Strength"].default_value = 1
        path = OUT / "captures" / f"{name}-{label}.png"
        scene.render.filepath = str(path)
        bpy.ops.render.render(scene=scene.name, write_still=True)
        paths.append(path)
    for item in list(scene.objects):
        bpy.data.objects.remove(item, do_unlink=True)
    bpy.data.scenes.remove(scene)
    return paths


def extract(name, paths):
    black, white = [np.asarray(Image.open(path).convert("L"), dtype=np.int16) for path in paths]
    assert np.median(black[:4, 4:-4]) <= 2 and np.median(white[:4, 4:-4]) >= 253, (
        "The black and white backdrop renders need a linear view transform"
    )
    alpha = np.uint8(np.clip(255 - (white - black), 0, 255))
    assert np.mean(abs(alpha.astype(np.int16) - black)) < 3.0, name
    alpha[black == 0] = 0
    border = np.linspace(0, 1, CELL)
    margins = np.clip(np.minimum(border, 1 - border) * CELL / 7 - 0.66, 0, 1)
    padding = np.outer(margins, margins)
    for layer, label in enumerate(LAYERS):
        x, y = (layer % 2) * CELL * 4, (layer // 2) * CELL * 4
        block = alpha[y:y + CELL * 4, x:x + CELL * 4].copy()
        for fy in range(0, CELL * 4, CELL):
            for fx in range(0, CELL * 4, CELL):
                cell = block[fy:fy + CELL, fx:fx + CELL]
                cell[:] = np.uint8(np.round(cell * padding))
                cell[:4, :] = cell[-4:, :] = 0
                cell[:, :4] = cell[:, -4:] = 0
        output = Image.new("RGBA", (CELL * 4, CELL * 4), (255, 255, 255, 0))
        output.putalpha(Image.fromarray(block))
        output.save(OUT / "candidates" / f"{name}_{label}.png", optimize=True)
    print(f"Recovered {name}: 16 black/white pairs in each of 4 layers", flush=True)


def run(only, save_source, source_only):
    for directory in (OUT / "captures", OUT / "candidates", PREVIEW):
        directory.mkdir(parents=True, exist_ok=True)
    current = bpy.context.scene
    for obj in list(current.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    mat = matte_material()
    for name, draw, looping in EFFECTS:
        if only and name not in only:
            continue
        drawings = []
        for frame in range(16):
            cel = Cel()
            draw(frame / (16 if looping else 15), cel)
            drawings.append(cel)
        extent = max(max(abs(x), abs(y)) for cel in drawings for layer in cel.layers for x, y, _ in layer.vertices)
        fit = min(1, 0.95 / extent)
        frames = []
        for frame, cel in enumerate(drawings):
            if fit < 1:
                for layer in cel.layers:
                    layer.vertices = [(x * fit, y * fit, z) for x, y, z in layer.vertices]
            frames.append([model(f"{name}_{label}_{frame:02}", layer, mat) for label, layer in zip(LAYERS, cel.layers)])
        scene = current if current.name == "Scene" else bpy.data.scenes.new(name)
        keep_animation(scene, name, frames)
        if not source_only:
            extract(name, capture(name, frames))
    if save_source:
        path = ROOT / "assets/models/vfx/flipbook-library.blend"
        path.parent.mkdir(parents=True, exist_ok=True)
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(path))


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--only", nargs="+")
    cli.add_argument("--save-source", action="store_true")
    cli.add_argument("--source-only", action="store_true")
    options = cli.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    run(options.only, options.save_source or options.source_only, options.source_only)
