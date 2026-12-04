"""Render and export the atmosphere library from evaluated Blender meshes."""
import argparse
import math
import subprocess
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
from design import DESIGNS, PALETTES

ROOT = Path(__file__).resolve().parents[3]
PREVIEWS = ROOT / "build/screenshots/phase11/blender/agent1"
MODELS = ROOT / "assets/models/atmosphere"
DATA = ROOT / "src/shared/Mesh/Data/atmosphere"
QUANTUM = 0.001

LABELS = {
    "crystal": "Aether crystal",
    "engraved_ring": "Astral seal",
    "rune": "Wayfinder rune",
    "diamond": "Set starstone",
    "ringed_planet": "Banded planet",
    "lantern": "Festival lantern",
    "star": "Compass star",
    "nebula_shell": "Nebula shell",
    "orbit_ribbon": "Orbit ribbon",
    "aurora_curtain": "Aurora curtain",
    "petal": "Blossom petal",
}


def srgb_to_linear(channel):
    value = channel / 255.0
    return value / 12.92 if value <= .04045 else ((value + .055) / 1.055) ** 2.4


def material(name):
    existing = bpy.data.materials.get(name)
    if existing:
        return existing
    rgb, emission, opacity = PALETTES[name]
    linear = tuple(srgb_to_linear(channel) for channel in rgb)
    result = bpy.data.materials.new(name)
    result["baked_rgb"] = (rgb[0] << 16) | (rgb[1] << 8) | rgb[2]
    result.diffuse_color = (*linear, opacity)
    result.use_nodes = True
    shader = result.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*linear, 1)
    shader.inputs["Emission Color"].default_value = (*linear, 1)
    shader.inputs["Emission Strength"].default_value = emission
    shader.inputs["Roughness"].default_value = .32 if opacity == 1 else .52
    shader.inputs["Metallic"].default_value = .28 if name in ("gold", "silver", "indigo") else .04
    shader.inputs["Alpha"].default_value = opacity
    if name == "aurora":
        colors = result.node_tree.nodes.new("ShaderNodeVertexColor")
        colors.layer_name = "Col"
        result.node_tree.links.new(colors.outputs["Color"], shader.inputs["Base Color"])
        result.node_tree.links.new(colors.outputs["Color"], shader.inputs["Emission Color"])
    if opacity < 1:
        result.surface_render_method = "DITHERED"
    return result


def make_object(layer):
    data = bpy.data.meshes.new(layer.name)
    data.from_pydata(layer.vertices, [], layer.faces)
    data.update()
    slots = {}
    for poly, color in zip(data.polygons, layer.colors, strict=True):
        if color not in slots:
            slots[color] = len(slots)
            data.materials.append(material(color))
        poly.material_index = slots[color]
    edit = bmesh.new()
    edit.from_mesh(data)
    bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
    edit.to_mesh(data)
    edit.free()
    per_vertex = layer.vertex_colors is not None
    attr = data.color_attributes.new(name="Col", type="BYTE_COLOR", domain="POINT" if per_vertex else "CORNER")
    data.color_attributes.active_color = attr
    if per_vertex:
        for sample, rgb in zip(attr.data, layer.vertex_colors, strict=True):
            sample.color_srgb = (*(channel / 255.0 for channel in rgb), 1.0)
    else:
        for poly in data.polygons:
            packed = data.materials[poly.material_index]["baked_rgb"]
            rgb = ((packed >> 16) & 255, (packed >> 8) & 255, packed & 255)
            rgba = (*(channel / 255.0 for channel in rgb), 1.0)
            for index in poly.loop_indices:
                attr.data[index].color_srgb = rgba
    obj = bpy.data.objects.new(layer.name, data)
    bpy.context.collection.objects.link(obj)
    return obj


def clean_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def view_rotation(location, target):
    return (Vector(target)-Vector(location)).to_track_quat("-Z","Y")


def add_camera(location, target, size):
    data = bpy.data.cameras.new("Preview Camera")
    camera = bpy.data.objects.new("Preview Camera", data)
    bpy.context.collection.objects.link(camera)
    camera.location = location
    camera.rotation_euler = view_rotation(location, target).to_euler()
    data.type = "ORTHO"
    data.ortho_scale = size
    bpy.context.scene.camera = camera
    return camera


def add_light(name, location, color, energy, width):
    data = bpy.data.lights.new(name, "AREA")
    data.color = color
    data.energy = energy
    data.shape = "DISK"
    data.size = width
    light = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(light)
    light.location = location
    light.rotation_euler = view_rotation(location, (0,0,0)).to_euler()


