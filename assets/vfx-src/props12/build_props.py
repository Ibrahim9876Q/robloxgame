"""Render or export the Phase 12 Blender prop collection.

blender -b --factory-startup --python assets/vfx-src/props12/build_props.py -- preview
blender -b --factory-startup --python assets/vfx-src/props12/build_props.py -- export
"""

import argparse
import sys
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE))
import geometry as g
import landmarks
import mesh_tools
import scenery

MESH_DATA = HERE / "mesh-data"
mesh_tools.PREVIEWS = mesh_tools.ROOT / "build/screenshots/phase12/blender/agent1"

ASSETS = {
    "lantern": (landmarks.lantern, {"glass": "FFD593"}),
    "arrival_seal": (landmarks.seal, {"inlay": "BBE9FF"}),
    "pier": (lambda: {"body": g.stone_pier()}, {}),
    "broken_pier": (lambda: {"body": g.stone_pier(broken=True)}, {}),
    "shrine_arch": (landmarks.shrine_arch, {"inlay": "E893FC"}),
    "altar": (landmarks.altar, {"inlay": "51D4FF"}),
    "altar_court": (landmarks.altar_court, {}),
    "rune_pillar": (landmarks.rune_pillar, {"inlay": "52D7FF"}),
    "rune_crystal": (landmarks.rune_crystal, {"core": "5DD4FF", "facets": "A0C9F2"}),
    "lift_portal": (landmarks.portal, {"inlay": "FCDA7F"}),
    "tree_portal": (lambda: landmarks.portal(True), {}),
    "lift_guard": (landmarks.lift_guard, {"inlay": "FCDA7F"}),
    "lift_column": (landmarks.lift_column, {"beam": "FCDA7F"}),
    "lift_threshold": (landmarks.lift_threshold, {"inlay": "FCDA7F"}),
    "portal_horizon": (landmarks.portal_horizon, {}),
    "portal_stairs": (landmarks.portal_stairs, {"inlay": "F24F79"}),
    "rift_stairs": (landmarks.rift_stairs, {"inlay": "AE8BFC"}),
    "aura_dial": (landmarks.aura_dial, {"inlay": "E393F3"}),
    "aura_orbit": (landmarks.aura_orbit, {}),
    "monument": (landmarks.monument, {"inlay": "C4EFFF"}),
    "crown": (landmarks.crown, {"inlay": "CBEDFF"}),
    "shard": (landmarks.shard, {}),
    "fence": (scenery.fence, {}),
    "wall": (scenery.wall, {}),
    "stairs": (scenery.stairs, {}),
    "crate": (scenery.crate, {}),
    "barrels": (scenery.barrels, {}),
    "mushroom": (scenery.fungus, {"caps": "D485FA"}),
    "mushroom_ring": (lambda: scenery.fungus(True), {"caps": "D485FA"}),
    "rune": (scenery.rune, {"inlay": "50DCEF"}),
    "orb": (scenery.orb, {"lens": "EF8DD9", "inlay": "E78ECB"}),
    "glyph": (scenery.glyph, {"inlay": "51CFE9"}),
    "pool": (scenery.pool, {"water": "80CDEB"}),
    "waterfall": (lambda: scenery.pool(True), {"water": "80CDEB"}),
}
EMISSIVE = {"glass", "inlay", "core", "beam", "caps", "lens"}


def make(name, suffix, sculpt, preview_color=None):
    key = name if suffix == "body" else f"{name}_{suffix}"
    if preview_color:
        tint = g.rgb(preview_color)
        sculpt.colors = [tuple(round(a * b / 255) for a, b in zip(color, tint)) for color in sculpt.colors]
    return sculpt.object(key, suffix in EMISSIVE)


