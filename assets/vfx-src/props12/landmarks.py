"""Pale Hollow civic fixtures, runic station and lift assets."""

import math
from mathutils import Vector

from geometry import (
    Sculpt, TAU, INK, STONE, EDGE, METAL, BRASS, LIGHT, WHITE, ICE,
    arc, box, diamond, lathe, line, trace, stone_pier, rgb,
)


def lantern():
    body, glow = Sculpt(), Sculpt()
    lathe(body, (0, 0, 0), [(-.03, .86), (.03, 1.12), (.27, 1.04), (.38, .68)], 8)
    lathe(body, (0, 0, 0), [(.33, .47), (.50, .49), (.61, .31), (2.32, .225), (2.53, .42)], 8, METAL, BRASS)
    lathe(body, (0, 0, 0), [(2.43, .46), (2.52, .84), (2.64, .91), (2.72, .64)], 8)
    for i in range(4):
        a = (i + .5) * TAU / 4
        x, y = math.cos(a), math.sin(a)
        trace(body, [(x * r, y * r, z) for r, z in ((.64, 2.67), (.72, 2.83), (.64, 3.36), (.52, 3.57))],
              .055, METAL, BRASS, 6)
    lathe(body, (0, 0, 0), [(3.40, .61), (3.51, 1.07), (3.63, .98), (3.86, .52), (3.98, .13)], 8, METAL, BRASS)
    lathe(body, (0, 0, 0), [(3.85, .21), (3.93, .23), (4.04, .11), (4.06, .065)], 8, INK, EDGE)
    lathe(glow, (0, 0, 0), [(2.68, .31), (2.81, .46), (3.29, .46), (3.52, .25)], 8, LIGHT, WHITE)
    return {"body": body, "glass": glow}


def seal():
    body, ink = Sculpt(), Sculpt()
    arc(body, (0, 0, -.018), 4.96, .61, .092, 0, TAU, 48, INK, EDGE)
    arc(ink, (0, 0, .036), 5.07, .12, .035, 0, TAU, 36, LIGHT, WHITE)
    for i in range(8):
        angle = i * TAU / 8
        c, s = math.cos(angle), math.sin(angle)
        wide = .23 if i % 2 == 0 else .12
        outer, inner = 4.88, 4.12 if i % 2 == 0 else 4.45
        trace(ink, [(c * r - s * t, s * r + c * t, .052)
                    for r, t in ((outer, 0), ((outer + inner) / 2, wide), (inner, 0), ((outer + inner) / 2, -wide), (outer, 0))],
              .028, LIGHT, WHITE, 4)
    for i in range(4):
        a = i * TAU / 4 + .1
        arc(ink, (0, 0, .04), 4.65, .055, .036, a, math.pi / 2 - .2, 7, LIGHT, WHITE)
    return {"body": body, "inlay": ink}


def shrine_arch():
    body, inlay = Sculpt(), Sculpt()
    for side in (-1, 1):
        x = side * 9.5
        box(body, (x, 0, .27), (2.44, 2.49, .54))
        lathe(body, (x, 0, 0), [(.51, 1.02), (.87, .91), (1.35, .81), (11.63, .77),
                                (11.8, 1.08), (12.25, 1.08)], 8)
    for i in range(11):
        start = math.pi * (i + .04) / 11
        sweep = math.pi * .92 / 11
        stone, trim = Sculpt(), Sculpt()
        arc(stone, (0, 0, 12 / .68), 9.5, 1.75, 1.85, start, sweep, 4, INK, EDGE, True)
        arc(trim, (0, .94, 12 / .68), 9.55, .13, .10, start + .044, sweep - .088, 3, LIGHT, WHITE, True)
        for dest, source in ((body, stone), (inlay, trim)):
            first = len(dest.vertices)
            dest.clone_into(source)
            for j in range(first, len(dest.vertices)):
                x, y, z = dest.vertices[j]
                dest.vertices[j] = (x, y, z * .68)
    diamond(body, (0, .98, 18.51), 1.28, 1.37, .26, METAL, BRASS)
    diamond(inlay, (0, 1.15, 18.51), .43, .62, .083, LIGHT, WHITE)
    return {"body": body, "inlay": inlay}


