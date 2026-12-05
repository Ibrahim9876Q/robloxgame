"""Build the Floor 2 activity silhouettes and rune meshes in Blender."""

import argparse
import math
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent / "props12"))

import geometry as g
import mesh_tools
from mathutils import Vector

NAVY = g.rgb("171B32")
BRONZE = g.rgb("7F543E")
GOLD = g.rgb("DCB46A")
CREAM = g.rgb("FFF0B0")
COAL = g.rgb("242438")
IRON = g.rgb("565E7D")
LILAC = g.rgb("B8ADDA")
AMBER = g.rgb("FFAD55")
HONEY = g.rgb("FFE4A4")
DEEP = g.rgb("16303E")
GLACIER = g.rgb("559BB0")
CYAN = g.rgb("84EFFF")
WHITE = g.WHITE


def starfall():
    """An open armillary with brass graduations and split, fluted piers."""
    shell, light = g.Sculpt(), g.Sculpt()
    for side in (-1, 1):
        x = side * 11.8
        g.lathe(shell, (x, 0, 0), ((0, 2.65), (.54, 2.85), (.94, 2.27), (1.23, 2.12)),
                8, NAVY, BRONZE, phase=math.pi / 8)
        spine = [(x, 0, .93), (side * 11.54, 0, 4.0),
                 (side * 10.68, 0, 6.7), (side * 8.76, 0, 9.0)]
        shell.tube(spine, [(1.47, 1.18), (1.10, .94), (.89, .72), (1.21, .88)],
                   8, NAVY, GOLD, math.pi / 8)
        for depth in (-1, 1):
            g.trace(light, [(a, depth * (1.01 - .1 * i), z + .18)
                            for i, (a, _, z) in enumerate(spine)], .085, GOLD, CREAM)
            g.diamond(shell, (side * 9.45, depth * 1.17, 8.84), 2.0, 2.9, .64, BRONZE, GOLD)
            g.diamond(light, (side * 9.45, depth * 1.53, 8.84), .86, 1.74, .14, CREAM, WHITE)

    center = (0, 0, 10.5)
    for start, sweep in ((.145, 2.85), (3.32, 1.05), (5.06, 1.01)):
        steps = math.ceil(sweep * 8)
        g.arc(shell, center, 8.9, 1.04, 1.58, start, sweep, steps, NAVY, GOLD, upright=True)
        for depth in (-.8, .8):
            g.arc(light, (0, depth, 10.5), 8.92, .16, .16, start+.035, sweep-.07,
                  steps, GOLD, CREAM, upright=True)
    for i in range(13):
        a = .38 + .2 * i
        x, z = 8.85 * math.cos(a), 10.5 + 8.85 * math.sin(a)
        shell.gem((x, 0, z), (x * 1.19, 0, 10.5 + (z-10.5)*1.18),
                  .28 if i % 3 else .47, 5, BRONZE, GOLD)
    for side in (-1, 1):
        x = side * 3.2
        shell.gem((x, 0, 16.6), (side * 2.6, 0, 14.0), .38, 6, BRONZE, GOLD)
    return {"star_armillary": shell, "star_armillary_light": light}


