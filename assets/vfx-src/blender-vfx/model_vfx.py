"""Build, light, and export Roblox VFX meshes from Blender 5.2."""

import argparse
from math import cos, pi, sin, tau
from pathlib import Path
import sys

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[3]
PREVIEWS = ROOT / "build/screenshots/phase11/blender/agent5"
ART = ROOT / "assets/models/vfx"
DATA = ROOT / "src/shared/Mesh/Data/vfx"
QUANTUM = 0.002
WHITE = (255, 255, 255)


def rgb(hex_color):
    return tuple(bytes.fromhex(hex_color))


def tint(a, b, p):
    return tuple(round(x + (y - x) * p) for x, y in zip(a, b))


def frame_steps(count):
    return (i / count for i in range(count + 1))


def polar(r, theta, z=0):
    return (r * cos(theta), r * sin(theta), z)


def taper(t, start=0.48, end=0.88):
    return 0.014 + 2.55 * t ** start * (1 - t) ** end


class Shape:
    def __init__(self):
        self.vertices = []
        self.faces = []
        self.colors = []

    def add(self, vertices, faces, color):
        offset = len(self.vertices)
        self.vertices.extend(tuple(v) for v in vertices)
        for i, triangle in enumerate(faces):
            self.faces.append(tuple(v + offset for v in triangle))
            self.colors.append(color(i) if callable(color) else color)

    def sweep(self, path, width, color, depth=0.0, count=36, sides=5, guide=(0, 0, 1)):
        positions = [Vector(path(t)) for t in frame_steps(count)]
        vertices, faces = [], []
        for i, point in enumerate(positions):
            tangent = (positions[min(count, i + 1)] - positions[max(0, i - 1)]).normalized()
            cross = tangent.cross(Vector(guide))
            if cross.length_squared < 0.0001:
                cross = tangent.cross(Vector((0, 1, 0)))
            cross.normalize()
            up = cross.cross(tangent).normalized()
            radius = width(i / count)
            if depth:
                for j in range(sides):
                    a = j * tau / sides
                    vertices.append(point + radius * (cos(a) * cross + sin(a) * up * depth))
            else:
                edges = (up, -up) if guide == (0, 0, 1) else (cross, -cross)
                vertices.extend(point + radius * direction for direction in edges)
        sides = sides if depth else 2
        for i in range(count):
            for j in range(sides if depth else 1):
                upper = i * sides + j
                next_j = i * sides + (j + 1) % sides
                faces.extend([(upper, upper + sides, next_j), (next_j, upper + sides, next_j + sides)])
        self.add(vertices, faces, color)

    def arc(self, radius, start, extent, z, width, color, phase=0, count=22):
        self.sweep(lambda t: polar(radius + 0.11 * sin(8.7 * t + phase), start + extent * t,
                                    z + 0.11 * sin(t * tau + phase)),
                   lambda t: width * taper(t), color, depth=0.53, count=count, sides=3)

    def gem(self, center, radius, length, lean, color, sides=6):
        x, y, z = center
        vertices = []
        for height, factor in ((-0.45, 0.18), (-0.22, 0.84), (0.14, 1)):
            for i in range(sides):
                a = i * tau / sides
                vertices.append((x + lean[0] * height + factor * radius * cos(a),
                                 y + lean[1] * height + factor * radius * sin(a),
                                 z + length * height))
        vertices.extend([(x + lean[0] * 0.52, y + lean[1] * 0.52, z + length * 0.52),
                         (x - lean[0] * 0.57, y - lean[1] * 0.57, z - length * 0.57)])
        faces = []
        for i in range(sides):
            j = (i + 1) % sides
            faces += [(3 * sides + 1, j, i), (i, j, i + sides), (j, j + sides, i + sides),
                      (i + sides, j + sides, i + 2 * sides), (j + sides, j + 2 * sides, i + 2 * sides),
                      (i + 2 * sides, j + 2 * sides, 3 * sides)]
        self.add(vertices, faces, lambda i: tint(color, WHITE, (0.05 + (i // 6) % 4 * 0.09))
                 if i % 3 else tint(color, (36, 28, 71), 0.30))


def demon():
    shape = Shape()
    shades = (rgb("ad1541"), rgb("ff2847"), rgb("ff734b"), rgb("6e1435"))
    for i in range(5):
        a = i * tau / 5.0
        shape.arc(2.65 + i * 0.046, a, 1.72, 0.0, 0.17, shades[i % 3], i)
        shape.arc(2.38, a - 0.12, 1.23, -0.28, 0.095, shades[3], -i, 14)
    for sign in (-1, 1):
        for j in range(2):
            y = -0.08 + j * 0.53
            shape.sweep(lambda t: (sign * (2.09 + 1.05 * sin(t * 2.38)), y - 0.62 * t ** 2,
                                   0.02 + (2.21 if j == 0 else 1.33) * t),
                        lambda t: (0.067 + 0.36 * sin(pi * t ** 0.46)) * (1 - t) ** 0.57 + 0.004,
                        lambda i: tint(shades[1], shades[2], min(1, i / 100) * 0.79), 0.73, 18, 3)
    return shape


def celestial():
    shape = Shape()
    shades = tuple(map(rgb, ("7868ed", "ab6fe8", "4a80ea", "f1b8f5")))
    for i in range(6):
        start = i * 0.96
        shape.sweep(lambda t: polar(2.06 + 0.65 * t + 0.15 * sin(13 * t + i), start + 4.27 * t,
                                    sin(t * 5 + i) * 0.28),
                    lambda t: 0.22 * taper(t, 1.1, 0.42), shades[i % 4], 0.45, 32, 3)
    for i in range(12):
        a = i * 2.4
        shape.gem(polar(3.22 + 0.16 * sin(i), a, 0.35 * sin(i * 1.7)),
                  0.05, 0.26, (0.09, -0.075), shades[3], 4)
    return shape


def planet():
    shape = Shape()
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.56)
    ball = bpy.context.object
    colors = tuple(map(rgb, ("485ae3", "6b84f8", "9793ef", "eeb8ff", "5744b6")))
    shape.add([v.co for v in ball.data.vertices], [tuple(f.vertices) for f in ball.data.polygons],
              lambda i: colors[round((ball.data.polygons[i].center.z + 0.56) * 4) % len(colors)])
    bpy.data.objects.remove(ball, do_unlink=True)
    for i in range(3):
        shape.sweep(lambda t: polar(0.79 + 0.012 * sin(7 * t), i * tau / 3 + 2.36 * t, 0.06),
                    lambda t: 0.06 * taper(t), rgb("a6cfff"), 0.31, 22, 4)
    return shape


def abyssal():
    disk, core = Shape(), Shape()
    shades = tuple(map(rgb, ("4b227a", "8f3cfe", "c78dff", "6b87ff", "d8bbff")))
    for i in range(6):
        a = tau * i / 6
        disk.sweep(lambda t: polar(0.59 + 1.75 * t, a + 5.0 * t, sin(4.2 * t + i) * 0.10),
                   lambda t: (0.27 + 0.04 * sin(i)) * taper(t, 0.43, 1.31),
                   shades[i % len(shades)], 0.36, 29, 3)
    for i in range(2):
        disk.arc(1.37 + i * 0.15, pi * i, 4.6, -0.12, 0.07, shades[-1], i)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.75)
    ball = bpy.context.object
    core.add([v.co for v in ball.data.vertices], [tuple(f.vertices) for f in ball.data.polygons],
             lambda i: (11, 6, 23) if i % 5 else (20, 10, 38))
    bpy.data.objects.remove(ball, do_unlink=True)
    return disk, core


def prism():
    shape = Shape()
    shape.gem((0, 0, 2.64), 0.67, 5.25, (0.38, 0.25), rgb("d5eaff"), 7)
    hues = tuple(map(rgb, ("ff6d84", "ffe176", "6cffe0", "82a6ff", "cc77ff")))
    for i, color in enumerate(hues):
        a = i * tau / len(hues)
        x, y, _ = polar(1.05 + 0.16 * sin(i * 5.1), a)
        shape.gem((x, y, 1.55 + 0.37 * sin(i * 2.1)), 0.36, 2.68 + 0.31 * i, (x * 0.84, y * 0.84), color)
        shape.arc(1.94 + 0.14 * sin(i), a, 1.08, 0.32 + 0.22 * i, 0.085, color, i, 20)
    return shape


def solar():
    shape = Shape()
    palette = tuple(map(rgb, ("ff922a", "ffba43", "ffe683", "fff2b7")))
    for i in range(9):
        a = i * tau / 9 + 0.18 * sin(i)
        height = 1.48 + 0.74 * (0.5 + 0.5 * cos(i * 2.3))
        shape.sweep(lambda t: polar(2.48 + 0.78 * sin(t * pi * 0.8), a + t * 1.12,
                                    t * height + sin(pi * t) * 0.18),
                    lambda t: 0.27 * taper(t, 0.44, 1.34), palette[i % 3], 0.33, 16, 3)
        shape.sweep(lambda t: polar(2.37 + 0.74 * sin(t * 2.3), a + t * 1.02, 0.08 + t * height * 0.76),
                    lambda t: 0.107 * taper(t, 0.45, 1.46), palette[3], 0.35, 13, 3)
    return shape


def runes():
    shape = Shape()
    shades = tuple(map(rgb, ("597bff", "8da7fc", "421e82", "ccf6ff")))
    for i in range(3):
        for start in (0, pi):
            shape.sweep(lambda t: polar(1.65 + i * 0.29, start + pi * t, i * 0.014),
                        lambda _: 0.039 if i == 1 else 0.027, shades[i], 0.0, 28, guide=(0, 0, -1))
    glyphs = [[(-0.11, -0.17), (-0.11, 0.16), (0.10, 0.06), (-0.10, -0.05), (0.09, -0.18)],
              [(0, -0.18), (-0.11, -0.03), (0.015, 0.16), (0.11, -0.03), (0, -0.18), (0, 0.02)]]
    for j in range(15):
        a = j * tau / 15
        x, y, _ = polar(1.93, a)
        shape.gem((x, y, 0.027), 0.074, 0.079, (0, 0), shades[2], 4)
        glyph = glyphs[j % 2]
        for first, last in zip(glyph, glyph[1:]):
            shape.sweep(lambda t: polar(1.93 + first[1] + (last[1] - first[1]) * t,
                                        a + first[0] + (last[0] - first[0]) * t, 0.047),
                        lambda t: 0.021 * taper(t, 0.15, 0.2), shades[3], 0.0, 4, guide=(0, 0, -1))
    return shape


def veil():
    shape = Shape()
    shades = tuple(map(rgb, ("566d9f", "748fbe", "92a9d1", "a8c6e7")))
    for i in range(4):
        shape.sweep(lambda t: polar(2.05 + sin(t * 4.8 + i) * 0.44 + 0.39 * t, i * 1.49 + 4.1 * t,
                                    -0.17 + 0.62 * t + sin(t * 7 + i) * 0.31),
                    lambda t: 0.41 * taper(t, 1.13, 0.72),
                    lambda f: tint(shades[i], shades[-1], 0.22 * sin(f * 0.04) + 0.24), 0.13, 33, 3)
    return shape


def spiral():
    shape = Shape()
    shape.sweep(lambda t: polar(1.08 - 0.25 * t, -tau * 0.77 * t, t - 0.5),
                lambda t: 0.031 * taper(t, 0.68, 0.94), WHITE, 0.66, 36, 3)
    shape.sweep(lambda t: polar(1.095 - 0.25 * t, -tau * 0.77 * t, t - 0.518),
                lambda t: 0.012 * taper(t, 1, 0.7), (152, 172, 219), 0.43, 31, 3)
    return shape


def shockwave():
    shape = Shape()
    for i in range(6):
        a = i * tau / 6 + sin(i * 8.1) * 0.17
        shape.sweep(lambda t: polar(0.88 + 0.056 * sin(t * 12.0 + i), a + (1.2 + 0.11 * i % 3) * t, 0.028 * sin(pi * t)),
                    lambda t: 0.052 * taper(t, 0.73, 1.4), WHITE, 0.38, 22, 4)
        if i % 2:
            shape.sweep(lambda t: polar(0.97 + 0.19 * t, a + 0.34 * t),
                        lambda t: 0.028 * taper(t), (202, 219, 255), 0.39, 14, 4)
    return shape


def shard():
    shape = Shape()
    shape.gem((0, 0, 0), 0.19, 1.13, (0.22, -0.12), WHITE, 5)
    return shape


def to_object(name, geometry, material):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(geometry.vertices, [], geometry.faces)
    mesh.update()
    attr = mesh.color_attributes.new(name="Tint", type="BYTE_COLOR", domain="CORNER")
    mesh.materials.append(material)
    for face, color in zip(mesh.polygons, geometry.colors, strict=True):
        encoded = tuple(channel / 255 for channel in color) + (1,)
        for i in face.loop_indices:
            attr.data[i].color_srgb = encoded
    item = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(item)
    return item


def material(name, energy, opacity=1):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    graph = mat.node_tree
    color = graph.nodes.new("ShaderNodeVertexColor")
    color.layer_name = "Tint"
    shader = next(n for n in graph.nodes if n.type == "BSDF_PRINCIPLED")
    graph.links.new(color.outputs["Color"], shader.inputs["Base Color"])
    graph.links.new(color.outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = energy
    shader.inputs["Roughness"].default_value = 0.43
    if opacity < 1:
        output = next(n for n in graph.nodes if n.type == "OUTPUT_MATERIAL")
        transparent = graph.nodes.new("ShaderNodeBsdfTransparent")
        mix = graph.nodes.new("ShaderNodeMixShader")
        mix.inputs[0].default_value = opacity
        graph.links.new(transparent.outputs[0], mix.inputs[1])
        graph.links.new(shader.outputs[0], mix.inputs[2])
        graph.links.new(mix.outputs[0], output.inputs["Surface"])
    return mat


def pack(path, item, source="assets/vfx-src/blender-vfx/model_vfx.py", emissive=None):
    mesh = item.data
    mesh.calc_loop_triangles()
    colors, indices, face_colors, vertices = [], [], [], []
    palette, vertex_ids = {}, {}
    for tri in mesh.loop_triangles:
        verts = [tuple(round(axis / QUANTUM) for axis in (v.x, v.z, -v.y))
                 for v in (mesh.vertices[j].co for j in tri.vertices)]
        a, b, c = map(Vector, verts)
        if (b - a).cross(c - a).length_squared <= 1e-7:
            continue
        for vertex in verts:
            if vertex not in vertex_ids:
                vertex_ids[vertex] = len(vertex_ids) + 1
                vertices.extend(vertex)
            indices.append(vertex_ids[vertex])
        r, g, b = [round(channel * 255) for channel in mesh.color_attributes["Tint"].data[tri.loops[0]].color_srgb[:3]]
        value = 65536 * r + 256 * g + b
        if value not in palette:
            colors.append(value)
            palette[value] = len(colors)
        face_colors.append(palette[value])
    assert 0 < len(face_colors) <= 1950, (item.name, len(face_colors))
    if emissive is None:
        emissive = item.name != "abyssal_core"
    lines = ["--!strict", f"-- Generated by {source}",
             "-- stylua: ignore", "return {", f"\tversion = 1, quantum = {QUANTUM},",
             f"\tcollidable = false, emissive = {str(emissive).lower()},"]
    for key, values in zip(("vertices", "indices", "colors", "faceColors"),
                           (vertices, indices, colors, face_colors), strict=True):
        lines.append(f"\t{key} = {{")
        for i in range(0, len(values), 24):
            lines.append("\t\t" + ", ".join(map(str, values[i:i + 24])) + ",")
        lines.append("\t},")
    path.write_text("\n".join(lines + ["}", ""]), encoding="ascii", newline="\n")
    return len(face_colors)


def mount_gallery(objects):
    layout = [
        ("demon", -10, 7.6, 0), ("celestial", -3.35, 7.6, 0), ("celestial_planet", -3.2, 7.35, 1.52),
        ("abyssal_disk", 3.3, 7.6, 0), ("abyssal_core", 3.3, 7.6, 0), ("prism", 10, 7.6, -1.0),
        ("solar", -9.7, -0.12, 0), ("arcanist", -3.35, -0.12, 0), ("wanderer", 3.35, -0.12, 0),
        ("tree_ribbon", 9.8, -0.12, 0), ("shockwave", -3.3, -7.9, 0), ("burst_shard", 3.48, -7.9, 0),
    ]
    for key, x, y, z in layout:
        item = objects[key]
        item.location = (x, y, z)
        if key == "tree_ribbon":
            item.scale = (1.8, 1.8, 4.55)
        elif key == "shockwave":
            item.scale = (2.0, 2.0, 1)
        elif key == "burst_shard":
            item.scale = (2.4, 2.4, 2.4)
        elif key == "abyssal_disk":
            item.rotation_euler.y = 0.36


def previews(objects):
    scene = bpy.context.scene
    scene.world.use_nodes = True
    background = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    background.inputs["Color"].default_value = (0.018, 0.029, 0.057, 1)
    background.inputs["Strength"].default_value = 0.48
    camera = bpy.data.objects.new("VFX review", bpy.data.cameras.new("VFX review"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.data.type, camera.data.ortho_scale = "ORTHO", 27.8
    # The camera is overhead enough to read each ring and low enough to show silhouettes.
    target = Vector((0, 0, 1.0))
    camera.location = target + Vector((0, -19, 26))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    for name, vector, color, energy in (("Twilight key", (-4, -6, 12), (0.74, 0.82, 1), 2.1),
                                         ("Violet rim", (4, 6, 7), (0.87, 0.49, 1), 1.6)):
        data = bpy.data.lights.new(name, "SUN")
        data.color, data.energy, data.angle = color, energy, 0.11
        light = bpy.data.objects.new(name, data)
        light.rotation_euler = (-Vector(vector)).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(light)
    mount_gallery(objects)
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 10
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "AgX"
    scene.render.image_settings.file_format = "PNG"
    scene.render.resolution_x, scene.render.resolution_y = 1600, 1150
    scene.render.filepath = str(PREVIEWS / "mesh-gallery.png")
    bpy.ops.render.render(write_still=True)
    camera.location = target + Vector((0, -25, 19))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(PREVIEWS / "mesh-gallery-angle.png")
    bpy.ops.render.render(write_still=True)
    for item in objects.values():
        item.location = (0, 0, 0)
        item.rotation_euler = (0, 0, 0)
        item.scale = (1, 1, 1)


def run(publish):
    for item in list(bpy.context.scene.objects):
        bpy.data.objects.remove(item, do_unlink=True)
    PREVIEWS.mkdir(parents=True, exist_ok=True)
    disk, core = abyssal()
    meshes = dict(demon=demon(), celestial=celestial(), celestial_planet=planet(), abyssal_disk=disk,
                  abyssal_core=core, prism=prism(), solar=solar(), arcanist=runes(), wanderer=veil(),
                  tree_ribbon=spiral(), shockwave=shockwave(), burst_shard=shard())
    stars = material("Light in solid facets", 0.69)
    materials = {"abyssal_core": material("Abyssal core", 0),
                 "wanderer": material("Diffuse pale vapor", 0.31, 0.55),
                 "celestial": material("Translucent nebula", 0.60, 0.70)}
    objects = {name: to_object(name, shape, materials.get(name, stars)) for name, shape in meshes.items()}
    previews(objects)
    if not publish:
        return
    ART.mkdir(parents=True, exist_ok=True)
    DATA.mkdir(parents=True, exist_ok=True)
    bpy.context.view_layer.update()
    total = 0
    for name, item in objects.items():
        total += pack(DATA / f"{name}.luau", item)
        for other in bpy.context.selected_objects:
            other.select_set(False)
        item.select_set(True)
        bpy.context.view_layer.objects.active = item
        bpy.ops.export_scene.fbx(filepath=str(ART / f"{name}.fbx"), use_selection=True,
                                 object_types={"MESH"}, axis_forward="-Z", axis_up="Y", colors_type="SRGB")
    # Reassemble the review composition in the native file, with one FBX per origin-centered piece.
    mount_gallery(objects)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(ART / "vfx-library.blend"))
    print(f"Baked {len(objects)} local VFX meshes, {total} nondegenerate triangles")


if __name__ == "__main__":
    options = argparse.ArgumentParser()
    options.add_argument("--publish", action="store_true")
    run(options.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []).publish)
