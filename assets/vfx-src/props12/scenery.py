"""Small district props using the widths and footing positions of the map slots."""

import math

from geometry import (
    Sculpt, TAU, INK, STONE, EDGE, METAL, BRASS, LIGHT, WHITE, ICE,
    arc, box, diamond, lathe, line, trace, rgb,
)


def fence():
    m = Sculpt()
    for side in (-1, 1):
        x = side * 3.12
        box(m, (x, 0, 1.10), (.54, .61, 2.74), METAL, BRASS)
        lathe(m, (x, 0, 0), [(2.23, .39), (2.48, .49), (2.67, .33)], 6, METAL, BRASS)
    for z in (1.05, 2.15):
        trace(m, [(-3.61, 0, z), (-2.37, 0, z - .04), (2.37, 0, z - .04), (3.61, 0, z)],
              .159, METAL, BRASS, 5)
    for x in (-1.58, 0, 1.58):
        line(m, (x, .015, .64), (x, .015, 2.24), .07, METAL, BRASS)
    return {"body": m}


def wall():
    m = Sculpt()
    for i in range(3):
        x = 2.42 * (i - 1)
        box(m, (x, 0, .51), (2.46, 1.42, 1.30), INK, STONE, .15)
    box(m, (0, 0, 1.41), (7.68, 1.70, .49), STONE, EDGE, .17)
    for side in (-1, 1):
        box(m, (side * 3.08, 0, .89), (.84, 1.91, 1.98), INK, EDGE, .15)
    line(m, (-2.50, .855, 1.46), (2.50, .855, 1.46), .045, METAL, BRASS)
    return {"body": m}


def stairs():
    m = Sculpt()
    for i in range(1, 4):
        z = i * .16 - .1
        depth = 2.35 - i * 1.2
        box(m, (0, depth, z), (5.65, 1.22, i * .32 + .2), INK, EDGE, .16)
        line(m, (-2.5, depth + .56, z + i * .16 + .078),
             (2.5, depth + .56, z + i * .16 + .078), .032, METAL, BRASS)
    for side in (-1, 1):
        box(m, (side * 2.91, 0, .31), (.45, 3.76, .72), STONE, EDGE)
    return {"body": m}


def crate():
    m = Sculpt()
    for x, y, z, w, d, h in ((-.56, -.06, 1.16, 2.91, 2.75, 2.47), (1.61, -.41, .66, 1.71, 1.68, 1.43)):
        box(m, (x, y, z), (w, d, h), METAL, BRASS, .18)
        box(m, (x, y, z + .5 * h), (w + .1, d + .16, .21), INK, STONE, .10)
        for u in (-.35, .35):
            for v in (-.505, .505):
                trace(m, [(x + u * w, y + v * d, z + h * f) for f in (-.45, -.34, .42, .5)],
                      .079, METAL, BRASS)
        diamond(m, (x, y + d * .51, z), w * .25, h * .36, .12, INK, EDGE)
    return {"body": m}


def barrels():
    m = Sculpt()
    for side, s in ((-1, 1), (1, .7)):
        x, y = side * 1.08, -side * .27
        lathe(m, (x, y, 0), [(h * s, r * s) for h, r in
              ((-.09, .90), (.06, .96), (.52, 1.14), (1.47, 1.17), (2.23, .98), (2.43, .91))],
              12, METAL, BRASS)
        for height in (.49, 1.91):
            lathe(m, (x, y, 0), [(s * (height - .07), 1.155 * s),
                                  (s * (height + .07), 1.155 * s)], 12, INK, EDGE)
    return {"body": m}


def fungus(cluster=False):
    body, caps = Sculpt(), Sculpt()
    if cluster:
        layout = [(math.sin(i * TAU / 5) * (4.15 + i % 2 * .53),
                   -math.cos(i * TAU / 5) * (4.15 + i % 2 * .53),
                   2.6 + (i * 7 % 4) * .74, 1.50) for i in range(5)]
    else:
        layout = [(.99 * i, -.53 * i, 1.3 + (1 - abs(i)) * .7 + i * .24, .7 + .31 * (i == 0))
                  for i in (-1, 0, 1)]
    for i, (x, y, h, wide) in enumerate(layout):
        lean = .21 * (-1 if i % 2 else 1)
        body.tube([(x, y, -.12), (x, y, h * .32), (x + lean, y + .13, h)],
                  [.25, .17, .095], 7, INK, EDGE, 0, .05)
        lathe(caps, (x + lean, y + .13, h), [(-.13 * h, .29 * wide), (-.06 * h, .84 * wide),
              (.014 * h, wide), (.15 * h, .72 * wide), (.21 * h, .19 * wide)],
              10, rgb("7584A4"), ICE)
    return {"body": body, "caps": caps}