def review(name, objects, alternate=False):
    coords = [obj.matrix_world @ v.co for obj in objects for v in obj.data.vertices]
    low = Vector([min(p[i] for p in coords) for i in range(3)])
    high = Vector([max(p[i] for p in coords) for i in range(3)])
    span = (high - low).length
    flat = high.z - low.z < (high - low).xy.length / 5
    offset = (-.7, 1.3, 1.65) if flat else (-.92, 1.75, .84)
    if alternate:
        offset = (.64, 1.94, .24) if not flat else (.16, .65, 2.1)
    mesh_tools.render(name, (low + high) / 2, Vector(offset).normalized() * span * 2,
                      span * (1.05 if flat else 1.16), (600, 500))


def export(name, objects):
    MESH_DATA.mkdir(exist_ok=True)
    for obj in objects:
        mesh = obj.data
        mesh.calc_loop_triangles()
        if len(mesh.loop_triangles) > 1500:
            raise ValueError(f"{obj.name} exceeds the 1500 triangle prop budget")
        mesh_tools.bake(obj, "props12", obj.name)
        intermediate = mesh_tools.ROOT / "assets/vfx-src/trees/mesh-data/props12" / f"{obj.name}.luau"
        intermediate.replace(MESH_DATA / intermediate.name)
    mesh_tools.save("props12", name)


def station_preview():
    for name, sites in (
        ("altar_court", [(0, 0, -.16)]),
        ("altar", [(0, 0, 0)]),
        ("rune_pillar", [(-7.75, -4.5, 0), (7.75, -4.5, 0)]),
        ("rune_crystal", [(0, -5.95, 0)]),
    ):
        factory, colors = ASSETS[name]
        for site in sites:
            for suffix, sculpt in factory().items():
                obj = make(name, suffix, sculpt, colors.get(suffix))
                obj.location = site
    bpy.context.view_layer.update()
    mesh_tools.render("assembled_altar", (0, 0, 3.7), (-14, 48, 34), 33, (1000, 780))
    mesh_tools.render("assembled_altar_front", (0, 0, 3.35), (0, 57, 8.7), 33, (1000, 780))


def lift_preview():
    for name in ("lift_portal", "lift_guard"):
        factory, colors = ASSETS[name]
        for suffix, sculpt in factory().items():
            make(name, suffix, sculpt, colors.get(suffix))
    mesh_tools.render("assembled_lift", (0, 0, 6.3), (-25, 50, 24), 27.5, (880, 780))
    mesh_tools.render("assembled_lift_front", (0, 0, 6.8), (0, 55, 4.2), 21.5, (880, 780))


def monument_preview():
    for name, height in (("monument", 0), ("crown", 15.7)):
        factory, colors = ASSETS[name]
        for suffix, sculpt in factory().items():
            obj = make(name, suffix, sculpt, colors.get(suffix))
            obj.location.z = height
    bpy.context.view_layer.update()
    mesh_tools.render("assembled_monument", (0, 0, 9.6), (-16, 47, 20), 31.5, (880, 780))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=("preview", "export"))
    parser.add_argument("names", nargs="*", default=[])
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    for name in args.names or ASSETS:
        mesh_tools.clear()
        factory, colors = ASSETS[name]
        objects = [make(name, suffix, sculpt, colors.get(suffix) if args.action == "preview" else None)
                   for suffix, sculpt in factory().items()]
        if args.action == "export":
            export(name, objects)
        else:
            if name == "portal_horizon":
                objects[0].scale.z = .038
                bpy.context.view_layer.update()
            elif name == "lift_column":
                objects[0].scale.z = 5
                bpy.context.view_layer.update()
            review(name, objects)
            if name in {"lantern", "arrival_seal", "shrine_arch", "monument", "crown", "waterfall"}:
                review(name + "_alternate", objects, True)
    if args.action == "preview" and not args.names:
        mesh_tools.clear()
        station_preview()
        mesh_tools.clear()
        lift_preview()
        mesh_tools.clear()
        monument_preview()


if __name__ == "__main__":
    main()