def flat_material(name, color):
    data = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    data.use_nodes = True
    nodes = data.node_tree.nodes
    shader = nodes.get("Emission") or nodes.new("ShaderNodeEmission")
    shader.inputs["Color"].default_value = (*color,1)
    data.node_tree.links.new(shader.outputs[0], nodes.get("Material Output").inputs[0])
    return data


def label(text, location, orientation, size, color):
    curve = bpy.data.curves.new(text, "FONT")
    curve.body = text
    curve.size = size
    curve.align_x = "CENTER"
    curve.space_character = 1.05
    curve.materials.append(flat_material("Ink " + str(color), color))
    obj = bpy.data.objects.new(text, curve)
    bpy.context.collection.objects.link(obj)
    obj.location, obj.rotation_euler = location, orientation


def plate(location, orientation, size, color):
    bpy.ops.mesh.primitive_plane_add(size=size, location=location, rotation=orientation)
    bpy.context.object.data.materials.append(flat_material("Stage " + str(color), color))


def render(path, resolution, quality):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = quality
    scene.render.resolution_x, scene.render.resolution_y = resolution
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(path)
    scene.world.color = (.008,.01,.026)
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = .12
    scene.view_settings.gamma = 1
    bpy.ops.render.render(write_still=True)


def catalog(path, alternate=False):
    clean_scene()
    camera = add_camera((0,-19,9), (0,0,0), 11.1)
    axis = camera.rotation_euler.to_quaternion()
    right, up, back = (axis @ Vector(unit) for unit in ((1,0,0),(0,1,0),(0,0,1)))
    add_light("Soft gold key",(-4,-7,8),(1,.83,.70),820,9)
    add_light("Indigo fill",(5,0,4),(.55,.72,1),620,8)
    add_light("Blue rim",(0,5,6),(.35,.60,1),570,6)
    plate(-3.2*back, camera.rotation_euler, 15, (.004,.006,.014))
    angles = {
        "crystal":(.04,.1,-.25), "engraved_ring":(.93,.0,.04), "rune":(0,-.08,.05),
        "diamond":(.2,-.3,.13), "ringed_planet":(.13,.15,-.11), "lantern":(.14,-.21,.12),
        "star":(1.08,-.12,0), "nebula_shell":(.83,.12,.29), "orbit_ribbon":(.53,-.22,-.98),
    }
    for i, (name, factory) in enumerate(DESIGNS.items()):
        if name in ("aurora_curtain", "petal"):
            continue
        row,column=divmod(i,3)
        center=(column-1)*3.36*right+(1-row)*3.27*up
        plate(center-2.6*back, camera.rotation_euler, 3.14, (.009,.012,.028) if i%2==0 else (.012,.013,.032))
        objects=[make_object(layer) for layer in factory()]
        rotation=list(angles[name])
        if alternate:
            rotation[1] += .18
            rotation[2] += .60
            rotation[0] += .18
        quat=Euler(rotation).to_quaternion()
        projected=[quat @ v.co for obj in objects for v in obj.data.vertices]
        min_r,max_r=min(v.dot(right) for v in projected),max(v.dot(right) for v in projected)
        min_u,max_u=min(v.dot(up) for v in projected),max(v.dot(up) for v in projected)
        size=2.2/max(max_r-min_r,max_u-min_u)
        focus=((min_r+max_r)*.5)*right+((min_u+max_u)*.5)*up
        for obj in objects:
            obj.location = center + .15*up - focus*size
            obj.scale = (size,)*3
            obj.rotation_euler = rotation
        label(LABELS[name], center - 1.28*up + .9*back, camera.rotation_euler, .186, (.60,.70,.94))
    render(path,(1440,1440),42)


def hero(path, names):
    clean_scene()
    camera = add_camera((1.4,-19,7), (0,0,0), 8.9)
    axis = camera.rotation_euler.to_quaternion()
    right, up, back = (axis @ Vector(unit) for unit in ((1,0,0),(0,1,0),(0,0,1)))
    add_light("Soft key",(-3,-5,8),(1,.84,.76),590,7)
    add_light("Blue orbit",(5,-2,4),(.43,.59,1),470,5)
    add_light("Rim",(0,5,4),(.55,.57,1),710,7)
    plate(-2.7*back, camera.rotation_euler, 14, (.009,.012,.027))
    for i,name in enumerate(names):
        center=(i*3.9-1.95)*right + .2*up
        for layer in DESIGNS[name]():
            obj = make_object(layer)
            obj.location = center
            scale = {"crystal": 1.3, "aurora_curtain": .70, "orbit_ribbon": .84, "petal": 2.3}.get(name, 1)
            obj.scale = (scale,)*3
            obj.rotation_euler = {
                "crystal": (.12,-.12,-.13), "aurora_curtain": (.7,-.09,.10),
                "orbit_ribbon": (.53,-.22,-.98), "petal": (.81,-.1,-.51),
            }.get(name, (.27,-.2,.16))
        label(LABELS[name],center-2.05*up+.7*back,camera.rotation_euler,.25,(.60,.71,.94))
    render(path,(1440,850),52)