def rune():
    body, ink = Sculpt(), Sculpt()
    box(body, (0, 0, .19), (2.38, 1.62, .52))
    body.plate([(-.72, .37), (.73, .32), (.91, 2.49), (.30, 3.57), (-.64, 2.73)],
               .8, INK, EDGE)
    trace(ink, [(x, .433, z) for x, z in ((0, 1.45), (.29, 1.99), (.04, 2.38), (-.29, 2.06),
              (0, 1.45), (-.11, .99), (.23, 1.25))], .045, LIGHT, WHITE, 4)
    return {"body": body, "inlay": ink}


def orb():
    body, lens, ink = Sculpt(), Sculpt(), Sculpt()
    lathe(body, (0, 0, 0), [(-.06, 1.39), (.12, 1.60), (.47, 1.46), (.62, .87),
                            (1.60, .57), (1.91, .67), (2.11, 1.35), (2.28, 1.2)], 12)
    lens.orb((0, 0, 3.87), (.76, .76, .76), rgb("738DAD"), WHITE, sides=12)
    arc(ink, (0, 0, 2.34), .87, .085, .069, 0, TAU, 14, LIGHT, WHITE)
    return {"body": body, "lens": lens, "inlay": ink}


def glyph():
    body, ink = Sculpt(), Sculpt()
    lathe(body, (0, 0, 0), [(-.08, 2.72), (.008, 2.68), (.092, 2.06)], 4, INK, EDGE)
    arc(ink, (0, 0, .114), 1.74, .12, .043, 0, TAU, 4, LIGHT, WHITE)
    for side in (-1, 1):
        line(ink, (-.41, side * -.41, .124), (.41, side * .41, .124), .044, LIGHT, WHITE, 4)
    return {"body": body, "inlay": ink}


def pool(waterfall=False):
    body, water = Sculpt(), Sculpt()
    lathe(body, (0, 0, 0), [(-.16, 6.69), (.29, 6.63)], 16, INK, EDGE, squash=.81)
    rim = Sculpt()
    arc(rim, (0, 0, .18), 6.73, .94, .47, 0, TAU, 24, INK, EDGE)
    first = len(body.vertices)
    body.clone_into(rim)
    for j in range(first, len(body.vertices)):
        x, y, z = body.vertices[j]
        body.vertices[j] = (x, y * .81, z)
    lathe(water, (0, 0, 0), [(.35, 6.22), (.39, 6.16)], 20,
          rgb("35486A"), rgb("92BAC9"), squash=.81, even_top=True)
    for i in range(3):
        arc(water, (.40, .73, .393), 1.45 + .67 * i, .037, .031,
            math.pi * .13, math.pi * (1.15 - i * .09), 9, rgb("6187AD"), ICE)
    for i, (x, y, h) in enumerate(((-4.3, 2.55, .82), (4.18, -2.7, .73), (2.36, 3.94, .56))):
        body.stone(h, 1.45, INK, EDGE, (x, y, 0), sides=7, squash=.74)
    if waterfall:
        for side in (-1, 1):
            body.stone(12.8 - side * 1.49, 2.65, INK, EDGE, (side * 4.3, -3.19, -.3), sides=9)
        box(body, (0, -3.71, 9.63), (7.24, 3.87, 2.05), INK, EDGE, .24)
        first = len(water.vertices)
        levels = ((-2.29, 10.67, 1), (-1.48, 9.83, .94), (-1.06, 7.68, .86),
                  (-.86, 5.33, .81), (-.60, 2.37, .91), (.05, .81, 1.00), (.59, .47, 1.09))
        for i, (y, z, spread) in enumerate(levels):
            for j in range(15):
                x = (j - 7) * .38 * spread
                water.vertex((x + math.sin(i * .7 + j * .49) * .09,
                              y + math.sin(j * 1.9 + i * .38) * .09,
                              z - abs(x) * .11 + math.sin(j * 1.19) * .12),
                             rgb(("658DAC", "B2D8E2", "577797", "8CBCD4")[j % 4]))
        for i in range(len(levels) - 1):
            for j in range(14):
                a = first + i * 15 + j
                water.quad(a, a + 1, a + 16, a + 15)
    return {"body": body, "water": water}
