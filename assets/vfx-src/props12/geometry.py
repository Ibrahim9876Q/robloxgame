"""Mesh construction in Blender space. The positive depth axis faces the player."""

import math
import sys
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "trees"))
from mesh_tools import Sculpt, TAU, blend, rgb  # noqa: E402

INK = rgb("192333")
STONE = rgb("46586F")
EDGE = rgb("8492A4")
METAL = rgb("70625F")
BRASS = rgb("C69668")
LIGHT = rgb("E5EDF4")
WHITE = rgb("FFFFFF")
ICE = rgb("B3E6FF")


def lathe(mesh, at, courses, sides, dark=INK, bright=EDGE, squash=1, phase=0, even_top=False):
    """Stack faceted rims around a vertical centerline."""
    x, y, z = at
    mesh.rings(
        [(x, y, z + h) for h, _ in courses],
        [(r, r * squash) for _, r in courses],
        sides,
        lambda i, j: blend(dark, bright, .27 if even_top and i == len(courses) - 1 else
                           .13 + .16 * (i % 3) + .31 * (.5 + .5 * math.cos(j * 2.41))),
        phase,
    )


def box(mesh, at, size, dark=INK, bright=EDGE, bevel=0.12):
    x, y, z = at
    a, b, c = (s / 2 for s in size)
    lip = min(a * 0.22, b * 0.22, c * 0.40, bevel)
    mesh.rings(
        [(x, y, z + offset) for offset in (-c, -c + lip, c - lip, c)],
        [(a - lip, b - lip), (a, b), (a, b), (a - lip, b - lip)],
        8,
        lambda i, j: blend(dark, bright, (0.29, 0.19, 0.54, 0.74)[i] + 0.12 * math.cos(j * 2.7)),
        phase=0,
    )
    # The eight-point profile has straight sides and clipped corners.
    # Sculpt.rings samples an ellipse, so move the four side midpoints to the shoulders.
    profile = [(1, .75), (.75, 1), (-.75, 1), (-1, .75), (-1, -.75), (-.75, -1), (.75, -1), (1, -.75)]
    first = len(mesh.vertices) - 32
    for i, offset in enumerate((-c, -c + lip, c - lip, c)):
        width, depth = (a - lip, b - lip) if i in (0, 3) else (a, b)
        corner = min(width * 0.25, depth * 0.25, bevel)
        for j, (u, v) in enumerate(profile):
            mesh.vertices[first + i * 8 + j] = (
                x + math.copysign(width - (corner if abs(u) < 1 else 0), u),
                y + math.copysign(depth - (corner if abs(v) < 1 else 0), v),
                z + offset,
            )


def line(mesh, a, b, radius, dark=INK, bright=EDGE, sides=6):
    mesh.tube([a, b], [radius, radius], sides, dark, bright, math.pi / sides)


def trace(mesh, points, radius, dark, bright=None, sides=5):
    mesh.tube(points, [radius] * len(points), sides, dark, bright or dark)


def arc(mesh, at, radius, width, depth, start, sweep, steps, dark, bright, upright=False):
    """Sweep a beveled metal or enamel channel through a planar arc."""
    x, y, z = at
    profile = ((-.5, -.3), (-.36, -.5), (.36, -.5), (.5, -.3),
               (.5, .3), (.36, .5), (-.36, .5), (-.5, .3))
    first = len(mesh.vertices)
    for i in range(steps + 1):
        angle = start + sweep * i / steps
        c, s = math.cos(angle), math.sin(angle)
        for j, (radial, lateral) in enumerate(profile):
            r = radius + radial * width
            point = (x + c * r, y + lateral * depth, z + s * r) if upright else (x + c * r, y + s * r, z + lateral * depth)
            color = blend(dark, bright, (0.22, 0.28, 0.25, 0.37, 0.56, 0.84, 0.74, 0.45)[j] + 0.06 * (i % 2))
            mesh.vertex(point, color)
    for i in range(steps):
        for j in range(8):
            a, b = first + i * 8 + j, first + i * 8 + (j + 1) % 8
            if upright:
                mesh.quad(a, b, b + 8, a + 8)
            else:
                mesh.quad(b, a, a + 8, b + 8)
    end = first + steps * 8
    for i in range(1, 7):
        if upright:
            mesh.triangle(first, first + i + 1, first + i)
            mesh.triangle(end, end + i, end + i + 1)
        else:
            mesh.triangle(first, first + i, first + i + 1)
            mesh.triangle(end, end + i + 1, end + i)


def diamond(mesh, at, width, height, depth, dark, bright):
    x, y, z = at
    mesh.plate([(x - width / 2, z), (x, z - height / 2),
                (x + width / 2, z), (x, z + height / 2)], depth, dark, bright, y)


def stone_pier(height=8, width=1.85, broken=False):
    m = Sculpt()
    for h, reach, thick in ((.24, 1.50, .48), (.57, 1.26, .23), (.84, 1.12, .30)):
        box(m, (0, 0, h), (width * reach, width * reach, thick))
    m.tube([(0, 0, z) for z in (0.9, 1.3, height - 0.67, height - 0.25)],
           [(width * s, width * s) for s in (.51, .49, .44, .51)], 8, INK, EDGE, math.pi / 8)
    for sign in (-1, 1):
        x = sign * width * .29
        trace(m, [(x, width * .45, z) for z in (1.16, 1.44, height - .96, height - .59)],
              width * .052, INK, STONE)
    if broken:
        m.stone(width * .8, width * .54, INK, EDGE, (0, 0, height - .23), sides=7)
    else:
        box(m, (0, 0, height - .29), (width * 1.18, width * 1.18, .26), STONE, EDGE)
        box(m, (0, 0, height + .02), (width * 1.35, width * 1.35, .56))
    return m
