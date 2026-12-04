"""Cosmic slate for retaining walls and the upper floors' smaller foundations."""

import math

from surfaces import Mesh, connect, deck, diamond, grain, lerp, ring_arc, rim_loop, stroke, tint


def outline_ring(mesh, width, length, radius, height, shade):
    points = rim_loop(width, length, radius, 2)
    return [mesh.vertex((x, height, z), tint(shade, (index % 3) * 2)) for index, (x, z) in enumerate(points)]


def chamfered(mesh, layers):
    rows = [outline_ring(mesh, *layer) for layer in layers]
    for lower, upper in zip(rows, rows[1:]):
        connect(mesh, lower, upper)
    mesh.face(rows[0][::-1])
    mesh.face(rows[-1])


def side_mark(mesh, x, y, z, side, width, length, color):
    pts = [(x, y - width, z), (x, y, z - length),
           (x, y + width, z), (x, y, z + length)]
    indices = [mesh.vertex(p, color) for p in pts]
    mesh.face(indices if side > 0 else indices[::-1], 1)


def terrace_wall():
    """One silhouette filling the original wall and coping, local Y=0 at grade center."""
    mesh = Mesh()
    chamfered(mesh, [
        (4.18, 15.76, 0.42, -4.06, (20, 24, 45)),
        (4.50, 16.00, 0.58, -3.55, (42, 48, 74)),
        (4.07, 15.70, 0.63, 0.84, (44, 52, 81)),
        (4.41, 15.88, 0.58, 1.25, (64, 73, 103)),
        (5.15, 15.65, 0.59, 1.42, (49, 58, 85)),
        (5.15, 15.65, 0.59, 1.64, (57, 69, 101)),
        (4.61, 15.12, 0.38, 1.92, (76, 87, 118)),
    ])
    # Asymmetric facets cut into the long stone faces and visible from the route.
    for side in (-1, 1):
        for index, z in enumerate((-4.6, 0, 4.6)):
            low, high = -3.18, 0.84
            heel, head = side * 2.24, side * 2.08
            a = mesh.vertex((heel, low, z - 1.12), (31, 38, 64))
            b = mesh.vertex((heel, low, z + 1.03), (47, 54, 83))
            c = mesh.vertex((head, high, z + 0.94), (66, 74, 104))
            d = mesh.vertex((head, high - 0.39, z - 0.57), (41, 48, 77))
            face = (a, b, c, d)
            mesh.face(face if side < 0 else face[::-1])
            side_mark(mesh, side * 2.584, 1.53, z, side, 0.057, 0.65,
                      (151, 169, 204) if index == 1 else (122, 140, 180))
        x = side * 1.81
        line = (119, 142, 180)
        stroke(mesh, (x, -6.91), (x, 6.91), 0.098, 1.934, line)
        for z in (-4.4, 0, 4.4):
            diamond(mesh, x, z, 0.15, 0.43, 1.951, (154, 174, 212))
    return mesh


def retaining_foot():
    mesh = Mesh()
    chamfered(mesh, [
        (17.72, 3.46, 0.45, -1.60, (19, 22, 41)),
        (18.00, 3.80, 0.54, -1.39, (33, 40, 68)),
        (17.53, 3.22, 0.44, -0.52, (46, 54, 86)),
        (17.91, 3.65, 0.46, -0.37, (64, 74, 106)),
        (17.39, 3.17, 0.29, 0, (48, 56, 84)),
    ])
    for side in (-1, 1):
        z = side * 1.34
        stroke(mesh, (-7.8, z), (7.8, z), 0.087, 0.012, (105, 124, 166))
        for x in (-5.3, 0, 5.3):
            diamond(mesh, x, z, 0.51, 0.15, 0.023, (144, 161, 198))
    return mesh


def basin_approach():
    mesh = Mesh()
    chamfered(mesh, [
        (3.94, 78.70, 0.56, -1.40, (17, 21, 39)),
        (4.20, 79.00, 0.68, -1.05, (32, 38, 65)),
        (4.13, 78.95, 0.63, -0.16, (47, 56, 85)),
        (3.81, 78.62, 0.49, 0, (58, 64, 101)),
    ])
    main = lerp((61, 74, 115), (169, 154, 221), 0.29)
    for side in (-1, 1):
        x = side * 1.60
        stroke(mesh, (x, -38.0), (x, 38.0), 0.075, 0.014, main)
        for z in (-32, -21, -10, 0, 10, 21, 32):
            diamond(mesh, x, z, 0.13, 0.51, 0.024, (132, 141, 191))
            stroke(mesh, (x - side * 0.32, z - 0.52), (x - side * 0.32, z + 0.52), 0.07, 0.015, main)
    return mesh


def basin_water():
    mesh = Mesh()
    count = 32
    rows = []
    levels = [
        (15.84, -0.19, (19, 40, 63)),
        (16.00, -0.045, (32, 72, 94)),
        (15.82, 0, (52, 101, 122)),
        (14.34, 0, (32, 74, 110)),
        (11.15, 0, (27, 65, 105)),
        (6.30, 0, (27, 59, 98)),
    ]
    for radius, level, color in levels:
        row = []
        for index in range(count):
            angle = index * math.tau / count
            x, z = math.cos(angle) * radius, -math.sin(angle) * radius
            row.append(mesh.vertex((x, level, z), tint(color, grain(x, z) * 10)))
        rows.append(row)
    for outer, inner in zip(rows, rows[1:]):
        connect(mesh, outer, inner, 2)
    mesh.face(rows[0][::-1], 2)
    center = mesh.vertex((0, 0, 0), (20, 50, 88))
    for index, a in enumerate(rows[-1]):
        mesh.face((a, rows[-1][(index + 1) % count], center), 2)
    for x, z, radius, angle in [(-8.8, -3.0, 2.9, 0.1), (3.0, 4.0, 3.6, 3.4), (7.3, -5.4, 2.9, 1.5)]:
        ring_arc(mesh, (x, z), radius, 0.077, angle, angle + 1.65, 0.012, (57, 106, 134), 11)
        ring_arc(mesh, (x, z), radius * 0.72, 0.053, angle + 0.17, angle + 1.40, 0.012, (42, 83, 119), 8)
    return mesh


def new_assets():
    return {
        "terrace_wall": (terrace_wall(), (5.15, 5.98, 16)),
        "board_retaining_foot": (retaining_foot(), (18, 1.6, 3.8)),
        "portal_foundation": (deck(21, 12, 0.7, (163, 150, 200)), (21, 0.7, 12)),
        "basin_approach": (basin_approach(), (4.2, 1.4, 79)),
        "basin_water": (basin_water(), (32, 0.19, 32)),
    }
