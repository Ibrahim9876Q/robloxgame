"""Dark rock shelves, accent seams, and hand-shaped crystal clusters."""

from math import atan2, cos, hypot, sin, tau
from random import Random

import numpy as np

from grid import area, inside, mix
from surface import Geometry, hash_unit, palette_blend, snapped, tone, triangulate


def face_colors(rgb, count, rng, low=0.77, high=1.21):
    return [tone(rgb, rng.uniform(low, high)) for _ in range(count)]


def cliff_wall(cliff, grid, rings, hole=False):
    count = len(rings[0])
    vertices = [point for ring in rings for point in ring]
    faces, colors = [], []
    for layer in range(len(rings) - 1):
        base = layer * count
        for k in range(count):
            following = (k + 1) % count
            a, b = base + k, base + following
            c, d = a + count, b + count
            triangles = ((a, b, c), (b, d, c)) if (k + layer) % 3 else ((a, b, d), (a, d, c))
            faces.extend(triangles)
            x, _, z = vertices[a]
            region = grid.district(x, z)
            slab = hash_unit(x, z, 59 + layer)
            base_tone = ((60, 69, 102), (43, 48, 81), (32, 34, 65), (23, 22, 47))[min(3, layer)]
            if hole:
                base_tone = (45, 45, 73)
            tint = palette_blend(base_tone, region.secondary, 0.09 + slab * 0.13)
            colors.extend((tone(tint, 0.83 + slab * 0.35), tone(tint, 0.69 + slab * 0.44)))
    cliff.join(vertices, faces, colors)


def prism(geo, rng, root, height, width, color, bevel=True):
    """A bevelled quartz tip with alternating shadow and glint facets."""
    x, y, z = root
    sides = 5
    phase = rng.uniform(0, tau)
    lean = 0.31 if height > 0 else 0.14
    lean_x, lean_z = rng.uniform(-lean, lean), rng.uniform(-lean, lean)
    cross_section = [rng.uniform(0.81, 1.15) for _ in range(sides)]
    vertices = []
    profile = ((0, 0.77), (0.28, 1), (0.76, 0.7)) if bevel else ((0, 0.78), (0.42, 1))
    rings = len(profile)
    for t, radius in profile:
        for j in range(sides):
            theta = phase + tau * j / sides
            radius_j = width * radius * cross_section[j]
            vertices.append((x + lean_x * height * t + cos(theta) * radius_j,
                             y + height * t, z + lean_z * height * t + sin(theta) * radius_j))
    vertices.append((x + lean_x * height, y + height, z + lean_z * height))
    faces, colors = [], []
    if height < 0:
        reverse = True
    else:
        reverse = False
    for j in range(sides):
        nex = (j + 1) % sides
        for ring in range(rings - 1):
            a, b = j + ring * sides, nex + ring * sides
            faces.extend(((a, a + sides, b), (b, a + sides, b + sides)))
            facet = tone(color, 0.64 + 0.6 * ((j * 3) % sides) / (sides - 1))
            colors.extend((facet, tone(facet, 0.88 + 0.21 * rng.random())))
        top = (rings - 1) * sides
        faces.append((j + top, rings * sides, nex + top))
        colors.append(palette_blend(color, (207, 237, 255), 0.19 + 0.27 * (j % 3) / 2))
    if reverse:
        faces = [face[::-1] for face in faces]
    geo.join(vertices, faces, colors)


def boulder(geo, rng, root, radius, height, color):
    x, y, z = root
    vertices = []
    for layer, scale in ((0, 1), (height * 0.61, 0.79)):
        for i in range(5):
            angle = i * tau / 5
            length = radius * scale * rng.uniform(0.82, 1.17)
            vertices.append((x + cos(angle) * length, y + layer + rng.uniform(-0.34, 0.28),
                             z + sin(angle) * length))
    vertices.append((x + 0.18 * radius, y + height, z + 0.05 * radius))
    faces = []
    for i in range(5):
        j = (i + 1) % 5
        faces.extend(((i, i + 5, j), (j, i + 5, j + 5), (i + 5, 10, j + 5)))
    geo.join(vertices, faces, face_colors(color, len(faces), rng))


