"""Build and render the commissioned paving library with Blender 5.2."""

import argparse
import json
from pathlib import Path
import sys

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE))

from surfaces import blender_point, deck, materials, midnight

STAGE = ROOT / "build/paths12"
ART = ROOT / "assets/models/paths12"
PREVIEWS = ROOT / "build/screenshots/phase12/blender/agent5"


def write_source(key, origin, quantum, verts, indices, palette, choices):
    folder = HERE / "mesh-data"
    folder.mkdir(exist_ok=True)
    lines = ["--!strict", "-- Generated from paths12.blend by bake.py.", "-- stylua: ignore", "return {",
             f"\tversion = 1, quantum = {quantum}, origin = {{ {', '.join(f'{v:g}' for v in origin)} }},"]
    for label, values in (("vertices", [c for v in verts for c in v]), ("indices", indices),
                          ("colors", [r * 65536 + g * 256 + b for r, g, b in palette]), ("vertexColors", choices)):
        lines.append(f"\t{label} = {{")
        for i in range(0, len(values), 24):
            lines.append("\t\t" + ", ".join(str(v) for v in values[i:i + 24]) + ",")
        lines.append("\t},")
    (folder / f"{key}.luau").write_text("\n".join([*lines, "}", ""]), encoding="ascii", newline="\n")


def collection(name):
    group = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(group)
    return group


def records(layout):
    yield "court", deck(48, 22, 1.1, (144, 160, 218)), (0, 0, 0)
    yield "lift_approach", deck(14, 12, 1.35, (151, 164, 215)), (0, 0, 0)
    yield "spawn_plaza", deck(50, 24, 1.1, (228, 142, 198), ((0, 0), 5.75, False)), (0, 0, 0)
    yield "arrival_plaza_2", deck(74.4, 56.4, 1.3, (243, 181, 111), ((-19, -6), 11.4, True)), (0, 0, 0)
    yield "arrival_plaza_3", deck(74.4, 56.4, 1.3, (153, 173, 255), ((-19, -6), 11.4, True)), (0, 0, 0)
    variants = {
        "pale_field": ((58, 79, 123), 4.49, (99.6, 99.6)),
        "astral_field": ((49, 87, 124), 4.49, (83.6, 83.6)),
        "twilight_field": ((62, 73, 117), 4.49, (89.6, 89.6)),
        "star_field": ((59, 77, 117), 0.50, None),
        "nebula_field": ((63, 66, 117), 2.6, None),
    }
    for index, (key, (color, thickness, apron)) in enumerate(variants.items()):
        x, _, z = layout["fields"][key]["size"]
        if apron:
            x, z = x + 0.30, z + 0.30
        yield key, midnight(x, z, thickness, color, 19772 + index * 383, apron), (0, 0, 0)


def measure(obj, origin, key, write):
    mesh = obj.data
    quantum = 0.025 if key.startswith("floor") else 0.01
    mesh.calc_loop_triangles()
    assert len(mesh.loop_triangles) <= 5000, (key, len(mesh.loop_triangles))
    verts = [tuple(round(c / quantum) for c in (v.co.x, v.co.z, -v.co.y)) for v in mesh.vertices]
    assert all(-32768 <= coord < 32768 for vertex in verts for coord in vertex), key
    colors = mesh.color_attributes["Inlaid color"]
    swatches = [tuple(round(c * 255) for c in slot.color_srgb[:3]) for slot in colors.data]
    palette = list(dict.fromkeys(swatches))
    palette_lookup = {value: i for i, value in enumerate(palette, 1)}
    indices = []
    for triangle in mesh.loop_triangles:
        i, j, k = triangle.vertices
        a, b, c = verts[i], verts[j], verts[k]
        u = tuple(q - p for p, q in zip(a, b))
        v = tuple(q - p for p, q in zip(a, c))
        if any(u[d - 2] * v[d - 1] - u[d - 1] * v[d - 2] for d in range(3)):
            indices.extend((i + 1, j + 1, k + 1))
    count = len(indices) // 3
    choices = [palette_lookup[rgb] for rgb in swatches]
    low = [min(axis) for axis in zip(*verts)]
    high = [max(axis) for axis in zip(*verts)]
    bounds = [(a + b) * 0.5 * quantum for a, b in zip(low, high)]
    bounds += [(b - a) * quantum for a, b in zip(low, high)]
    record = {"bounds": [round(c, 4) for c in [*bounds, *origin, 0]], "triangles": count, "vertices": len(verts)}
    if write:
        write_source(key, origin, quantum, verts, indices, palette, choices)
    return record


