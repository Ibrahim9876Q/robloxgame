"""Blender source, renders, FBX and Luau bakes for the client sky backdrop."""

import argparse
import subprocess
import sys
from math import cos, pi, sin, tau
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy
from mathutils import Vector

import build_atmosphere as library
from design import Layer, shape_pose, sphere

PREVIEWS = library.ROOT / "build/screenshots/phase12/blender/agent1-r2-backdrop"


def planet():
    globe = Layer("backdrop_globe")
    bands = ["indigo", "purple", "silver", "violet", "pink", "ice",
             "violet", "silver", "pink", "purple", "ice", "indigo"]
    sphere(globe, .91, bands, sides=18, rows=10)
    rings = Layer("backdrop_rings")
    tilt = shape_pose(x=.22, y=-.16)
    sides = 28
    for inner, outer, color in ((1.13, 1.31, "purple"), (1.33, 1.42, "ice"),
                                 (1.45, 1.69, "violet"),
                                 (1.73, 1.77, "pale_gold")):
        points = [(r * cos(i * tau / sides), r * sin(i * tau / sides), 0)
                  for i in range(sides) for r in (inner, outer)]
        quads = [(i * 2, i * 2 + 1, (i + 1) % sides * 2 + 1, (i + 1) % sides * 2)
                 for i in range(sides)]
        rings.add(points, quads, color, tilt)
    return globe, rings


def nucleus():
    core = Layer("backdrop_nucleus")
    sphere(core, .5, ["silver", "ice", "white", "white", "ice", "silver"], sides=12, rows=6)
    return (core,)


def make_mesh(layer):
    obj = library.make_object(layer)
    if layer.name != "backdrop_rings":
        for face in obj.data.polygons:
            face.use_smooth = True
    return obj


def preview():
    PREVIEWS.mkdir(parents=True, exist_ok=True)
    for name, location, tilt in (
        ("banded_planet", (2, -12, 5), (.18, -.26, .16)),
        ("banded_planet_alternate", (-6, -11, 2.9), (-.19, .13, -.25)),
        ("storm_and_meteor_core", (2, -12, 5), (0, 0, pi / 8)),
    ):
        library.clean_scene()
        camera = library.add_camera(location, (0, 0, 0), 1.45 if "core" in name else 4.35)
        back = camera.rotation_euler.to_quaternion() @ Vector((0, 0, 1))
        library.plate(-2.2 * back, camera.rotation_euler, 10, (.005, .008, .022))
        library.add_light("Warm key", (-4, -6, 7), (1, .83, .74), 630, 6)
        library.add_light("Cool rim", (4, 3, 4), (.47, .62, 1), 420, 5)
        for layer in nucleus() if "core" in name else planet():
            make_mesh(layer).rotation_euler = tilt
        library.render(PREVIEWS / f"{name}.png", (850, 660), 32)


def export():
    written = []
    for name, layers in (("distant_ringed_planet", planet()), ("sky_nucleus", nucleus())):
        library.clean_scene()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
        for layer in layers:
            obj = make_mesh(layer)
            obj.select_set(True)
            bpy.context.view_layer.objects.active = obj
            library.bake(obj)
            path = library.DATA / (obj.name + ".luau")
            source = path.read_text(encoding="ascii")
            path.write_text(source.replace("return {", "-- stylua: ignore\nreturn {", 1),
                            encoding="ascii", newline="\n")
            written.append(str(path))
        bpy.ops.wm.save_as_mainfile(filepath=str(library.MODELS / f"{name}.blend"), compress=True)
        bpy.ops.export_scene.fbx(filepath=str(library.MODELS / f"{name}.fbx"), use_selection=True,
                                 object_types={"MESH"}, axis_forward="-Z", axis_up="Y", colors_type="SRGB")
    subprocess.run(["stylua", *written], cwd=library.ROOT, check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=("preview", "export"))
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    (preview if args.action == "preview" else export)()