def make_cliffs(grid, surface, loops, crystal_cap):
    cliff, crystals = Geometry("cliff"), Geometry("crystal")
    random = Random(8172 + grid.floor * 23)
    lookup = {(x, z): y for x, y, z in surface.vertices}
    outer_loops = [loop for loop in loops if area(loop) > 0]
    holes = [loop for loop in loops if area(loop) < 0]
    for loop in outer_loops:
        center_x, center_z = tuple(np.mean(loop, axis=0))
        span = max(hypot(x - center_x, z - center_z) for x, z in loop)
        scale = min(1.0, max(0.40, span / 245))
        skirts = [[] for _ in range(4)]
        for x, z in loop:
            x, z = snapped(x), snapped(z)
            top = lookup.get((x, z))
            if top is None:
                top = float(grid.vertex_heights([(x, z)])[0])
            skirts[0].append((x, top, z))
            direction = atan2(z - center_z, x - center_x)
            rough = sin(direction * 11.0 + grid.floor) + 0.38 * sin(direction * 27.0 - 0.8)
            for j, (fraction, depth) in enumerate(((0.976, 13), (0.931, 37), (0.71, 67)), 1):
                radial = fraction + rough * (0.018 + j * 0.007) - hash_unit(x, z, 29 + j) * 0.018
                deep = (depth + rough * (1.7 + j * 2.2) + hash_unit(x, z, 74) * j * 2.4) * scale
                y = min(top - deep, grid.base - deep * 0.66)
                skirts[j].append((center_x + (x - center_x) * radial, y, center_z + (z - center_z) * radial))
        cliff_wall(cliff, grid, skirts)

        inner = [(x, z) for x, _, z in skirts[-1]]
        interior_holes = [hole for hole in holes if all(inside(point, inner) for point in hole)]
        under = [(center_x, center_z)]
        under.extend((center_x + dx * span, center_z + dz * span) for dx, dz in
                     ((0.37, 0.18), (-0.36, -0.11), (0.08, -0.41), (-0.1, 0.37)))
        under = [p for p in under if inside(p, inner) and not any(inside(p, hole) for hole in interior_holes)]
        xy, bottom_faces = triangulate([inner, *interior_holes], under)
        y_by_point = {(snapped(x), snapped(z)): y for x, y, z in skirts[-1]}
        lower = grid.base - 89 * scale
        bottom = [(float(x), y_by_point.get((x, z), lower + hash_unit(x, z, 4) * 13 * scale), float(z)) for x, z in xy]
        down = [tuple(f if area([tuple(xy[i]) for i in f]) > 0 else f[::-1]) for f in bottom_faces]
        cliff.join(bottom, down, face_colors((32, 34, 58), len(down), random))
        for hole in interior_holes:
            lip = [(x, lookup.get((x, z), float(grid.height(x, z))), z) for x, z in hole]
            rim = [(x, y if np.isfinite(y) else grid.base, z) for x, y, z in lip]
            cliff_wall(cliff, grid, [rim, [(x, lower, z) for x, _, z in rim]], True)

        candidates = list(skirts[2])
        random.shuffle(candidates)
        installed = []
        for x, y, z in candidates:
            if len(crystals.faces) + 45 > crystal_cap or len(installed) >= max(10, round(span / 11)):
                break
            if any(hypot(x - px, z - pz) < 25 for px, pz in installed):
                continue
            if any(grid.near(x - 5, z - 5, x + 5, z + 5)):
                continue
            installed.append((x, z))
            district = grid.district(x, z)
            start = len(crystals.faces)
            distance = max(1, hypot(x - center_x, z - center_z))
            nx, nz = (x - center_x) / distance, (z - center_z) / distance
            for i in range(2 + int(random.random() > 0.46)):
                protrude = random.uniform(1.5, 3.2)
                spread = (i - 1) * random.uniform(2.2, 3.4)
                ox, oz = nx * protrude - nz * spread, nz * protrude + nx * spread
                accent = district.accent if i == 0 else district.secondary
                ice = (111, 211, 255) if ((len(installed) + i) % 2 == 0) else (225, 119, 255)
                tint = palette_blend(accent, ice, 0.32)
                prism(crystals, random, (x + ox, y + random.uniform(2, 6), z + oz),
                      -random.uniform(13, 26) * (0.66 + scale * 0.53), random.uniform(1.4, 2.9), tint, False)
            crystals.islands.append((start, len(crystals.faces), "Hanging quartz"))
    return cliff, crystals