def altar():
    body, dial = Sculpt(), Sculpt()
    lathe(body, (0, 0, 0), [(-.03, 10.61), (.02, 11), (.32, 11), (.38, 10.46),
                            (.46, 10.32), (.57, 10.32), (.65, 9.37), (.76, 9.19)], 44, even_top=True)
    lathe(body, (0, -5.95, .75), [(0, 2.13), (.13, 2.49), (.47, 2.49), (.60, 1.62),
                                   (1.37, 1.48), (1.60, 2.03), (1.77, 2.04)], 16, INK, EDGE)
    arc(dial, (0, 0, .778), 9.08, .18, .064, 0, TAU, 44, LIGHT, WHITE)
    for i in range(12):
        angle = i * TAU / 12
        r1, r2 = (6.94, 8.24) if i % 3 == 0 else (7.71, 8.18)
        c, s = math.cos(angle), math.sin(angle)
        trace(dial, [(c * r1, s * r1, .82), (c * r2, s * r2, .82)], .065, LIGHT, WHITE, 4)
        if i % 3 == 0:
            # A recessed-looking four-point mark at each quarter of the dial.
            trace(body, [(c * r - s * t, s * r + c * t, .78)
                         for r, t in ((6.7, 0), (5.98, .45), (5.26, 0), (5.98, -.45), (6.7, 0))],
                  .029, STONE, EDGE, 4)
    arc(dial, (0, -5.95, 2.55), 1.74, .14, .065, 0, TAU, 20, LIGHT, WHITE)
    return {"body": body, "inlay": dial}


def rune_pillar():
    body, inlay = Sculpt(), Sculpt()
    box(body, (0, 0, .97), (2.95, 2.95, .44))
    box(body, (0, 0, 1.24), (2.58, 2.58, .20), METAL, BRASS)
    body.tube([(0, 0, z) for z in (1.31, 1.6, 7.47, 7.68)], [1.00, .98, .91, 1.04],
              8, INK, EDGE, math.pi / 8)
    box(body, (0, .94, 4.55), (1.36, .25, 5.38), rgb("111A2A"), STONE)
    box(body, (0, 0, 7.81), (2.64, 2.64, .29), METAL, BRASS)
    lathe(body, (0, 0, 0), [(7.96, .82), (8.14, .87), (8.26, 1.18),
                            (8.48, 1.33), (8.57, 1.34), (8.59, 1.05)], 16, METAL, BRASS)
    for side in (-1, 1):
        line(body, (side * .62, 1.055, 2.13), (side * .62, 1.055, 6.99), .037, METAL, BRASS)
    for i, h in enumerate((3.1, 4.5, 5.9)):
        points = ((-.25, -.22), (0, .24), (.25, -.22))
        trace(inlay, [(x, 1.084, h + z * (-1 if i == 1 else 1)) for x, z in points], .052, LIGHT, WHITE)
    lathe(inlay, (0, 0, 0), [(8.583, 1.04), (8.66, 1.03)], 12, LIGHT, WHITE)
    return {"body": body, "inlay": inlay}


def rune_crystal():
    main, facets = Sculpt(), Sculpt()
    main.gem((-.35, .08, 3.56), (.43, -.12, 8.23), 1.08, 6, rgb("809DBA"), WHITE, .88, .15)
    for side, tip in ((-1, 9.65), (1, 9.23)):
        facets.gem((side * .89, .03, 5.54), (side * 1.34, -.29 * side, tip),
                   .65, 5, rgb("536984"), ICE, .87, .33)
    return {"core": main, "facets": facets}


def altar_court():
    m = Sculpt()
    lathe(m, (0, 0, 0), [(-.38, 14.78), (-.19, 15), (.043, 15), (.14, 14.62)], 48, even_top=True)
    return {"body": m}


