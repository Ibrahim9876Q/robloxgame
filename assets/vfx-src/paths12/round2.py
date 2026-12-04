"""Publish the upper-floor ribbons and foundations without replacing Floor 1."""

import argparse
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE))

import bpy

from bake import ART, ROOT, STAGE, collection, deck_sites, export_fbx, measure, records, root_scene
from ribbons import build_routes
from surfaces import blender_point, materials
from terraces import new_assets

PREVIEWS = ROOT / "build/screenshots/phase12/blender/agent5-r2"


def shift(frame, y):
    return [frame[0] + frame[4] * y, frame[1] + frame[7] * y, frame[2] + frame[10] * y, *frame[3:]]


def placements(layout, dimensions):
    keys = {
        "Terrace Retaining Wall": "terrace_wall",
        "Board Retaining Foot": "board_retaining_foot",
        "Portal Foundation": "portal_foundation",
        "Drift Basin Approach": "basin_approach",
    }
    result = []
    for item in layout["groundPieces"]:
        key = keys.get(item["kind"])
        if not key:
            continue
        size = item["size"]
        if key == "terrace_wall":
            pose, scale = shift(item["frame"], 1.31), (1, 1, size[2] / 16)
        else:
            pose = shift(item["frame"], size[1] / 2)
            scale = tuple(a / b for a, b in zip(size, dimensions[key]))
        result.append({"key": key, "pose": pose, "scale": scale, "name": item["name"],
                       "floor": item["floor"], "district": item.get("route") or item.get("zone")})
    for floor, basin in enumerate(layout["basins"], 1):
        radius = basin["radius"] / 16
        result.append({"key": "basin_water", "pose": [*basin["center"], 1, 0, 0, 0, 1, 0, 0, 0, 1],
                       "scale": [radius, 1, radius], "name": f"Floor{floor} Landscape Features / Basin Water",
                       "floor": floor, "district": None})
    return result


def run(args):
    layout = json.loads(args.layout.read_text(encoding="utf-8-sig"))
    scene = root_scene()
    scene.name = "Phase 12 Round 2 | Upper floor stonework"
    shaders = materials()
    groups = {
        "ribbons": collection("Upper floor world-space ribbons"),
        "additions": collection("Terrace walls and foundations"),
        "existing": collection("Reused field and court finishes"),
    }
    additions = new_assets()
    dimensions = {key: size for key, (_, size) in additions.items()}
    sites = placements(layout, dimensions)
    jobs = [(key, mesh, origin, "ribbons") for key, mesh, origin in build_routes(layout, ROOT, floors=(2, 3), upper=True)]
    jobs.extend((key, mesh, (0, 0, 0), "additions") for key, (mesh, _) in additions.items())
    jobs.extend((key, mesh, origin, "existing") for key, mesh, origin in records(layout)
                if key not in ("pale_field", "spawn_plaza"))
    objects, catalog = {}, {}
    for key, mesh, origin, group in jobs:
        obj = mesh.object(key, groups[group], shaders, origin)
        obj["Roblox team asset"] = f"paths12/{key}"
        objects[key] = obj
        publish = args.publish and group != "existing"
        catalog[key] = measure(obj, origin, key, publish)
        print(f"{key}: {catalog[key]['triangles']} triangles / {catalog[key]['bounds']}", flush=True)
        if publish:
            export_fbx(obj, key)
    if args.render:
        from upper_preview import render

        PREVIEWS.mkdir(exist_ok=True, parents=True)
        render(scene, ROOT, PREVIEWS, objects, layout, sites)
    if args.publish:
        fields = {key: {**value, "topFrame": shift(value["frame"], value["size"][1] / 2)}
                  for key, value in layout["fields"].items() if key != "pale_field"}
        reference = {"group": "paths12", "assets": catalog, "nativeSize": dimensions, "placements": sites,
                     "deckPlacements": deck_sites(layout), "fields": fields,
                     "existingPropMeshes": {"Altar Court": "props12/altar_court", "Portal Approach Step": "props12/rift_stairs",
                                            "Portal Landing": "props12/portal_stairs"}}
        (ART / "placement-r2.json").write_text(json.dumps(reference, indent=2) + "\n", encoding="ascii")
        for index, key in enumerate(key for key in objects if not key.startswith("floor")):
            objects[key].location = blender_point((416 + (index % 3) * 110, 0, -220 + (index // 3) * 101))
        bpy.ops.wm.save_as_mainfile(filepath=str(ART / "paths12-r2.blend"), compress=True)


if __name__ == "__main__":
    command = argparse.ArgumentParser(description=__doc__)
    command.add_argument("--layout", type=Path, default=STAGE / "layout-r2.json")
    command.add_argument("--publish", action="store_true")
    command.add_argument("--render", action="store_true")
    run(command.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []))