def grow_crystals(grid, surface, crystals, limit):
    random = Random(3559 + grid.floor * 71)
    candidates = []
    for face in surface.faces:
        points = [surface.vertices[v] for v in face]
        x, y, z = (sum(p[c] for p in points) / 3 for c in range(3))
        variation = max(p[1] for p in points) - min(p[1] for p in points)
        if variation > 12 or y < grid.base - 7:
            continue
        preference = hash_unit(x, z, 417) + min(0.22, variation / 35)
        candidates.append((preference, x, y, z))
    locations = []
    for _, x, y, z in sorted(candidates, reverse=True):
        if len(crystals.faces) + 90 > limit:
            break
        if any(hypot(x - a, z - b) < 27 for a, b in locations):
            continue
        if any(grid.near(x - 8, z - 8, x + 8, z + 8)):
            continue
        tint = grid.district(x, z)
        locations.append((x, z))
        start = len(crystals.faces)
        boulder(crystals, random, (x, y - 0.85, z), random.uniform(3.4, 5.2),
                random.uniform(1.1, 2.1), palette_blend((54, 48, 82), tint.secondary, 0.21))
        height = random.uniform(6.5, 14.5)
        width = random.uniform(1.42, 2.42)
        prism(crystals, random, (x, y + 0.17, z), height, width, tint.accent)
        for i in range(2):
            theta = i * tau / 2 + random.uniform(-0.33, 0.39)
            distance = random.uniform(2.0, 3.8)
            prism(crystals, random, (x + cos(theta) * distance, y + 0.08, z + sin(theta) * distance),
                  height * random.uniform(0.34, 0.66), width * random.uniform(0.47, 0.71),
                  palette_blend(tint.accent, tint.secondary, 0.6 + 0.3 * i))
        crystals.islands.append((start, len(crystals.faces), f"{tint.name} quartz"))


def fissure(seams, start, end, tip, normal, samples, width, tint):
    """Lay a forked ribbon strictly inside its host triangle."""
    mid = np.asarray(mix(start, end, 0.5))
    height = max(np.linalg.norm(np.subtract(tip, mid)), 0.25)
    offset = normal * 0.09
    points, faces = [], []
    for t, inset, width_scale in samples:
        left = max(0, (inset - width * width_scale) / height)
        right = min(0.43, (inset + width * width_scale) / height)
        base = mix(start, end, t)
        points.extend(
            tuple(float(v) for v in np.asarray(mix(base, tip, fraction)) + offset)
            for fraction in (left, right)
        )
    for i in range(0, len(points) - 2, 2):
        for face in ((i, i + 2, i + 1), (i + 1, i + 2, i + 3)):
            a, b, c = (np.asarray(points[k]) for k in face)
            faces.append(face if np.dot(np.cross(b - a, c - a), normal) >= 0 else face[::-1])
    colors = [tint if i % 3 else palette_blend(tint, (240, 222, 255), 0.28) for i in range(len(faces))]
    seams.join(points, faces, colors)


def make_seams(grid, top, cliff, limit):
    seams = Geometry("seam")
    candidates = []
    for geo in (top, cliff):
        edges = {}
        for face in geo.faces:
            for a, b, c in zip(face, face[1:] + face[:1], face[2:] + face[:2]):
                edges.setdefault((min(a, b), max(a, b)), []).append(c)
        for (a, b), adjacent in edges.items():
            if len(adjacent) != 2:
                continue
            start, end = geo.vertices[a], geo.vertices[b]
            length = sum((p - q) ** 2 for p, q in zip(start, end)) ** 0.5
            if not 8.5 <= length <= (28 if geo.kind == "surface" else 38):
                continue
            mid = mix(start, end, 0.5)
            score = hash_unit(mid[0], mid[2], 56 + int(mid[1] * 2))
            candidates.append((score, geo, start, end, adjacent, mid, length))
    active = []
    for rank, geo, start, end, sides, midpoint, length in sorted(candidates, key=lambda entry: -entry[0]):
        if limit - len(seams.faces) < 20:
            break
        x, y, z = midpoint
        if any(hypot(x - px, z - pz) < 9 and abs(y - py) < 9 for px, py, pz in active):
            continue
        if any(grid.near(min(start[0], end[0]) - 1, min(start[2], end[2]) - 1,
                         max(start[0], end[0]) + 1, max(start[2], end[2]) + 1)):
            continue
        accent = grid.district(x, z).accent
        active.append(midpoint)
        width = 0.13 + rank * 0.095
        for index, side in enumerate(sides):
            tip = geo.vertices[side]
            start_vec = np.subtract(end, start)
            away = np.subtract(tip, midpoint)
            normal = np.cross(start_vec, away)
            if np.linalg.norm(normal) <= 1e-6:
                continue
            normal = normal / np.linalg.norm(normal)
            if geo.kind == "surface":
                if normal[1] < 0:
                    normal = -normal
            elif normal[0] * x + normal[2] * z < 0:
                normal = -normal
            if index == 0:
                fissure(seams, start, end, tip, normal,
                        [(0.07, 0.68, 0), (0.25, 0.23, 0.58), (0.42, 0.7, 1.1),
                         (0.59, 0.13, 1), (0.67, 0.41, 0.87), (0.82, 0.24, 0.68), (0.94, 0.63, 0)],
                        width, accent)
            else:
                fissure(seams, start, end, tip, normal,
                        [(0.59, 0.035, 0.81), (0.66, 0.37, 0.69), (0.69, 0.64, 0.54),
                         (0.8, 1.11, 0.42), (0.88, 1.51, 0)],
                        width * 0.72, accent)
    return seams