def portal(prismatic=False):
    body, inlay = Sculpt(), Sculpt()
    for i in range(14):
        angle = i * TAU / 14 + TAU / 28
        arc(body, (0, 0, 7.5), 6.40, 1.52, 2.00, angle - .209, .418, 4,
            INK, EDGE, True)
        pigment = rgb(("F24F79", "D8F6FF", "FFBEA1")[i % 3]) if prismatic else WHITE
        arc(inlay, (0, 1.015, 7.5), 6.04, .19, .095, angle - .151, .302, 4,
            pigment if prismatic else LIGHT, pigment, True)
        if i % 2 == 0:
            p = (math.cos(angle) * 6.69, 1.015, 7.5 + math.sin(angle) * 6.69)
            diamond(body, p, .26, .29, .16, METAL, BRASS)
    return {"inlay": inlay} if prismatic else {"body": body, "inlay": inlay}


def lift_guard():
    stone, inlay = Sculpt(), Sculpt()
    for side in (-1, 1):
        box(stone, (side * 7.60, -.06, 1.45), (.65, 15.9, 3.10), INK, STONE)
        box(stone, (side * 7.60, -.06, 2.90), (.70, 15.9, .23), STONE, EDGE)
        for i in range(6):
            y = 6.35 - i * 2.56
            box(inlay, (side * 7.60, y, 3.04), (.14, 1.46, .09), LIGHT, WHITE)
            box(stone, (side * 7.60, y - .84, 1.55), (.72, .31, 2.73), INK, EDGE)
    box(stone, (0, -7.6, 1.45), (15.6, .65, 3.10), INK, STONE)
    return {"body": stone, "inlay": inlay}


def lift_column():
    m = Sculpt()
    # Unit height and independent radius so the same mesh spans both storeys.
    lathe(m, (0, 0, 0), [(-.5, 1), (.5, 1)], 16, rgb("7888A4"), ICE)
    return {"beam": m}


def lift_threshold():
    m = Sculpt()
    for i in range(8):
        arc(m, (0, 0, 0), 7.16, .31, .098, i * TAU / 8 + .045, TAU / 8 - .09, 5,
            LIGHT, WHITE)
    return {"inlay": m}


def portal_horizon():
    m = Sculpt()
    # Recessed face with a subtle pigment falloff toward the center.
    m.rings([(0, 0, -.5), (0, 0, -.2), (0, 0, .5), (0, 0, .5125)],
            [(.48, .48), (.5, .5), (.48, .48), (.32, .32)], 40,
            lambda i, j: rgb(("7A82A1", "CFD1EF", "D9E9FF", "7C7290")[i]),
            frame=Vector((1, 0, 0)))
    return {"body": m}


def portal_stairs():
    body, inlay = Sculpt(), Sculpt()
    for index in range(1, 7):
        height, depth = index * .53, 9.32 - (index - 1) * 1.43
        box(body, (0, depth, height / 2), (8.4, 1.43, height), INK, EDGE, .10)
        line(inlay, (-4.025, depth + .74, height - .04),
             (4.025, depth + .74, height - .04), .054, LIGHT, WHITE)
    landing = 9.32 - 5.5 * 1.43 - 2.7 / 2
    box(body, (0, landing, 1.59), (8.4, 2.7, 3.18), INK, STONE)
    for side in (-1, 1):
        x = side * 3.7
        line(inlay, (x, landing - 1.18, 3.195), (x, landing + 1.18, 3.195), .044,
             LIGHT, WHITE, 4)
    for side in (-1, 1):
        x = side * 4.13
        trace(body, [(x, 9.50, 2.06), (x, 7.9, 2.66), (x, 3.6, 4.30), (x, 1.95, 4.90)],
              .12, INK, EDGE)
        for depth, top in ((9.5, 2.12), (1.96, 4.82)):
            line(body, (x, depth, top - 1.65), (x, depth, top), .108, INK, EDGE)
    return {"body": body, "inlay": inlay}


def rift_stairs():
    body, inlay = Sculpt(), Sculpt()
    for step in range(1, 5):
        box(body, (0, -2.1 - step * .5, step * .21), (18, 19 - step * 3, step * .42), INK, EDGE, .16)
        line(inlay, (-8.625, 7.3 - step * 2, step * .42 + .025),
             (8.625, 7.3 - step * 2, step * .42 + .025), .051, LIGHT, WHITE)
        for side in (-1, 1):
            x, y, z = side * 7.66, 7.3 - step * 2, step * .42 + .026
            trace(inlay, [(x - side * .36, y, z), (x, y - .31, z), (x + side * .36, y, z)],
                  .042, LIGHT, WHITE, 4)
    return {"body": body, "inlay": inlay}