def refinery():
    """Twin pressure tanks, mouth and conveyor under a striped crossbar."""
    shell, light = g.Sculpt(), g.Sculpt()
    g.box(shell, (0, -.12, .45), (14.3, 10.25, .9), COAL, IRON, .48)
    g.box(shell, (0, -2.42, 2.57), (8.6, 3.76, 3.9), COAL, IRON, .56)
    g.box(shell, (0, .02, 4.06), (8.6, 1.27, 1.1), COAL, IRON, .20)
    g.box(shell, (0, -.83, 5.20), (7.75, 4.85, 1.18), COAL, IRON, .22)
    for i in range(7):
        g.box(light, ((i - 3) * .82, 1.67, 5.23), (.39, .22, .23), AMBER, HONEY)
    for side in (-1, 1):
        x = side * 4.92
        g.box(shell, (side * 3.16, -.14, 2.3), (2.30, 2.2, 3.51), COAL, IRON, .36)
        g.lathe(shell, (x, -2.5, .77),
                ((0, 2.01), (.35, 2.11), (.65, 1.79), (4.6, 1.79),
                 (4.95, 1.94), (5.49, 1.47), (5.86, .8)),
                12, COAL, IRON)
        for ring in (1.63, 4.32):
            g.lathe(shell, (x, -2.5, ring), ((0, 1.80), (.07, 1.94), (.28, 1.94), (.35, 1.80)),
                    12, COAL, LILAC)
        g.arc(light, (x, -2.5, 3.18), 1.80, .085, .24, .18, 2.81, 11, AMBER, HONEY)
        g.trace(shell, [(x, -2.5, 6.2), (x, -2.5, 7.1), (x - side * .42, -2.5, 7.56),
                        (x - side * 1.64, -2.5, 7.56), (x - side * 2.16, -2.5, 6.95),
                        (x - side * 2.16, -2.5, 5.64)], .34, COAL, LILAC, sides=6)
        g.trace(shell, [(side * 2.0, 1.28, 1.78), (side * 1.95, 3.12, 1.23),
                        (side * 1.92, 5.46, .75)], .22, COAL, LILAC, sides=6)
        g.trace(light, [(side * 2.14, 1.4, 1.98), (side * 2.09, 3.18, 1.43),
                        (side * 2.05, 5.46, .95)], .10, AMBER, HONEY)
        g.box(shell, (side * 5.72, 1.37, 1.39), (1.38, 1.42, 1.86), COAL, IRON, .21)
        g.diamond(light, (side * 5.72, 2.12, 1.64), .65, .92, .11, AMBER, HONEY)
    for i in range(7):
        y = 1.82 + i * .52
        g.line(shell, (-1.94, y, 1.61 - .15 * i), (1.94, y, 1.61 - .15 * i),
               .18, COAL, IRON, sides=7)
    g.box(light, (0, .06, 3.58), (3.51, .24, .12), AMBER, HONEY)
    g.diamond(shell, (0, .78, 4.27), 1.7, 1.25, .27, NAVY, IRON)
    g.diamond(light, (0, .96, 4.27), .69, .68, .11, AMBER, HONEY)
    return {"lunar_refinery": shell, "lunar_refinery_light": light}


def ore():
    mesh = g.Sculpt()
    mesh.tube([(0, 0, .075), (0, 0, .24), (-.05, .025, .68), (-.05, .025, .86)],
              [(1.16, .83), (1.48, 1.02), (1.07, .84), (.48, .48)], 7,
              g.rgb("302A43"), LILAC, .31, ridges=.19)
    for foot, peak, radius in (
        ((-.60,.16,.40), (-.90,.34,1.18), .31),
        ((.07,.31,.47), (.29,.46,1.48), .48),
        ((.49,.05,.53), (.76,.28,1.07), .25),
        ((-.18,-.36,.46), (.05,-.61,1.12), .34),
    ):
        mesh.gem(foot, peak, radius, 5, g.rgb("7566AD"), g.rgb("DCC6FF"), .78, .43)
    return {"moon_ore": mesh}


def comet():
    """A split-blade cold-weather radar mast with a cyan acquisition lens."""
    shell, light = g.Sculpt(), g.Sculpt()
    g.lathe(shell, (0, 0, 0), ((0, 2.84), (.32, 3.02), (.72, 2.43), (.99, 1.84)),
            8, DEEP, GLACIER, squash=.86, phase=math.pi / 8)
    for side in (-1, 1):
        height = 12.8 if side == -1 else 10.5
        spine = [(side * .55, 0, .72), (side * .91, -.13, 2.3), (side * 1.55, -.53, 6.8),
                 (side * 2.23, -.96, height - 1.15), (side * 2.92, -1.28, height)]
        shell.tube(spine, [(.75, 1.0), (.81, .90), (.67, .69), (.48, .54), (.07, .10)],
                   5, DEEP, GLACIER, .25, ridges=.11)
        g.trace(light, [(x, y + d, z) for (x, y, z), d in
                        zip(spine[1:-1], (.75, .61, .42))], .115, CYAN, WHITE)
        shell.gem((side * .78, -.55, 1.1), (side * 2.0, -1.5, 4.27), .66, 5, DEEP, GLACIER)
    shell.gem((0, -.45, 5.78), (0, -.45, 9.10), .74, 6, DEEP, GLACIER)
    light.gem((0, -.08, 6.19), (0, -.08, 8.77), .44, 6, CYAN, WHITE)
    return {"comet_radar": shell, "comet_radar_light": light}


