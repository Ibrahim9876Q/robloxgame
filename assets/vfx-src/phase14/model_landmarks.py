"""Model, review and bake the Phase 14 spawn and trail landmarks in Blender."""

import argparse
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent / "props12"))
import geometry as g
import mesh_tools

ROOT = mesh_tools.ROOT
mesh_tools.PREVIEWS = ROOT / "build/screenshots/phase14/agent5"

VOID = g.rgb("11182D")
SLATE = g.rgb("293752")
STEEL = g.rgb("6E86A8")
MOON = g.rgb("AFCCEB")
ICE = g.rgb("C9EFFF")
WHITE = g.WHITE
AMBER = g.rgb("CA9F76")
STARDUST = g.rgb("9D8CA4")


def shield(mesh, outline, depth, at, dark, bright):
    """A bevelled plate in the XZ plane. +Y is the player-facing side."""
    x, y, z = at
    mesh.plate([(x + u, z + v) for u, v in outline], depth, dark, bright, y)


def badge(mesh, x, y, z, width, height, depth, dark, bright):
    g.diamond(mesh, (x, y, z), width, height, depth, dark, bright)


def title_sign():
    # The wordmark host is 36 x 8 studs at local depth zero. The face of
    # the Blender stone is slightly behind it, and all ornament clears it.
    shell, light = g.Sculpt(), g.Sculpt()
    outline = [(-19.5, -4.9), (-16.8, -5.55), (16.8, -5.55), (19.5, -4.9),
               (20.5, -2.8), (20.5, 2.8), (18.7, 5.15), (-18.7, 5.15),
               (-20.5, 2.8), (-20.5, -2.8)]
    shield(shell, outline, 1.85, (0, -1.17, 0), VOID, SLATE)
    for side in (-1, 1):
        # The carved ribs flare under the crest and taper towards the tips.
        upper = [(side * x, y, z) for x, y, z in (
            (.9, .03, 5.66), (5.1, .22, 5.45), (12.55, .3, 4.93),
            (17.85, .40, 4.78), (20.6, .14, 5.30), (22.1, -.47, 6.19))]
        shell.rings(upper, [(.37, .40), (.34, .44), (.33, .44), (.40, .58),
                            (.31, .46), (.042, .12)], 6,
                    lambda i, j: g.blend(SLATE, STEEL, .28 + .11 * (j % 4) + i * .035),
                    frame=Vector((0, 1, 0)))
        g.trace(light, [(x, y + .36, z + .16) for x, y, z in upper[1:-1]], .086, ICE)
        lower = [(side * x, y, z) for x, y, z in (
            (0, -.03, -5.63), (8.1, .23, -5.37), (15.6, .42, -5.14),
            (18.4, .43, -4.88), (20.1, .25, -3.55), (20.25, -.2, -2.35))]
        g.trace(shell, lower, .36, VOID, STEEL, sides=6)
        g.trace(light, [(x, y + .30, z + .12) for x, y, z in lower[1:]], .066, ICE)
        badge(shell, side * 19.65, .22, 0, 1.47, 3.25, .68, SLATE, MOON)
        badge(light, side * 19.65, .62, 0, .68, 1.94, .20, ICE, WHITE)
        for x, z in ((4.0, -6.22), (9.85, -6.04), (13.18, -5.86)):
            badge(shell, side * x, -.39, z, .91, .71, .54, SLATE, STEEL)
            badge(light, side * x, -.04, z, .29, .36, .18, ICE, WHITE)
        shell.gem((side * 2.55, -.63, -5.76), (side * 3.05, -.52, -8), .44, 5,
                  SLATE, STEEL, squash=.77)

    crest = [(-3.25, -.13), (-1.68, -1.38), (1.68, -1.38), (3.25, -.13),
             (2.48, .77), (0, 2.66), (-2.48, .77)]
    shield(shell, crest, 1.44, (0, .17, 5.78), SLATE, MOON)
    badge(shell, 0, .88, 6.35, 2.55, 3.45, .69, VOID, STEEL)
    badge(light, 0, 1.28, 6.36, 1.35, 2.25, .30, ICE, WHITE)
    shell.gem((0, -.48, -5.62), (0, -.7, -9.05), .88, 7, SLATE, MOON)
    g.trace(light, [(0, .33, -6.28), (0, .18, -7.53), (0, -.28, -8.37)], .069, ICE)
    return {"": shell, "_inlay": light}


