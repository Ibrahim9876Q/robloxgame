"""Shared Blender modeling, preview and quantized Roblox export tools."""

import math
from pathlib import Path

import bpy
from mathutils import Vector

TAU = math.tau
ROOT = Path(__file__).resolve().parents[3]
PREVIEWS = ROOT / "build/screenshots/phase11/blender/agent3"
QUANTUM = 0.0125


def rgb(hex_code):
    return tuple(int(hex_code[i:i+2], 16) for i in (0, 2, 4))


def blend(a, b, t):
    return tuple(round(x + (y - x) * min(max(t, 0), 1)) for x, y in zip(a, b))


def linear(value):
    value /= 255
    return value / 12.92 if value < 0.04045 else ((value + 0.055) / 1.055) ** 2.4


class Sculpt:
    def __init__(self):
        self.vertices, self.faces, self.colors = [], [], []

    def vertex(self, point, color):
        self.vertices.append(tuple(point))
        self.colors.append(color)
        return len(self.vertices) - 1

    def triangle(self, a, b, c):
        self.faces.append((a, b, c))

    def quad(self, a, b, c, d):
        self.triangle(a, b, c)
        self.triangle(a, c, d)

    def rings(self, centers, widths, sides, color, phase=0, ridges=0, frame=None):
        """Sweep polygon collars around a curved axis, then close both ends."""
        centers = [Vector(point) for point in centers]
        start = len(self.vertices)
        for row, point in enumerate(centers):
            direction = centers[min(len(centers) - 1, row + 1)] - centers[max(0, row - 1)]
            along = direction.normalized()
            across = (frame or Vector((1, 0, 0))).copy()
            across -= across.dot(along) * along
            if across.length < 0.02:
                across = Vector((0, 1, 0)) - along.y * along
            across.normalize()
            other = along.cross(across)
            width = widths[row]
            rx, ry = (width, width) if isinstance(width, (float, int)) else width
            for column in range(sides):
                angle = phase + column * TAU / sides
                irregular = 1 + ridges * math.cos(column * TAU * 3 / sides + row * 0.44)
                vertex = point + irregular * (across * (rx * math.cos(angle)) + other * (ry * math.sin(angle)))
                self.vertex(vertex, color(row, column))
        for row in range(len(centers) - 1):
            for j in range(sides):
                a, b = start + row*sides + j, start + row*sides + (j+1) % sides
                self.quad(a, b, b+sides, a+sides)
        for j in range(1, sides - 1):
            end = start + (len(centers)-1) * sides
            self.triangle(start, start+j+1, start+j)
            self.triangle(end, end+j, end+j+1)

    def tube(self, points, widths, sides, dark, bright, phase=0, ridges=0):
        self.rings(points, widths, sides, lambda i, j: blend(
            dark, bright, 0.18 + 0.35 * i / (len(points)-1) + 0.36 * (0.5 + 0.5 * math.cos(j*2.7 + i*0.3))
        ), phase, ridges)

    def stone(self, height, radius, dark, light, point=(0, 0, 0), sides=8, squash=1):
        p = Vector(point)
        self.rings([p + Vector((0, 0, z * height)) for z in (0, 0.22, 0.78, 1)],
                   [(radius * f, radius * f * squash) for f in (0.78, 1, 0.97, 0.65)],
                   sides, lambda i, j: blend(dark, light, 0.14 * i + 0.27 * (0.5 + 0.5 * math.cos(j*2.2))),
                   math.pi/sides, 0.11)

    def gem(self, base, tip, radius, sides, dark, bright, squash=1, phase=0):
        a, b = Vector(base), Vector(tip)
        self.rings([a, a.lerp(b, 0.22), a.lerp(b, 0.73), b],
                   [(radius*f, radius*f*squash) for f in (0.08, 1, 0.73, 0.035)], sides,
                   lambda i, j: blend(dark, bright, (0.05, 0.42, 0.70, 1)[i] + 0.18 * math.cos(j*2.7)),
                   phase, 0.08)

    def orb(self, at, radii, dark, light, sides=10, lobes=0.12, direction=(0, 0, 1), compact=False):
        p, axis = Vector(at), Vector(direction).normalized()
        rx, ry, rz = radii
        shape = ((-1, .032, .04), (-.57, .72, .21), (-.02, 1, .42), (.55, .79, .75), (1, .032, 1)) if compact else (
            (-1, .032, .04), (-.70, .63, .16), (-.15, 1, .37), (.47, .88, .66), (.87, .5, .88), (1, .032, 1))
        self.rings([p + axis * (rz * n) for n, _, _ in shape],
                   [(rx*f, ry*f) for _, f, _ in shape], sides,
                   lambda i, j: blend(dark, light, shape[i][2] + 0.10 * math.sin(j * 2.3)),
                   lobes, lobes)

    def plate(self, poly, depth, dark, bright, y=0):
        """Bevel an XZ profile with a shallow front rim and inset facets."""
        x = sum(a for a, _ in poly)/len(poly)
        z = sum(b for _, b in poly)/len(poly)
        start = len(self.vertices)
        for inset, offset, tint in [(0.89, -0.5, 0.77), (1, -0.32, 0.95), (1, 0.32, 0.35), (0.89, 0.5, 0.22)]:
            for j, (a, b) in enumerate(poly):
                color = blend(dark, bright, tint * (0.72 + 0.26 * (j % 3)/2))
                self.vertex((x+(a-x)*inset, y+depth*offset, z+(b-z)*inset), color)
        n = len(poly)
        for row in range(3):
            for j in range(n):
                a, b = start + row*n + j, start + row*n + (j+1) % n
                self.quad(b, a, a+n, b+n)
        for j in range(1, n-1):
            self.triangle(start, start+j, start+j+1)
            self.triangle(start+3*n, start+3*n+j+1, start+3*n+j)

    def clone_into(self, source, offset=(0, 0, 0), scale=1, transform=None):
        start = len(self.vertices)
        for point, color in zip(source.vertices, source.colors):
            at = Vector(point) * scale
            self.vertex((transform @ at if transform is not None else at) + Vector(offset), color)
        self.faces.extend(tuple(a+start for a in face) for face in source.faces)

    def object(self, name, emissive=False):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.update()
        colors = mesh.color_attributes.new(name="Pigment", type="FLOAT_COLOR", domain="POINT")
        mesh.color_attributes.active_color = colors
        for item, color in zip(colors.data, self.colors):
            item.color = (*map(linear, color), 1)
        material = bpy.data.materials.get("Lantern glass" if emissive else "Vertex pigment")
        if material is None:
            material = bpy.data.materials.new("Lantern glass" if emissive else "Vertex pigment")
            material.use_nodes = True
            pigment = material.node_tree.nodes.new("ShaderNodeVertexColor")
            pigment.layer_name = "Pigment"
            surface = material.node_tree.nodes.get("Principled BSDF")
            surface.inputs["Roughness"].default_value = 0.81 if not emissive else 0.26
            material.node_tree.links.new(pigment.outputs["Color"], surface.inputs["Base Color"])
            if emissive:
                material.node_tree.links.new(pigment.outputs["Color"], surface.inputs["Emission Color"])
                surface.inputs["Emission Strength"].default_value = 3.6
        mesh.materials.append(material)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        return obj