def values_line(values, width=24):
    return "\n".join("\t\t" + ", ".join(str(item) for item in values[i:i+width]) + "," for i in range(0,len(values),width))


def bake(obj):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    evaluated = obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh(preserve_all_data_layers=True, depsgraph=depsgraph)
    try:
        mesh.calc_loop_triangles()
        vertices = []
        for vertex in mesh.vertices:
            x,y,z = vertex.co
            vertices.extend(round(axis / QUANTUM) for axis in (x,z,-y))
        colors, lookup, indices = [], {}, []

        def color_index(packed):
            if packed not in lookup:
                colors.append(packed)
                lookup[packed] = len(colors)
            return lookup[packed]

        attribute = mesh.color_attributes["Col"]
        per_vertex = attribute.domain == "POINT"
        swatches = []
        if per_vertex:
            for sample in attribute.data:
                red, green, blue = (round(c * 255) for c in sample.color_srgb[:3])
                swatches.append(color_index((red << 16) | (green << 8) | blue))
        for triangle in mesh.loop_triangles:
            points = [vertices[3*index:3*index+3] for index in triangle.vertices]
            a, b = (Vector(point) - Vector(points[0]) for point in points[1:])
            assert a.cross(b).length_squared > 0, (obj.name, triangle.index, points)
            indices.extend(vertex+1 for vertex in triangle.vertices)
            if not per_vertex:
                swatches.append(color_index(int(mesh.materials[triangle.material_index]["baked_rgb"])))
        assert 8 <= len(indices)//3 <= 1500, (obj.name, len(indices)//3)
        mapping = "vertexColors" if per_vertex else "faceColors"
        source = f"""--!strict
-- Baked from assets/models/atmosphere via build_atmosphere.py.
return {{
\tversion = 1,
\tquantum = {QUANTUM},
\tvertices = {{
{values_line(vertices)}
\t}},
\tindices = {{
{values_line(indices)}
\t}},
\tcolors = {{ {", ".join(f"0x{value:06X}" for value in colors)} }},
\t{mapping} = {{
{values_line(swatches)}
\t}},
}}
"""
        (DATA / f"{obj.name}.luau").write_text(source, encoding="utf-8", newline="\n")
        print(f"{obj.name}: {len(vertices)//3} vertices, {len(indices)//3} triangles")
    finally:
        evaluated.to_mesh_clear()


def export_designs(asset=None):
    for name,factory in DESIGNS.items():
        if asset and name != asset:
            continue
        clean_scene()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
        for layer in factory():
            obj=make_object(layer)
            obj.select_set(True)
            bpy.context.view_layer.objects.active=obj
            bake(obj)
        bpy.ops.wm.save_as_mainfile(filepath=str(MODELS / f"{name}.blend"))
        bpy.ops.export_scene.fbx(filepath=str(MODELS / f"{name}.fbx"), use_selection=True,
                                 object_types={"MESH"}, axis_forward="-Z", axis_up="Y", colors_type="SRGB")


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("mode", choices=("preview","export","all"))
    parser.add_argument("--asset", choices=DESIGNS, help="Limit the export to one named asset")
    args=parser.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
    for output in (PREVIEWS,MODELS,DATA):
        output.mkdir(parents=True, exist_ok=True)
    if args.mode in ("preview","all"):
        catalog(PREVIEWS / "atmosphere-library.png")
        catalog(PREVIEWS / "atmosphere-library-angle2.png",alternate=True)
        hero(PREVIEWS / "crystal-and-planet.png",("crystal","ringed_planet"))
        hero(PREVIEWS / "aurora-and-orbit.png",("aurora_curtain","orbit_ribbon"))
        hero(PREVIEWS / "petal-and-lantern.png",("petal","lantern"))
    if args.mode in ("export","all"):
        export_designs(args.asset)
        subprocess.run(["stylua", str(DATA)], cwd=ROOT, check=True)


if __name__ == "__main__":
    main()