def leaderboard_frame():
    # The surface UI host fits within x +/-10.5, z +/-10, at depth zero.
    shell, light = g.Sculpt(), g.Sculpt()
    outline = [(-10.55, -11.14), (10.55, -11.14), (12.04, -9.67), (12.04, 9.83),
               (10.62, 11.07), (-10.62, 11.07), (-12.04, 9.83), (-12.04, -9.67)]
    shield(shell, outline, 1.16, (0, -.81, 0), VOID, SLATE)
    for side in (-1, 1):
        spine = [(side * x, y, z) for x, y, z in (
            (7.42, -.27, -12.30), (11.38, .26, -10.31), (11.71, .46, -7.48),
            (11.59, .52, 7.50), (11.39, .35, 9.88), (9.67, -.12, 11.82))]
        shell.rings(spine, [(.19, .23), (.41, .54), (.52, .63), (.43, .5),
                            (.38, .49), (.14, .16)], 6,
                    lambda i, j: g.blend(SLATE, MOON, .18 + .1 * (j % 4) + i * .04),
                    frame=Vector((0, 1, 0)))
        for z in (-7.28, 7.28):
            badge(shell, side * 11.85, .48, z, 1.67, 2.55, .69, SLATE, MOON)
            badge(light, side * 11.85, .88, z, .68, 1.54, .17, WHITE, WHITE)
        g.trace(light, [(side * 11.71, .90, z) for z in (-5.82, 0, 5.82)], .048, WHITE)

    for z, bend in ((10.81, .56), (-10.86, -.44)):
        endpoints = [(x, .25 if abs(x) < 10 else -.03, z + bend * (1 - abs(x) / 10.15))
                     for x in (-10.15, -7.55, -3.23, 0, 3.23, 7.55, 10.15)]
        g.trace(shell, endpoints, .32, SLATE, STEEL, sides=6)
        g.trace(light, [(x, y + .29, height) for x, y, height in endpoints[1:-1]], .055, WHITE)
    badge(shell, 0, .28, 11.32, 2.62, 2.26, .86, SLATE, MOON)
    badge(light, 0, .77, 11.40, 1.13, 1.22, .25, WHITE, WHITE)
    badge(shell, 0, -.01, -11.53, 2.84, 1.89, .68, SLATE, STEEL)
    return {"": shell, "_inlay": light}


def segment_marker():
    # Ground origin. The 13 x 3 sign host is centered at local height 6.1.
    shell, light = g.Sculpt(), g.Sculpt()
    g.lathe(shell, (0, 0, 0), ((0, 1.38), (.25, 1.65), (.55, 1.55), (.74, 1.15)),
            8, VOID, STEEL, squash=.87, phase=math.pi / 8)
    shaft = [(0, 0, .59), (-.14, .03, 1.25), (-.24, -.04, 3.10),
             (-.06, -.96, 4.53), (.1, -1.02, 5.66), (.44, -1.08, 6.17)]
    shell.tube(shaft, [(1.08, .78), (1.14, .77), (.83, .64),
                      (1.01, .60), (.71, .48), (.08, .12)], 7,
               VOID, STEEL, math.pi / 7, ridges=.10)
    g.trace(shell, [(-.57, .64, .85), (-.66, .65, 2.16), (-.26, .68, 3.35),
                    (.24, .49, 4.04)], .14, STARDUST, AMBER, sides=6)
    badge(shell, 0, .48, 3.79, 1.38, 1.72, .56, SLATE, MOON)
    badge(light, 0, .80, 3.81, .72, 1.17, .24, WHITE, WHITE)
    g.trace(light, [(-.31, .73, 3.51), (-.56, .78, 2.54), (-.54, .72, 1.39)], .048, WHITE)
    outline = [(-6.95, -1.98), (6.95, -1.98), (8.05, -.82), (8.05, .82),
               (6.95, 1.98), (-6.95, 1.98), (-8.05, .82), (-8.05, -.82)]
    height = 6.1
    shield(shell, outline, .74, (0, -.56, height), VOID, STEEL)
    for side in (-1, 1):
        g.trace(shell, [(-7.53, -.14, height + side * 1.43), (-6.23, .08, height + side * 1.84),
                        (6.54, .13, height + side * 1.84), (7.55, -.05, height + side * 1.43)], .16,
                SLATE, MOON, sides=6)
        g.trace(light, [(-6.8, .15, height + side * 1.71),
                        (6.25, .25, height + side * 1.83)], .059, WHITE)
        badge(light, side * 7.12, .33, height, .68, 1.12, .18, WHITE, WHITE)
    return {"": shell, "_inlay": light}