def impact():
    shell, light = g.Sculpt(), g.Sculpt()
    for start, sweep, radius in ((.04, .85, 5.92), (1.51, .56, 6.22), (2.65, .95, 6.16), (4.15, 1.31, 6.1)):
        g.arc(shell, (0, 0, .10), radius, .68, .31, start, sweep, 7, DEEP, GLACIER)
        g.arc(light, (0, 0, .29), radius, .15, .07, start+.054, sweep-.108, 7, CYAN, WHITE)
    # The broken end throws low splinters outward and leaves the landing clear.
    for x, y, dx, dy in ((-4.8, -3.48, -.9, -.7), (-3.2, -4.9, -.48, -.95), (4.68, 3.2, .68, .47)):
        shell.gem((x, y, .08), (x+dx, y+dy, .67), .38, 5, DEEP, GLACIER)
    return {"comet_impact": shell, "comet_impact_light": light}


def rune():
    spiral, glyph = g.Sculpt(), g.Sculpt()
    spine = []
    widths = []
    for i in range(32):
        t = i / 31
        a = (t * 1.04 - .20) * math.tau
        r = 5.45 - 1.55 * t
        spine.append((r * math.cos(a), r * math.sin(a), 2.75 * (t - .5)))
        width = .041 + .19 * math.sin(t * math.pi) ** 1.2
        widths.append((width, width * .52))
    spiral.tube(spine, widths, 6, g.rgb("60AA83"), WHITE, .4)
    for i in (6, 11, 16, 21, 26):
        x, y, z = spine[i]
        spiral.gem((x*.96, y*.96, z), (x*1.08, y*1.08, z+.21), .13, 5, g.rgb("AEDCC1"), WHITE)
    outline = [(0, .63), (-.39, .18), (0, -.62), (.39, .18), (0, .63)]
    g.trace(glyph, [(x, 0, z) for x, z in outline], .062, g.rgb("C4ECD4"), WHITE, sides=6)
    g.trace(glyph, [(-.25, 0, -.16), (0, 0, .13), (.25, 0, -.16)],
            .05, g.rgb("C4ECD4"), WHITE, sides=5)
    return {"rune_swirl": spiral, "rune_glyph": glyph}


KITS = {
    "starfall_armillary": (starfall, (0, 0, 9.2), (16, 35, 16), 33),
    "lunar_refinery": (refinery, (0, 0, 3.1), (12, 22, 13), 19),
    "moon_ore": (ore, (0, 0, .65), (3, 6, 4), 4.3),
    "comet_radar": (comet, (0, 0, 6), (9, 20, 8), 20),
    "comet_impact": (impact, (0, 0, 0), (4, 12, 15), 17),
    "rune_swirl": (rune, (1.4, 0, 0), (7, 17, 13), 15.8),
}


def build(preview=False):
    mesh_tools.PREVIEWS = mesh_tools.ROOT / "build/screenshots/phase15/agent5"
    for key, (model, target, camera, width) in KITS.items():
        mesh_tools.clear()
        for name, sculpt in model().items():
            obj = sculpt.object(name, name.endswith("_light") or name.startswith("rune_"))
            if preview and name == "rune_glyph":
                obj.location = Vector((5, 0, 1.0))
            obj.data.calc_loop_triangles()
            assert len(obj.data.loop_triangles) <= 2600, name
            if not preview:
                mesh_tools.bake(obj, "phase15", name)
                raw = HERE.parent / "trees" / "mesh-data" / "phase15" / f"{name}.luau"
                runtime = mesh_tools.ROOT / "src/shared/Mesh/Data/phase15"
                if name.startswith("rune_") or name == "moon_ore":
                    runtime.mkdir(parents=True, exist_ok=True)
                    contents = raw.read_text(encoding="ascii")
                    if name == "moon_ore":
                        contents = contents.replace("version = 1,", "version = 1,\n\tflatShaded = true,")
                    (runtime / raw.name).write_text(contents, encoding="ascii", newline="\n")
                if not name.startswith("rune_") and name != "moon_ore":
                    directory = HERE / "mesh-data"
                    directory.mkdir(parents=True, exist_ok=True)
                    raw.replace(directory / raw.name)
                else:
                    raw.unlink()
        if preview:
            mesh_tools.render(key, target, camera, width, (840, 680))
        else:
            mesh_tools.save("phase15", key)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--preview", action="store_true")
    build(parser.parse_args(sys.argv[sys.argv.index("--") + 1:]).preview)