def export_fbx(obj, key):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.fbx(filepath=str(ART / f"{key}.fbx"), use_selection=True,
                             object_types={"MESH"}, axis_forward="-Z", axis_up="Y", colors_type="SRGB")


def root_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    scene.name = "Phase 12 | Cosmic paving"
    return scene


def deck_sites(layout):
    sites = []
    for item in layout["decks"]:
        name, frame, size = item["name"], item["frame"], item["size"]
        y = size[1] / 2
        frame = [frame[0] + frame[4] * y, frame[1] + frame[7] * y, frame[2] + frame[10] * y, *frame[3:]]
        leaf = name.rsplit(".", 1)[-1]
        key = {"Spawn Plaza": "spawn_plaza", "Lift Approach": "lift_approach"}.get(leaf, "court")
        if leaf == "Arrival Plaza Foundation":
            key = f"arrival_plaza_{3 if '.Floor3.' in name else 2}"
        scale = [size[0] / 48, size[1] / 1.1, size[2] / 22] if key == "court" else [1, 1, 1]
        sites.append({"name": name, "key": f"paths12/{key}", "topFrame": frame, "scale": scale})
    return sites


def run(args):
    scene = root_scene()
    layout = json.loads((STAGE / "layout.json").read_text())
    shaders = materials()
    groups = {"decks": collection("Cosmic stone decks"), "fields": collection("Midnight essence fields")}
    jobs = list(records(layout))
    if not args.local_only:
        from ribbons import build_routes

        jobs.extend(build_routes(layout, ROOT))
        groups["routes"] = collection("World-space routes and inclines")
    if args.publish:
        ART.mkdir(exist_ok=True, parents=True)
    catalog, objects = {}, {}
    for key, mesh, origin in jobs:
        group = "fields" if key.endswith("_field") else "routes" if key.startswith("floor") else "decks"
        obj = mesh.object(key, groups[group], shaders, origin)
        obj["Roblox team asset"] = f"paths12/{key}"
        record = measure(obj, origin, key, args.publish)
        catalog[key], objects[key] = record, obj
        print(f"{key:26} | {record['triangles']:4} triangles | {record['bounds']}", flush=True)
        if args.publish:
            export_fbx(obj, key)
    if args.render:
        from preview import render

        PREVIEWS.mkdir(exist_ok=True, parents=True)
        render(scene, objects, layout, ROOT, PREVIEWS, args.local_only)
    if args.publish:
        for name, field in layout["fields"].items():
            top = field["frame"]
            top[1] += field["size"][1] / 2
        manifest = {"group": "paths12", "assets": catalog, "decks": deck_sites(layout), "fields": layout["fields"],
                    "paths": layout["paths"]}
        (ART / "placement.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="ascii")
        # Spread local library assets out for browsing. Their FBX and bake origins above stay at the top pivot.
        for index, key in enumerate(k for k in objects if not k.startswith("floor")):
            objects[key].location = blender_point((460 + 108 * (index % 3), 0, -210 + 114 * (index // 3)))
        bpy.ops.wm.save_as_mainfile(filepath=str(ART / "paths12.blend"), compress=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--local-only", action="store_true")
    parser.add_argument("--render", action="store_true")
    parser.add_argument("--publish", action="store_true")
    run(parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []))