def aura_dial():
    body, inlay = Sculpt(), Sculpt()
    lathe(body, (0, 0, 0), [(0, 5.62), (.08, 6), (.31, 6), (.40, 5.65),
                             (.47, 5.52), (.58, 5.37), (.63, 5.04)], 36, even_top=True)
    arc(inlay, (0, 0, .637), 4.98, .13, .033, 0, TAU, 30, LIGHT, WHITE)
    arc(inlay, (0, 0, .66), 2.55, .11, .055, 0, TAU, 24, LIGHT, WHITE)
    for i in range(12):
        angle = i * TAU / 12
        axis = math.cos(angle), math.sin(angle)
        line(inlay, (*[v * 3.96 for v in axis], .668), (*[v * 4.52 for v in axis], .668),
             .08 if i % 3 == 0 else .045, LIGHT, WHITE, 4)
    for sign in (-1, 1):
        line(inlay, (-1.36, sign * -1.36, .71), (1.36, sign * 1.36, .71), .055, LIGHT, WHITE, 4)
    return {"body": body, "inlay": inlay}


def aura_orbit():
    m = Sculpt()
    for i in range(12):
        arc(m, (0, 0, 0), 18.5, .24, .08, i * TAU / 12 + .02, TAU / 12 - .04, 4,
            STONE, EDGE)
    return {"body": m}


def monument():
    body, inlay = Sculpt(), Sculpt()
    box(body, (0, 0, -.70), (12.6, 12.3, 1.4), INK, STONE, .28)
    lathe(body, (0, 0, 0), [(0, 5.41), (.12, 5.6), (.43, 5.6), (.5, 5.05),
                             (.58, 4.88), (.74, 4.85), (.81, 4.58)], 20, even_top=True)
    for side in (-1, 1):
        body.clone_into(stone_pier(9.42, 1.6), (side * 3.42, .1, .75))
        line(inlay, (side * 3.45, 1.02, 1.34), (side * 3.45, 1.02, 4.91), .076, LIGHT, WHITE)
    box(body, (0, -.03, 9.96), (9.65, 2.88, .73), INK, EDGE, .255)
    box(body, (0, .99, 7.58), (18.8, .66, 5.4), rgb("111721"), STONE, .2)
    for side in (-1, 1):
        h = 7.58 + side * 2.76
        box(body, (0, .99, h), (19.42, .92, .38), STONE, EDGE, .13)
        line(inlay, (-8.78, 1.47, h), (8.78, 1.47, h), .044, ICE, WHITE)
        diamond(inlay, (side * 9.05, 1.38, 7.58), .41, .68, .11, ICE, WHITE)
    for i in range(4):
        arc(inlay, (0, 0, .832), 4.70, .18, .067, i * TAU / 4 + .13, TAU / 4 - .26, 11,
            ICE, WHITE)
    return {"body": body, "inlay": inlay}


def crown():
    body, edge = Sculpt(), Sculpt()
    body.rings([(-.33, 0, -4.15), (-.15, 0, -1), (.19, 0, 2.19), (.88, -.38, 5.21)],
               [(.015, .015), (3.16, 2.75), (1.69, 1.47), (.015, .015)], 6,
               lambda i, j: rgb(("53779F", "77AED9", "C1ECFF", "E3F4FF")[i] if j % 2 == 0
                                else ("5C81B2", "426696", "7FB2E8", "AFE4FA")[i]), math.pi / 6)
    for index in (7, 9, 11):
        a, b = body.vertices[index], body.vertices[index + 6]
        line(edge, a, b, .038, ICE, WHITE)
    return {"body": body, "inlay": edge}


def shard():
    m = Sculpt()
    m.rings([(0, 0, 0), (-.03, .012, .18), (.012, 0, .71), (.16, -.09, 1)],
            [(.12, .12), (.46, .45), (.43, .39), (.025, .025)], 6,
            lambda i, j: rgb(("77899C", "A9C0D4", "C5E1EF", "FFFFFF")[i] if j % 2 == 0
                             else ("566877", "7A94AB", "A2BBD2", "E2F2FF")[i]), math.pi / 6)
    return {"body": m}
