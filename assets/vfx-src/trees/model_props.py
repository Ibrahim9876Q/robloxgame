"""Headless Blender kit for district props and floating sign surrounds."""

import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from mesh_tools import Sculpt, TAU, bake, blend, clear, render, rgb, save
from model_trees import pendant

from mathutils import Vector

INK, SHALE, CUT, METAL, IVORY = map(rgb, ("302E45", "6C687F", "A89EB3", "E3D3BE", "FFF5E6"))
ETCH = rgb("C6BFDE")


def bar(mesh, a, b, width, depth, dark=INK, light=METAL, sides=8):
    span = Vector(b)-Vector(a)
    mesh.tube([Vector(a) + span*t for t in (0, 0.10, 0.88, 1)],
              [(width*x, depth*x) for x in (0.76, 1, 0.92, 0.73)], sides, dark, light, math.pi/8)


def arch_beam(mesh, path, width, thickness, dark=INK, bright=METAL):
    mesh.rings([(x, 0, z) for x, z in path],
               [(thickness*f, width*f) for f in (.50, 1, 1, 1, 1, 1, .50)], 8,
               lambda i, j: blend(dark, bright, .53 + .28*math.sin(j*2.2)), math.pi/8,
               frame=Vector((0, 1, 0)))


def pillars(mesh, x, height):
    y = 0
    mesh.stone(0.58, 1.16, INK, CUT, (x, y, -0.27), 8, 1.20)
    mesh.stone(0.50, 0.91, SHALE, METAL, (x, y, 0.08), 8, 1.17)
    mesh.tube([(x, y, 0.34), (x*.99, y, height*.34), (x*.97, y, height*.80), (x*.94, y, height)],
              [(0.82, .76), (.64, .63), (.61, .61), (.65, .65)], 8, INK, METAL, math.pi/8)
    for z in (0.65, height*.72):
        mesh.stone(0.31, 0.77, SHALE, METAL, (x*(0.99 if z < 1 else 0.96), y, z), 8)
    for side in (-1, 1):
        mesh.gem((x, side*.65, 2.62), (x*.96, side*.65, height*.73), .15, 5, CUT, IVORY, .55)


def gate(cosmic=False):
    mesh = Sculpt()
    for side in (-1, 1):
        pillars(mesh, side*7.14, 8.92 if cosmic else 10.15)
    if cosmic:
        arch_beam(mesh, [(-8.26, 7.79), (-6.96, 8.68), (-4.60, 10.30), (0, 10.98),
                         (4.6, 10.30), (6.96, 8.68), (8.26, 7.79)], .67, .96, INK, CUT)
        for side in (-1, 1):
            bar(mesh, (side*7.64, 0, 8.65), (side*5.73, 0, 11.08), .31, .46, INK, SHALE)
    else:
        arch_beam(mesh, [(-9.85, 11.50), (-8.45, 10.70), (-5.70, 10.35), (0, 10.37),
                         (5.70, 10.35), (8.45, 10.70), (9.85, 11.50)], .58, 1.02, INK, METAL)
        arch_beam(mesh, [(-8.77, 8.40), (-7, 8.46), (-4.82, 8.46), (0, 8.46),
                         (4.82, 8.46), (7, 8.46), (8.77, 8.40)], .32, .64, INK, CUT)
    mesh.plate([(-.75, 9.4), (-.55, 8.84), (0, 8.49), (.55, 8.84), (.75, 9.4),
                (.58, 10.14), (0, 10.45), (-.58, 10.14)], .51, SHALE, CUT)
    return mesh


def lantern():
    mesh = Sculpt()
    mesh.stone(.48, .98, INK, CUT, (0, 0, -.23))
    mesh.stone(.48, .69, SHALE, METAL, (0, 0, .06))
    bar(mesh, (0, 0, .24), (0, 0, 4.22), .37, .37, INK, METAL)
    mesh.stone(.39, .89, INK, METAL, (0, 0, 3.94))
    for i in range(6):
        angle = i * TAU / 6
        x, y = math.cos(angle), math.sin(angle)
        bar(mesh, (x*.67, y*.67, 4.24), (x*.76, y*.76, 5.29), .061, .063)
    mesh.tube([(0, 0, z) for z in (5.22, 5.34, 5.49, 5.83, 6.04)],
              [.78, 1.15, 1.07, .27, .11], 8, INK, METAL, math.pi/8)
    return mesh