def local_game(point):
    return point[0], point[2], -point[1]


def write_array(name, values, chunk=24):
    listed = [str(v) for v in values]
    return "\t" + name + " = {\n" + "".join(
        "\t\t" + ", ".join(listed[i:i+chunk]) + ",\n" for i in range(0, len(listed), chunk)
    ) + "\t},\n"


def bake(obj, area, name, **numbers):
    """Read the final Blender mesh, preserving winding and the Pigment point layer."""
    mesh = obj.data
    mesh.calc_loop_triangles()
    if len(mesh.loop_triangles) > 5000:
        raise ValueError(f"{name}: {len(mesh.loop_triangles)} triangles")
    positions = [round(x/QUANTUM) for v in mesh.vertices for x in local_game(v.co)]
    indices = [index+1 for polygon in mesh.loop_triangles for index in polygon.vertices]
    layer = mesh.color_attributes["Pigment"]
    palette, mapping = {}, []
    for row in layer.data:
        value = sum(round(row.color_srgb[i]*255) << (16-8*i) for i in range(3))
        mapping.append(palette.setdefault(value, len(palette) + 1))
    output = ROOT / "assets/vfx-src/trees/mesh-data" / area / (name + ".luau")
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("w", encoding="ascii", newline="\n") as out:
        out.write("--!strict\n-- Generated by the Blender asset script.\nreturn {\n\tversion = 1,\n")
        out.write(f"\tquantum = {QUANTUM},\n")
        out.write(write_array("vertices", positions))
        out.write(write_array("indices", indices))
        out.write(write_array("colors", [f"0x{v:06X}" for v in palette]))
        out.write(write_array("vertexColors", mapping))
        for key, values in numbers.items():
            out.write(write_array(key, values))
        out.write("}\n")
    print(f"{area}/{name}: {len(mesh.vertices)} vertices, {len(mesh.loop_triangles)} triangles", flush=True)


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def save(area, name):
    directory = ROOT / "assets/models" / area
    directory.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    bpy.ops.wm.save_as_mainfile(filepath=str(directory / (name+".blend")), compress=True)
    bpy.ops.export_scene.fbx(filepath=str(directory / (name+".fbx")), object_types={"MESH"},
                             axis_forward="-Z", axis_up="Y", colors_type="SRGB")


def render(name, target, camera_offset, width, resolution=(1536, 896)):
    # Workbench displays the actual baked vertex layer and makes silhouette comparisons reproducible.
    scene = bpy.context.scene
    camera = bpy.data.objects.new("Review camera", bpy.data.cameras.new("Review camera"))
    scene.collection.objects.link(camera)
    camera.location = Vector(target) + Vector(camera_offset)
    camera.rotation_euler = (Vector(target)-camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.type, camera.data.ortho_scale = "ORTHO", width
    scene.camera = camera
    scene.render.engine = "BLENDER_WORKBENCH"
    shading = scene.display.shading
    shading.light = "STUDIO"
    shading.studio_light = "paint.sl"
    shading.color_type = "VERTEX"
    shading.background_type = "WORLD"
    shading.show_shadows = True
    shading.show_cavity = True
    shading.cavity_type = "BOTH"
    shading.curvature_ridge_factor = 0.44
    shading.curvature_valley_factor = 0.6
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("Review backdrop")
    world.color = (0.027, 0.025, 0.052)
    scene.world = world
    scene.render.resolution_x, scene.render.resolution_y = resolution
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    PREVIEWS.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(PREVIEWS / (name+".png"))
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(camera, do_unlink=True)
