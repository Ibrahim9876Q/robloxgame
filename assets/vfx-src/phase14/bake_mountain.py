"""Rebuild just Floor 2 from the authoritative map export.

Review and export to build/map-bake/phase14-floor2 before promoting the
generated Floor 2 assets into the game with the collision bake.
"""

import argparse
import json
from pathlib import Path
import sys

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent / "map"))
sys.path.insert(0, str(HERE))

import bake_map
from grid import FloorGrid
from mountain_paving import deck_profile, flat_path, join, rail_profile, sweep
from surface import Geometry

ROOT = bake_map.ROOT


def bake_routes(segments, footprints, stage):
    expected = ("starfall_isle", "storm_spire", "lunar_crater", "comet_reach", "rift")
    assert tuple(segment["destination"] for segment in segments) == expected, "Missing or unordered trail segments"
    output = stage / "route-data"
    output.mkdir(exist_ok=True)
    scene = bpy.context.scene
    collection = bpy.data.collections.new("Floor 2 | Trail and approaches")
    scene.collection.children.link(collection)
    inlay_material = bake_map.surface_material("Trail inlay", emissive=True)
    path_material = bake_map.surface_material("Carved blue slate")
    decks = [Geometry("paving") for _ in range(3)]
    jobs = []
    for i, segment in enumerate(segments):
        points = segment["points"]
        half = segment["width"] / 2
        name = "mountain_" + segment["destination"]
        assert len(points) >= 2 and half > 2.5, name
        feet = [foot for foot, data in footprints if data.get("mountainSegment") == i + 1]
        assert feet, f"No walking planes for {name}"
        join(decks[i // 2], sweep(points, deck_profile(half), feet))
        rail = Geometry("seam")
        for side in (-1, 1):
            join(rail, sweep(points, rail_profile(half, side), feet))
        jobs.append((name, rail, inlay_material))

    approaches = [foot for foot, data in footprints if data["kind"] == "path"
                  and (not data.get("mountainSegment") or foot.name.endswith("Terrace Spur"))
                  and not foot.name.endswith("Lift Approach")]
    for i, foot in enumerate(approaches):
        join(decks[2], flat_path(foot, i))
    jobs.extend((f"floor2_paths{i:02d}", deck, path_material) for i, deck in enumerate(decks, 1))

    outputs = []
    for name, geometry, material in jobs:
        payload = bake_map.compact(geometry, range(len(geometry.faces)))
        assert payload and 0 < len(payload[4]) <= bake_map.CHUNK_LIMIT, name
        objects = bake_map.add_chunk(collection, name, payload, material)
        raw, model = output / f"{name}.luau", stage / "assets" / f"{name}.fbx"
        bake_map.write_luau(raw, 2, geometry.kind, payload)
        bake_map.export_fbx(model, objects, bpy.context.view_layer)
        print(f"  {name}: {len(payload[4]):,} paving triangles")
        outputs.extend((raw, model))
    return outputs


def review(scene, grid, segments):
    bake_map.preview_paving(scene, grid)
    bake_map.render_views(scene, grid, Geometry("crystal"), bake_map.PREVIEWS, False)
    approach = [Vector(bake_map.xyz(point)) for point in segments[0]["points"]]
    start = approach[0]
    ahead = approach[min(6, len(approach) - 1)]
    direction = (ahead - start).normalized()
    camera = scene.camera
    camera.location = start - direction * 48 + Vector((0, 0, 23))
    camera.data.type, camera.data.lens = "PERSP", 29
    bake_map.point_at(camera, ahead + Vector((0, 0, 10)))
    scene.render.filepath = str(bake_map.PREVIEWS / "floor2-arrival.png")
    bpy.ops.render.render(write_still=True)


def bake(source, render):
    grid = FloorGrid.load(source)
    assert grid.floor == 2, f"Expected a Floor 2 export, got Floor {grid.floor}"
    stage = ROOT / "build/map-bake/phase14-floor2"
    bake_map.PREVIEWS = ROOT / "build/screenshots/phase14/agent5"
    for directory in (stage / "assets", stage / "data", bake_map.PREVIEWS):
        directory.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    budget = bake_map.FLOOR_LIMITS[2]
    count, outputs = bake_map.assemble_floor(grid, stage, budget, False, False)
    assert 0 < count <= budget and all(output.is_file() for output in outputs)
    scene = bpy.context.scene
    raw = json.loads(source.read_text(encoding="utf-8-sig"))
    segments = raw["routeSegments"]
    footprints = list(zip((foot for foot in grid.footprints if not foot.cut), raw["footprints"], strict=True))
    route_outputs = bake_routes(segments, footprints, stage)
    bpy.ops.wm.save_as_mainfile(filepath=str(stage / "assets/floor2.blend"), compress=True)
    if render:
        review(scene, grid, segments)
    manifest = [path.relative_to(stage).as_posix() for path in outputs + route_outputs]
    (stage / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="ascii")
    print(f"Floor 2 mountain: {count:,}/{budget:,} terrain triangles, {len(manifest)} files in {stage}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, default=ROOT / "build/map-export/floor2.json")
    parser.add_argument("--no-render", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    bake(args.input, not args.no_render)