def trail_arrow():
    # The arrow points along +Y in Blender (local -Z in Roblox).
    shell, light = g.Sculpt(), g.Sculpt()
    g.lathe(shell, (0, 0, 0), ((0, 1.31), (.06, 1.46), (.20, 1.42), (.27, 1.26)),
            8, VOID, STEEL, phase=math.pi / 8)
    # Two convex plates give the arrow a bevel without a concave face fan.
    def top_plate(outline):
        carved = g.Sculpt()
        carved.plate(outline, .08, WHITE, WHITE)
        for (x, depth, forward), color in zip(carved.vertices, carved.colors):
            light.vertex((x, forward, .30 - depth), color)
        offset = len(light.vertices) - len(carved.vertices)
        light.faces.extend(tuple(index + offset for index in face) for face in carved.faces)

    top_plate([(-.72, .10), (.72, .10), (0, 1.04)])
    top_plate([(-.24, -.76), (.24, -.76), (.24, .12), (-.24, .12)])
    return {"": shell, "_inlay": light}


ASSETS = {
    "spawn_sign": title_sign,
    "leaderboard_frame": leaderboard_frame,
    "segment_marker": segment_marker,
    "trail_arrow": trail_arrow,
}


def make(name):
    return [sculpt.object(f"phase14_{name}{suffix}", suffix == "_inlay")
            for suffix, sculpt in ASSETS[name]().items()]


def review():
    mesh_tools.clear()
    for name, x, z, yaw in (("spawn_sign", 0, 13, 0), ("leaderboard_frame", 0, 34, 0),
                             ("leaderboard_frame", -37, 17, -.18), ("leaderboard_frame", 37, 17, .18)):
        for obj in make(name):
            obj.location = (x, 0, z)
            obj.rotation_euler.z = yaw
    mesh_tools.render("spawn-front", (0, 0, 24), (0, 90, 5), 112, (1380, 730))
    mesh_tools.render("spawn-three-quarter", (0, 0, 24), (41, 73, 31), 115, (1380, 730))
    mesh_tools.clear()
    make("segment_marker")
    for x, y in ((5.3, 2.7), (6.5, -.8), (7.9, -4.2)):
        for obj in make("trail_arrow"):
            obj.location = (x, y, 0)
            obj.rotation_euler.z = -.32
    mesh_tools.render("floor2-wayfinding", (2.2, -1, 3.9), (7, 24, 13), 22, (1050, 780))


def export():
    raw = HERE.parent / "props12" / "mesh-data"
    for name in ASSETS:
        mesh_tools.clear()
        for obj in make(name):
            obj.data.calc_loop_triangles()
            assert len(obj.data.loop_triangles) <= 1500, obj.name
            mesh_tools.bake(obj, "phase14", obj.name)
            intermediate = HERE.parent / "trees" / "mesh-data" / "phase14" / f"{obj.name}.luau"
            intermediate.replace(raw / intermediate.name)
        mesh_tools.save("phase14", name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("preview", "export"))
    action = parser.parse_args(sys.argv[sys.argv.index("--") + 1:]).action
    (review if action == "preview" else export)()
