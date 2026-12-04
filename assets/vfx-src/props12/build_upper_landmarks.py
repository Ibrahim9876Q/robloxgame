"""Render and export the Phase 12 round 2 upper-floor landmarks with Blender."""

import argparse
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE))

import bpy
import build_props
import landmarks
import mesh_tools
import upper_landmarks as art
from mathutils import Vector

mesh_tools.PREVIEWS = mesh_tools.ROOT / "build/screenshots/phase12/blender/agent1-r2"

ASSETS = {
    "storm_spire": (art.stone_spire, {"inlay": "FFD489"}),
    "galaxy_dais": (art.galaxy_dais, {"inlay": "FFE09E"}),
    "earthrise": (art.earthrise, {}),
    "portal_stairs": (landmarks.portal_stairs, {"inlay": "F24F79"}),
    "rift_stairs": (landmarks.rift_stairs, {"inlay": "C388FF"}),
    "star_map": (art.star_map, {"inlay": "A8D6FF"}),
    "star_pad": (art.star_pad, {"inlay": "AAD4FA"}),
    "pad_lens": (art.pad_lens, {"body": "A7CCE8"}),
    "activity_pad": (art.activity_pad, {"inlay": "F2CC8A"}),
    "observatory": (art.observatory, {}),
    "collector_court": (art.collector_court, {"inlay": "FFE098"}),
    "heliostat": (art.heliostat, {"inlay": "FCCC79"}),
    "heliostat_foot": (art.heliostat_foot, {}),
    "void_platform": (art.void_platform, {"inlay": "B482FF"}),
    "void_horizon": (art.void_horizon, {"inlay": "CE98FF"}),
}


def objects(name, preview):
    factory, colors = ASSETS[name]
    layers = {suffix: build_props.make(name, suffix, mesh, colors.get(suffix) if preview else None)
              for suffix, mesh in factory().items()}
    if name == "earthrise":
        for obj in layers.values():
            for face in obj.data.polygons:
                face.use_smooth = True
    return layers


def gallery(name, add):
    mesh_tools.clear()
    visible = []
    for key, pos, hidden in add:
        for label, obj in objects(key, True).items():
            obj.location = pos
            if label in hidden:
                obj.hide_render = True
            else:
                visible.append(obj)
    bpy.context.view_layer.update()
    build_props.review(name, visible)


def path_mesh(key, offset):
    path = mesh_tools.ROOT / "assets/models/paths12" / f"{key}.fbx"
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.fbx(filepath=str(path))
    imported = [obj for obj in bpy.context.scene.objects if obj not in before and obj.type == "MESH"]
    for obj in imported:
        obj.location += Vector(offset)
    return imported


def shared_surface_previews():
    mesh_tools.clear()
    stairs = list(objects("portal_stairs", True).values())
    stairs += path_mesh("portal_foundation", (0, 4.55, 0))
    body, _ = build_props.ASSETS["lift_portal"]
    inlay, _ = build_props.ASSETS["tree_portal"]
    for name, label, mesh in (("lift_portal", "body", body()["body"]),
                              ("tree_portal", "inlay", inlay()["inlay"])):
        obj = build_props.make(name, label, mesh)
        obj.scale = (1.38, 1.38, 1.38)
        stairs.append(obj)
    bpy.context.view_layer.update()
    build_props.review("portal_assembly", stairs)

    mesh_tools.clear()
    objects("galaxy_dais", True)
    for obj in objects("activity_pad", True).values():
        obj.location.z = .2
        obj.scale = (.925, .925, 1)
    path_mesh("star_field", (-3, 50, -.165))
    bpy.context.view_layer.update()
    mesh_tools.render("starfall_assembly", (0, 25, 0), (13, 42, 115), 125, (820, 730))

    mesh_tools.clear()
    basin = path_mesh("nebula_field", (0, 0, 0))
    basin += path_mesh("basin_approach", (32.95, 0, -.5))
    bpy.context.view_layer.update()
    build_props.review("nebula_assembly", basin)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=("preview", "export"))
    parser.add_argument("names", nargs="*")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    for name in args.names or ASSETS:
        mesh_tools.clear()
        generated = objects(name, args.action == "preview")
        if args.action == "export":
            build_props.export(name, generated.values())
            continue
        if name == "earthrise":
            generated["limb"].hide_render = True
            mesh_tools.render(name, (0, 0, 0), (0, 180, 8), 88, (840, 780))
            mesh_tools.render("earthrise_oblique", (0, 0, 0), (70, 180, 27), 88, (840, 780))
        elif name == "observatory":
            generated["shell"].hide_render = True
            build_props.review(name, [generated["body"]])
        else:
            build_props.review(name, list(generated.values()))
            if name in ("storm_spire", "galaxy_dais", "star_map", "collector_court", "void_platform"):
                build_props.review(name + "_alternate", list(generated.values()), True)

    if args.action == "preview" and not args.names:
        gallery("storm_assembly", [("storm_spire", (0, 0, 0), ()),
                                  ("activity_pad", (0, 32, .42), ())])
        gallery("constellation_assembly",
                [("star_map", (0, 0, 0), ()), ("observatory", (0, 0, 0), ("shell",))]
                + [("star_pad", (x, y, .125), ()) for x in (-15, 0, 15) for y in (-15, 0, 15)])
        gallery("singularity_assembly",
                [("void_platform", (0, 0, 0), ()), ("void_horizon", (0, 0, 15), ())])
        shared_surface_previews()


if __name__ == "__main__":
    main()