def bench():
    mesh = Sculpt()
    for x in (-1.73, 1.73):
        mesh.stone(.26, .53, INK, CUT, (x, -.05, -.22), 8, 1.50)
        bar(mesh, (x, -.05, -.06), (x, -.05, 1.27), .28, .53, SHALE, METAL)
        bar(mesh, (x, .55, .6), (x, .82, 2.57), .21, .20, INK, CUT)
        bar(mesh, (x, -.81, 1.61), (x, .82, 1.64), .18, .15, SHALE, METAL)
    for y in (-.61, -.30, .01, .32, .63):
        bar(mesh, (-2.72, y, 1.26), (2.72, y, 1.26), .15, .14, INK, METAL, 6)
    for z in (1.68, 1.99, 2.30):
        bar(mesh, (-2.68, .71+(z-1.68)*.15, z), (2.68, .71+(z-1.68)*.15, z), .12, .14, SHALE, METAL, 6)
    return mesh


def guardian():
    mesh = Sculpt()
    mesh.stone(.66, 2.30, INK, CUT, (0, 0, -.32))
    mesh.stone(1.24, 1.82, INK, METAL, (0, 0, .14))
    mesh.stone(.36, 2.05, SHALE, METAL, (0, 0, 1.23))
    mesh.tube([(0, .16, z) for z in (1.49, 2.28, 4.04, 5.22, 5.64)],
              [(1.24, .88), (1.17, .77), (.86, .58), (1.44, .58), (.56, .47)], 9, INK, CUT)
    mesh.tube([(0, 0, z) for z in (5.49, 5.85, 6.20, 6.74, 7.29, 7.45)],
              [(.46, .42), (.69,.61), (.82,.62), (.94,.64), (.68,.56), (.32,.31)], 9, INK, METAL)
    for side in (-1, 1):
        mesh.gem((side*.68, -.18, 6.15), (side*1.38, -.07, 7.53), .44, 6, SHALE, CUT, 0.50)
        bar(mesh, (side*1.25, .06, 5.26), (side*1.19, -.57, 3.82), .39, .37, INK, CUT)
        bar(mesh, (side*1.19, -.57, 3.82), (side*.54, -.91, 4.02), .32, .33, SHALE, METAL)
        mesh.plate([(side*.14, 6.52), (side*.25, 6.34), (side*.62, 6.40), (side*.68, 6.65)],
                   .05, SHALE, IVORY, y=-.60)
    mesh.gem((0, -.60, 4.38), (0, -.68, 5.54), .63, 8, INK, ETCH, .33)
    return mesh


def crag():
    mesh = Sculpt()
    for x, y, z, r, h in [(-3.8, .4, -.29, 2.1, 2.9), (0, 0, -.47, 3.7, 3.4), (3.09, -.45, -.34, 2.85, 3.95),
                          (1.17, 1.60, -.39, 2.1, 5.10), (-1.65, -1.42, -.27, 2.6, 3.2)]:
        mesh.stone(h, r, INK, CUT, (x, y, z), 8, .73)
    for x, y, z, tilt, height, width in [(0,.5,1.6,.8,6.57,1.20), (-2.8,.49,1.05,-.88,5.45,1.05),
                                        (3.58,-.5,1.77,1.0,5.21,1.13), (-1.6,-1.06,1.40,-.3,3.66,.58),
                                        (2.20,-1.7,1.1,.68,3.59,.66), (1.40,2.1,1.85,-.41,4.44,.74),
                                        (-3.82,1.15,1.2,-.38,2.4,.52), (-.70,1.43,1.2,-.32,3.63,.73)]:
        mesh.gem((x, y, z), (x+tilt, y-.52, z+height), width, 7, SHALE, IVORY)
    return mesh


def ruin():
    mesh = Sculpt()
    for side, height in [(-1, 8.8), (1, 6.98)]:
        pillars(mesh, side*5.13, height)
        bar(mesh, (side*5.12, 0, height), (side*2.44, -.11, height+1.86), 1.02, .82, INK, CUT)
        mesh.gem((side*3.9, -.45, height*.81), (side*2.86, -.39, height*1.06), .47, 6, SHALE, ETCH)
    return mesh


