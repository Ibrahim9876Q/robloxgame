"""Upper-floor landmarks. Local Z is height, and positive Y faces the approach."""

import math

from mathutils import Vector
from mathutils.geometry import tessellate_polygon

from geometry import (
    Sculpt, TAU, INK, STONE, EDGE, METAL, BRASS, LIGHT, WHITE, ICE,
    arc, box, blend, lathe, line, trace, rgb,
)

NAVY = rgb("11182B")
BLUE = rgb("304466")
SILVER = rgb("7F99B2")
AMBER = rgb("C89258")
VIOLET = rgb("8574B5")
DARK_VIOLET = rgb("21213D")


def planar(radius, angle, height):
    return (math.cos(angle) * radius, math.sin(angle) * radius, height)


def etch(mesh, start, end, angle, color, width=.065, z=.028):
    line(mesh, planar(start, angle, z), planar(end, angle, z), width, color, color, 4)


def deck(mesh, radius, depth, dark, light, steps=40):
    lathe(mesh, (0, 0, 0), [(-depth, radius * .983), (-depth * .6, radius),
                            (-min(.075, depth * .25), radius), (0, radius * .986)],
          steps, dark, light, even_top=True)


def inlay_arc(mesh, height, radius, width, start, sweep, steps, dark, light):
    """A flush, beveled engraving needs only its visible top faces."""
    first = len(mesh.vertices)
    for i in range(steps + 1):
        angle = start + sweep * i / steps
        for offset, raised, color in ((-.5, 0, dark), (0, .015, light), (.5, 0, dark)):
            mesh.vertex(planar(radius + offset * width, angle, height + raised), color)
    for i in range(steps):
        for j in range(2):
            a = first + i * 3 + j
            mesh.quad(a, a + 1, a + 4, a + 3)


def stone_spire():
    body, light, base = Sculpt(), Sculpt(), Sculpt()
    lathe(base, (0, 0, 0), [(0, 13.3), (.17, 14), (.60, 14), (.80, 13.62),
                            (.81, 9.94), (1.17, 10), (1.69, 9.67), (2, 9.23)], 24, NAVY, EDGE, even_top=True)
    lathe(body, (0, 0, 0), [(1.99, 4.48), (2.7, 4.48), (4.4, 3.57), (13, 3.34),
                            (19, 4.12), (28.6, 3.13), (36.4, 2.95), (40.5, 4.05),
                            (42, 2.88)], 10, INK, SILVER)
    for side in range(5):
        angle = side * TAU / 5
        trace(body, [planar(r, angle, h) for r, h in ((5.1, 2), (4.25, 4.2), (3.61, 18.1),
                                                        (3.36, 28.4), (3.31, 36.29), (3.98, 40.34))],
              .32, METAL, BRASS)
    for i in range(1, 5):
        z, r = 4 + i * 8, 11 - i * .87
        arc(body, (0, 0, z), r, .93, .54, 0, TAU, 12, METAL, SILVER)
        for side in range(3):
            a = (side + i * .14) * TAU / 3
            line(body, planar(3.25, a, z - .72), planar(r - .22, a, z), .18, INK, EDGE, 4)
            arc(light, (0, 0, z + .305), r, .29, .12, a + .15, TAU / 3 - .31, 5,
                rgb("BCCBD5"), WHITE)
    light.gem((0, 0, 40.7), (0, 0, 42.6), 3.8, 8, rgb("DFAB65"), WHITE)
    return {"body": body, "inlay": light, "foundation": base}


def galaxy_dais():
    body, ink = Sculpt(), Sculpt()
    deck(body, 22, .56, NAVY, BLUE, 40)
    inlay_arc(body, .019, 21.15, 1.15, 0, TAU, 36, METAL, AMBER)
    inlay_arc(body, .036, 16.85, .38, 0, TAU, 30, DARK_VIOLET, VIOLET)
    for i in range(12):
        angle = i * TAU / 12
        ink_color = WHITE if i % 3 == 0 else LIGHT
        etch(ink, 18.05, 20.65, angle, ink_color, .11, .075)
        a = angle + .055
        inlay_arc(ink, .059, 21.12, .15, a, TAU / 12 - .11, 3, LIGHT, WHITE)
        if i % 3 == 0:
            trace(body, [planar(r, a, .046) for r, a in ((16.58, angle), (15.68, angle + .027),
                (15.03, angle), (15.68, angle - .027), (16.58, angle))], .085, VIOLET, SILVER, 4)
    return {"body": body, "inlay": ink}