def banner_pole():
    mesh = Sculpt()
    mesh.stone(.51, .68, INK, CUT, (-.99, 0, -.19))
    mesh.stone(.35, .44, SHALE, METAL, (-.99, 0, .15))
    bar(mesh, (-.99, 0, .33), (-.99, 0, 7.51), .19, .19, INK, METAL)
    bar(mesh, (-1.42, 0, 7.11), (2.35, 0, 7.11), .13, .13, INK, METAL)
    mesh.gem((-.99, 0, 7.26), (-.99, 0, 7.93), .27, 8, CUT, IVORY)
    return mesh


def banner_cloth():
    mesh = Sculpt()
    # Root is the hinge on the crossbar. The cave in the hem makes two pennant tips.
    rows = 15
    columns = 11
    for row in range(rows):
        t = row/(rows-1)
        for column in range(columns):
            u = column/(columns-1)
            x = (2*u-1) * (1.27 - 0.20*t)
            y = math.sin(u*TAU*1.5+t*.8) * (.035 + .21*t)
            z = -3.40*t + t**5 * max(0, .56*(1-abs(u-.5)*5))
            emblem = abs(u-.5)/.32 + abs(t-.46)/.27
            gold = min(u, 1-u) < .09 or .83 <= emblem <= 1.10 or emblem < .25
            mesh.vertex((x, y, z), blend(CUT if gold else INK, IVORY if gold else METAL,
                                         .47+.33*math.sin(u*TAU*1.5+t)))
    for row in range(rows-1):
        for j in range(columns-1):
            a = row*columns+j
            mesh.quad(a+columns, a+columns+1, a+1, a)
    return mesh


def board_arch():
    mesh = Sculpt()
    arch_beam(mesh, [(-1.16,.06), (-.88,.20), (-.53,.52), (0,.79), (.53,.52), (.88,.20), (1.16,.06)],
              .14, .54, INK, METAL)
    arch_beam(mesh, [(-1.06,-.07), (-.77,.05), (-.47,.34), (0,.59), (.47,.34), (.77,.05), (1.06,-.07)],
              .10, .42, INK, CUT)
    for side in (-1, 1):
        mesh.gem((side*.80, 0, .14), (side*1.17, 0, .42), .19, 8, SHALE, IVORY, .32)
    return mesh


def board_wing():
    mesh = Sculpt()
    mesh.plate([(-.34,-.1), (.53,-.05), (.81,.21), (.73,.58), (1.0,.93), (.51,1.05),
                (.31,.79), (.04,.66), (-.105,.46)], .68, INK, METAL)
    for side in (-1, 1):
        mesh.plate([(.34,.25), (.46,.39), (.52,.70), (.67,.89), (.44,.76), (.24,.53)],
                   .044, SHALE, IVORY, y=side*.35)
        mesh.gem((.15, side*.36, .18), (.49, side*.36, .61), .12, 7, SHALE, CUT, .64)
    return mesh


def board_inlay():
    mesh = Sculpt()
    path = [(-1.12,.06), (-.88,.20), (-.53,.52), (0,.79), (.53,.52), (.88,.20), (1.12,.06)]
    for side in (-1, 1):
        mesh.rings([(x, side*y, z) for (x, z), y in zip(path, (.276,.516,.516,.516,.516,.516,.276))],
                   [(.024, .018)] * len(path), 8,
                   lambda i, j: blend(ETCH, IVORY, .56 + .32*math.sin(j*2.7)), math.pi/8,
                   frame=Vector((0, 1, 0)))
    return mesh


def board_crest():
    mesh = Sculpt()
    mesh.plate([(-.87,-.20), (-.68,-.57), (0,-.88), (.68,-.57), (.87,-.20), (.99,.50),
                (.52,.37), (0,.94), (-.52,.37), (-.99,.50)], .77, INK, METAL)
    for sign in (-1, 1):
        mesh.plate([(-.63,-.32), (0,-.60), (.63,-.32), (.70,.26), (0,.57), (-.70,.26)],
                   .12, INK, SHALE, y=sign*.39)
        for side in (-1, 1):
            mesh.gem((side*.51, sign*.42, -.34), (side*.66, sign*.42, .31), .13, 6, CUT, IVORY, .54)
    return mesh