def star_map():
    body, ink = Sculpt(), Sculpt()
    deck(body, 34.25, .44, NAVY, BLUE, 56)
    inlay_arc(body, .028, 33.45, .86, 0, TAU, 36, BLUE, SILVER)
    inlay_arc(body, .032, 24, .29, 0, TAU, 32, DARK_VIOLET, VIOLET)
    for i in range(24):
        angle = i * TAU / 24
        etch(body, 31.32 if i % 3 == 0 else 32.1, 32.80, angle,
             SILVER if i % 3 == 0 else VIOLET, .095 if i % 3 == 0 else .063)
    for i in range(8):
        a = i * TAU / 8 + .08
        inlay_arc(ink, .052, 33.43, .13, a, TAU / 8 - .16, 5, ICE, WHITE)
    pads = [((i % 3 - 1) * 15, (i // 3 - 1) * 15, .048) for i in range(9)]
    for i, j in ((1, 2), (2, 3), (1, 5), (3, 5), (4, 6), (5, 7), (5, 9), (7, 8), (8, 9)):
        line(body, pads[i - 1], pads[j - 1], .094, rgb("3D547C"), SILVER, 4)
    return {"body": body, "inlay": ink}


def star_pad():
    body, ink = Sculpt(), Sculpt()
    deck(body, 4.7, .16, INK, BLUE, 12)
    inlay_arc(ink, .026, 4.30, .16, 0, TAU, 18, ICE, WHITE)
    return {"body": body, "inlay": ink}


def pad_lens():
    lens = Sculpt()
    lathe(lens, (0, 0, 0), [(-.0125, .978), (.0125, 1)], 24,
          rgb("768CAB"), WHITE, even_top=True)
    return {"body": lens}


def activity_pad():
    body, inlay = Sculpt(), Sculpt()
    deck(body, 10, .22, NAVY, SILVER, 24)
    for i in range(8):
        a = (i + .5) * TAU / 8
        inlay_arc(inlay, .032, 8.95, .26, a - .305, .61, 4, ICE, WHITE)
        etch(body, 9.16, 9.47, a, VIOLET, .105)
    return {"body": body, "inlay": inlay}


def observatory():
    body, glass = Sculpt(), Sculpt()
    for i in range(6):
        a = (i + .5) * TAU / 6
        trace(body, [planar(math.cos(lat) * 34, a, math.sin(lat) * 34)
                     for lat in [j * math.pi / 18 for j in range(10)]], .28, STONE, SILVER)
    arc(body, (0, 0, 30), 14.7, .48, .237, 0, TAU, 28, BLUE, SILVER)
    angles = [i * math.pi / 16 for i in range(9)]
    glass.rings([(0, 0, math.sin(a) * 33.95 - .65) for a in angles],
                [max(.12, math.cos(a) * 33.95) for a in angles],
                24, lambda i, j: blend(BLUE, SILVER, .7 * i / 8))
    # The last section is a canopy with an open base.
    del glass.faces[-44:-22]
    return {"body": body, "shell": glass}

def collector_court():
    body, ink = Sculpt(), Sculpt()
    deck(body, 34, .74, NAVY, rgb("514251"), 48)
    inlay_arc(body, .021, 33.28, 1.13, 0, TAU, 36, METAL, AMBER)
    inlay_arc(body, .021, 11.15, .35, 0, TAU, 22, METAL, AMBER)
    for i in range(8):
        a = TAU * (i + .5) / 8
        for direction in (-1, 1):
            t = direction * .045
            trace(body, [planar(r, a + t * v, .039) for r, v in ((10.8, .7), (13.3, 1), (21.7, 1), (24.0, .68))],
                  .115, METAL, BRASS, 4)
        etch(ink, 12.4, 22.8, a, WHITE, .105, .06)
        inlay_arc(ink, .055, 33.25, .13, a - .19, .38, 4, LIGHT, WHITE)
    return {"body": body, "inlay": ink}


def heliostat():
    body, ink = Sculpt(), Sculpt()
    # The panel faces positive Y and pivots at its original axle.
    panel = [(-4.2, -2.98), (-3.9, -3.25), (3.9, -3.25), (4.2, -2.98),
             (4.2, 2.98), (3.9, 3.25), (-3.9, 3.25), (-4.2, 2.98)]
    body.plate(panel, .5, METAL, BRASS)
    for column in (-1, 0, 1):
        x = column * 2.68
        surface = [(x - 1.28, -2.74), (x + 1.27, -2.87), (x + 1.28, 2.75), (x - 1.27, 2.88)]
        body.plate(surface, .22, rgb("827168"), rgb("CABCAA"), .30 - abs(column) * .031)
        for z in (-1.88, .36, 1.48):
            line(body, (x - 1.10, .427 - abs(column) * .031, z),
                 (x + 1.09, .427 - abs(column) * .031, z + .17), .038,
                 rgb("A58B68"), rgb("DCC498"), 4)
    for z in (-2.99, 2.99):
        line(ink, (-3.84, .48, z), (3.84, .48, z), .079, LIGHT, WHITE, 4)
    return {"body": body, "inlay": ink}


def heliostat_foot():
    body = Sculpt()
    lathe(body, (0, 0, 0), [(0, 3.66), (.14, 3.8), (.31, 3.8), (.44, 3.55),
                            (.47, 1.39), (.80, 1.32), (2.98, 1.28), (3.32, 1.32),
                            (3.45, 1.16)], 12, INK, BRASS)
    return {"body": body}


def void_platform():
    body, ink = Sculpt(), Sculpt()
    deck(body, 31, .52, NAVY, DARK_VIOLET, 48)
    inlay_arc(body, .029, 30.38, .86, 0, TAU, 36, DARK_VIOLET, VIOLET)
    inlay_arc(body, .039, 16.10, .63, 0, TAU, 30, DARK_VIOLET, VIOLET)
    for i in range(14):
        a = TAU * (i + .5) / 14
        etch(body, 20.75, 29.55, a, VIOLET, .11, .045)
        inlay_arc(ink, .063, 16.1, .16, a - .158, .316, 4, LIGHT, WHITE)
        if i % 2 == 0:
            inlay_arc(ink, .053, 30.37, .13, a - .195, .39, 4, LIGHT, WHITE)
    return {"body": body, "inlay": ink}


def sphere(mesh, radius, sides, rows, pigment, stretch=1):
    """Use rings of latitude with almost-point polar collars for a watertight bake."""
    angles = [(-math.pi / 2 + .008) + i * (math.pi - .016) / rows for i in range(rows + 1)]
    mesh.rings([(0, 0, math.sin(a) * radius * stretch) for a in angles],
               [math.cos(a) * radius for a in angles], sides, pigment)


def void_horizon():
    core, drift = Sculpt(), Sculpt()
    sphere(core, 10.5, 28, 14, lambda i, j: blend(rgb("030309"), rgb("2B2050"),
                                                    .27 * (math.sin(j * TAU / 28 + i * .22) * .5 + .5) ** 4))
    for band, radius in enumerate((12.6, 15.1, 18.25)):
        for i in range(5):
            a = TAU * i / 5 + band * .22
            gap = .11 + .055 * math.cos(i * 1.3 + band)
            arc(drift, (0, 0, 0), radius + math.sin(i * 1.8) * .19,
                (3 - band) * .67, .29, a + gap, TAU / 5 - gap * 1.7, 4,
                rgb("59428D") if band else VIOLET, ICE if band == 0 else rgb("C49AFB"))
    return {"body": core, "inlay": drift}


def spherical_point(lon, lat, radius):
    return (-radius * math.sin(lon) * math.cos(lat),
            radius * math.cos(lon) * math.cos(lat), radius * math.sin(lat))


def spherical_patch(mesh, outline, radius, pigment):
    points = [Vector((math.radians(x), math.radians(y), 0)) for x, y in outline]
    vertices = {}

    def vertex(p):
        key = round(p.x, 6), round(p.y, 6)
        if key not in vertices:
            vertices[key] = mesh.vertex(spherical_point(p.x, p.y, radius), pigment(p.x, p.y))
        return vertices[key]

    def draw(a, b, c):
        # Bisect only long edges. Adjacent triangles agree on the shared edge
        # even when their other edges need a different number of splits.
        a, b, c = max(((a, b, c), (b, c, a), (c, a, b)),
                      key=lambda corners: (corners[1] - corners[0]).length_squared)
        if (b - a).length_squared > .23 ** 2:
            mid = (a + b) / 2
            draw(a, mid, c)
            draw(mid, b, c)
            return
        ids = [vertex(p) for p in (a, b, c)]
        if (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) < 0:
            ids.reverse()
        mesh.triangle(*ids)

    for tri in tessellate_polygon([points]):
        draw(*(points[i] for i in tri))


def earthrise():
    body, land, clouds, rim = Sculpt(), Sculpt(), Sculpt(), Sculpt()
    sphere(body, 34, 26, 13, lambda i, j: blend(rgb("183A74"), rgb("3E84AE"),
                                                   .22 + .43 * math.sin(math.pi * i / 13)
                                                   + .16 * math.cos(j * .78 + i * .39)))
    continents = [
        [(-80, 56), (-62, 62), (-47, 55), (-44, 50), (-35, 49), (-39, 43), (-45, 39),
         (-46, 32), (-54, 29), (-53, 23), (-42, 18), (-49, 15), (-58, 22), (-63, 34),
         (-71, 38), (-69, 44), (-81, 47)],
        [(-49, 12), (-36, 14), (-26, 9), (-20, 4), (-14, 1), (-19, -9), (-21, -17),
         (-28, -24), (-31, -32), (-37, -46), (-43, -39), (-41, -29), (-44, -16), (-47, -9), (-53, 1)],
        [(-16, 54), (-7, 59), (7, 61), (22, 58), (27, 61), (44, 51), (67, 53),
         (81, 48), (88, 35), (75, 42), (69, 31), (60, 24), (55, 19), (44, 25), (37, 31),
         (27, 23), (22, 27), (20, 33), (11, 33), (13, 38), (8, 42), (1, 40),
         (-5, 36), (-13, 42), (-4, 46), (-10, 50)],
        [(-9, 35), (6, 35), (18, 32), (23, 24), (31, 19), (26, 13), (21, 10), (20, 0),
         (16, -7), (15, -16), (8, -27), (-1, -23), (-3, -13), (-5, -5), (-15, 3),
         (-23, 8), (-22, 17), (-15, 27)],
        [(48, -15), (62, -10), (68, -16), (74, -24), (73, -32), (57, -36), (51, -32), (45, -29), (42, -23)],
        [(-37, 61), (-27, 72), (-12, 76), (-11, 66), (-17, 58), (-27, 55)],
        [(26, -12), (30, -16), (25, -25), (22, -22)],
    ]

    def earth_tint(lon, lat):
        if lat > .99 or lat < -.72:
            return blend(rgb("4E806D"), rgb("C2DCE4"), .44 + abs(lat) * .33)
        warm = max(0, 1 - abs(lat - .37) * 7)
        return blend(rgb("4A8979"), rgb("CEB07A"), warm * (.52 + .34 * math.cos(lon * 5))
                     + .05 * math.sin(lon * 15 + lat * 24))

    for outline in continents:
        spherical_patch(land, outline, 34.45, earth_tint)
    for i, (center, height, span) in enumerate(((-57, 35, 31), (-30, -12, 32), (7, 49, 37),
                                                (34, 8, 41), (32, -33, 39), (78, 31, 29),
                                                (-72, -37, 29), (-6, 4, 24))):
        path = []
        for j in range(13):
            u = j / 6 - 1
            lon = center + u * span * .5
            lat = height + u * (6 if i % 2 else -6) + math.sin(u * 2.8 + i) * 2.3
            width = max(.045, math.cos(u * math.pi / 2) * (2.2 + .75 * math.sin(u * 11 + i)))
            path.append((lon, lat, width))
        lower = [(x, y - w) for x, y, w in path]
        upper = [(x, y + w * (.68 + .28 * math.sin(j * .97))) for j, (x, y, w) in enumerate(path)]
        spherical_patch(clouds, lower + upper[::-1], 34.80,
                        lambda x, y: blend(rgb("B7CDE4"), rgb("ECF4FD"), .65 + math.sin(x * 11 + y * 17) * .31))
    sphere(rim, 36.5, 24, 10, lambda i, j: rgb("72AEDD"))
    return {"body": body, "land": land, "clouds": clouds, "limb": rim}