def board_plinth():
    mesh = Sculpt()
    # Normalized envelope, centered for adjustable ground-inset course depth.
    for z, w, depth, across in [(-.52, .98, .87, 0), (-.24, 1, 1, -.11), (-.07, .93, .87, -.04),
                                (.14, .88, .78, .04), (.35, .82, .68, .09)]:
        poly = [(-w,-.10),(-.93*w,-.49),(.93*w,-.49),(w,-.10),(w,.14),(.93*w,.49),(-.93*w,.49),(-w,.14)]
        mesh.plate([(x, h*.35+z) for x, h in poly], depth, INK, METAL, y=across)
    return mesh


ASSETS = {
    "torii": gate, "arch_gate": lambda: gate(True), "lantern_post": lantern, "bench": bench,
    "guardian": guardian, "crag": crag, "ruin": ruin, "banner_pole": banner_pole, "banner_cloth": banner_cloth,
    "board_arch": board_arch, "board_wing": board_wing, "board_crest": board_crest, "board_plinth": board_plinth,
    "board_inlay": board_inlay,
}


def add(name, at=(0, 0, 0), scale=(1,1,1), rotation=0, tint=None):
    sculpt = ASSETS[name]()
    if not 200 <= len(sculpt.faces) <= 1500:
        raise ValueError(f"{name}: {len(sculpt.faces)} triangles outside the prop budget")
    if tint:
        tint = rgb(tint)
        sculpt.colors = [tuple(round(a*b/255) for a, b in zip(pigment, tint)) for pigment in sculpt.colors]
    obj = sculpt.object(name, name == "board_inlay")
    obj.location, obj.scale, obj.rotation_euler.z = at, scale, rotation
    return obj


def preview():
    clear()
    add("torii", (-11, 0, 0), tint="ED8788")
    add("arch_gate", (11, 0, 0), tint="A8DEE6")
    add("lantern_post", (-3.1, -6, 0))
    add("lantern_post", (3.1, -6, 0))
    for x in (-3.1, 3.1):
        glass = pendant(rgb("FFD795")).object("Lantern insert", True)
        glass.location, glass.scale = (x, -6, 4.78), (1.85, 1.85, 1.5)
    render("props-entrances", (0, 0, 5), (0, -41, 17), 49, (1800, 815))
    clear()
    add("ruin", (-15, 0, 0))
    add("guardian", (-2.7, 0, 0), tint="E0CCF0")
    add("crag", (9.3, 0, 0), tint="A7EDF5")
    add("banner_pole", (20.3, 0, 0))
    add("banner_cloth", (21, 0, 7.11), tint="ED8788")
    add("bench", (2, -5, 0))
    render("props-courtyard", (2.2, 0, 4), (0, -42, 22), 50, (1840, 840))
    render("props-courtyard-side", (2.2, 0, 4), (16, 44, 26), 51, (1840, 840))
    clear()
    add("board_arch", (0, 0, 6.91), (7.8, 1.3, 3.75), tint="F0C4DC")
    add("board_inlay", (0, 0, 6.91), (7.8, 1.3, 3.75), tint="FF92CB")
    add("board_crest", (0, -.26, 9.2), (2, 1, 1.6), tint="F2C0DF")
    add("board_wing", (7.48, 0, .68), (1.62, 1.1, 6.50))
    add("board_wing", (-7.48, 0, .68), (1.62, 1.1, 6.50), math.pi)
    add("board_plinth", (0, 0, 0), (9.55, 3, 1))
    for x in (-8.35, 8.35):
        gem = pendant(rgb("F9A5D5")).object("Corner gem", True)
        gem.location, gem.scale = (x, -.55, 6.30), (.83, .55, .92)
    face = Sculpt()
    face.plate([(-7.5,.67), (7.5,.67), (7.5,6.44), (-7.5,6.44)], .12, rgb("222239"), rgb("3B3252"), y=-.35)
    face.object("Reserved UI face volume")
    render("props-board-frame", (0, 0, 5), (1.5, -32, 10), 23, (1500, 1050))


def export():
    for name in ASSETS:
        clear()
        obj = add(name)
        save("props", name)
        bake(obj, "propkit", name)


if __name__ == "__main__":
    mode = sys.argv[sys.argv.index("--")+1]
    {"preview": preview, "export": export}[mode]()
