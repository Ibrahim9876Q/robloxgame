"""Build a budgeted triangulation from the authored height samples."""

from dataclasses import dataclass, field
from math import floor, sqrt

from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt
import numpy as np

from grid import FOOTPRINT_PAD, area, clip_polygon, cross, inside


QUANTUM = 0.05
CLEARANCE = 0.55


def snapped(value):
    return round(value / QUANTUM) * QUANTUM


def hash_unit(x, z, seed):
    value = (int(x * 20) * 0x9e3779b1 ^ int(z * 20) * 0x85ebca77 ^ seed * 0xc2b2ae3d) & 0xffffffff
    value ^= value >> 15
    value = value * 0x27d4eb2d & 0xffffffff
    return (value ^ (value >> 15)) / 0xffffffff


@dataclass
class Geometry:
    kind: str
    vertices: list = field(default_factory=list)
    faces: list = field(default_factory=list)
    colors: list = field(default_factory=list)
    islands: list = field(default_factory=list)

    def join(self, vertices, faces, colors):
        offset = len(self.vertices)
        self.vertices.extend(vertices)
        self.faces.extend(tuple(offset + v for v in face) for face in faces)
        self.colors.extend(colors)


def triangulate(loops, points=()):
    locations, edges = [], []
    for loop in loops:
        i = len(locations)
        locations.extend((snapped(x), snapped(z)) for x, z in loop)
        edges.extend((i + k, i + (k + 1) % len(loop)) for k in range(len(loop)))
    locations.extend((snapped(x), snapped(z)) for x, z in points)
    vertices, _, faces, _, _, _ = delaunay_2d_cdt([Vector(p) for p in locations], edges, [], 0, 0.001, False)
    xy = np.array([(snapped(v.x), snapped(v.y)) for v in vertices])
    triples = np.array(faces, dtype=int)
    centers = xy[triples].mean(axis=1)
    winding = np.zeros(len(centers), dtype=int)
    xx, zz = centers.T
    for loop in loops:
        inside_loop = np.zeros(len(centers), dtype=bool)
        for (a, b), (c, d) in zip(loop, loop[1:] + loop[:1]):
            if b != d:
                inside_loop ^= ((b > zz) != (d > zz)) & (xx < a + (c - a) * (zz - b) / (d - b))
        winding += inside_loop * (1 if area(loop) > 0 else -1)
    a, b, c = (xy[triples[:, i]] for i in range(3))
    det = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])
    triangles = triples[(winding > 0) & (abs(det) > 1e-6)]
    return xy, triangles


def lattice(grid, loops, target):
    h, w = grid.valid.shape
    stride = max(2, round(sqrt(grid.valid.sum() * 2 / max(target, 1))))
    holes = [loop for loop in loops if area(loop) < 0]
    points = []
    ox, oz = grid.origin
    for z in range(stride // 2, h - 1, stride):
        for x in range(stride // 2, w - 1, stride):
            dx = round((hash_unit(x, z, 7) - 0.5) * stride * 0.54)
            dz = round((hash_unit(x, z, 31) - 0.5) * stride * 0.54)
            i, j = x + dx, z + dz
            if j < 1 or i < 1 or not grid.valid[j - 1:j + 2, i - 1:i + 2].all():
                continue
            px, pz = ox + i * grid.step, oz + j * grid.step
            if not any(inside((px, pz), hole) for hole in holes):
                points.append((px, pz))
    return points


def needs_detail(grid, positions, triangles, heights):
    """Select the largest interpolation error inside each current triangle."""
    errors = []
    ox, oz = grid.origin
    h, w = grid.valid.shape
    for face in triangles:
        points = (positions[face] - (ox, oz)) / grid.step
        a, b, c = points
        lo = np.maximum((0, 0), np.ceil(points.min(axis=0)).astype(int))
        hi = np.minimum((w - 1, h - 1), np.floor(points.max(axis=0)).astype(int))
        if (hi < lo).any():
            continue
        yy, xx = np.ogrid[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1]
        denom = cross(a, b, c)
        u = ((b[0] - xx) * (c[1] - yy) - (b[1] - yy) * (c[0] - xx)) / denom
        v = ((c[0] - xx) * (a[1] - yy) - (c[1] - yy) * (a[0] - xx)) / denom
        source = grid.heights[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1]
        inside_triangle = (u >= 0.001) & (v >= 0.001) & ((u + v) <= 0.999) & np.isfinite(source)
        if not inside_triangle.any():
            continue
        h0, h1, h2 = heights[face]
        residual = np.where(inside_triangle, abs(source - (h2 + u * (h0 - h2) + v * (h1 - h2))), -1)
        index = int(np.argmax(residual))
        if residual.flat[index] > 0.38:
            dz, dx = np.unravel_index(index, residual.shape)
            errors.append((float(residual.flat[index]), ox + (lo[0] + dx) * grid.step, oz + (lo[1] + dz) * grid.step))
    return errors


def face_footprints(grid, face):
    a, b, c = face
    triangle = [a, b, c] if cross(a, b, c) > 0 else [a, c, b]
    xs, zs = zip(*triangle)
    pad = FOOTPRINT_PAD * 1.5
    for footprint in grid.near(min(xs) - pad, min(zs) - pad, max(xs) + pad, max(zs) + pad):
        if footprint.cut:
            continue
        overlap = clip_polygon(footprint.clearance_polygon, triangle)
        if len(overlap) >= 3 and abs(area(overlap)) > 0.0001:
            yield footprint, overlap


def footprint_points(grid, maximum):
    """Skinny risers work best when the large walkable pads supply perimeter samples."""
    points = set()
    usable = sorted((f for f in grid.footprints if not f.cut), key=lambda f: -abs(area(f.points)))
    for footprint in usable:
        if abs(area(footprint.points)) < 100 or len(points) >= maximum:
            break
        for a, b in zip(footprint.points, footprint.points[1:] + footprint.points[:1]):
            length = sqrt((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2)
            count = min(6, max(1, round(length / 15)))
            for step in range(count):
                u = step / count
                point = (snapped(a[0] + (b[0] - a[0]) * u), snapped(a[1] + (b[1] - a[1]) * u))
                if np.isfinite(grid.height(*point)):
                    points.add(point)
    return sorted(points)


def clearance(grid, xy, faces, heights):
    """A linear face minus a linear footprint is extremal at an overlap vertex."""
    constrained = []
    for face in faces:
        a, b, c = (tuple(xy[i]) for i in face)
        overlaps = list(face_footprints(grid, [a, b, c]))
        if not overlaps:
            continue
        denom = cross(a, b, c)
        constraints = []
        for footprint, polygon in overlaps:
            for x, z in polygon:
                u = cross(b, c, (x, z)) / denom
                v = cross(c, a, (x, z)) / denom
                cap = footprint.top(x, z) - CLEARANCE
                constraints.append((u, v, cap))
        h0, h1, h2 = heights[face]
        required = max(h2 + u * (h0 - h2) + v * (h1 - h2) - cap for u, v, cap in constraints)
        if required > 0:
            drop = (floor(required / QUANTUM) + 1) * QUANTUM
            heights[face] -= drop
        constrained.append((face, constraints))
    for face, constraints in constrained:
        h0, h1, h2 = heights[face]
        assert all(h2 + u * (h0 - h2) + v * (h1 - h2) <= cap + 0.0001 for u, v, cap in constraints)
    return len(constrained)


def palette_blend(a, b, blend):
    return tuple(round(x * (1 - blend) + y * blend) for x, y in zip(a, b))


def tone(rgb, factor):
    return tuple(round(min(255, max(0, channel * factor))) for channel in rgb)


def stone(grid, x, z, height, slope, face_id):
    district = grid.district(x, z)
    speck = hash_unit(x, z, 63)
    plate = hash_unit(floor(x / 23), floor(z / 23), grid.floor + 12)
    night = (47, 43, 79) if plate < 0.55 else (54, 68, 100)
    bias = 0.17 + 0.07 * plate + 0.05 * speck
    color = palette_blend(night, district.accent if plate < 0.73 else district.secondary, bias)
    color = palette_blend(color, (62, 76, 107), min(0.38, slope * 0.27))
    nearby = list(grid.near(x - 4, z - 4, x + 4, z + 4))
    if any(foot.kind in ("path", "paving", "plaza") and not foot.cut for foot in nearby):
        color = palette_blend(color, (154, 142, 164), 0.22 + 0.15 * speck)
    return tone(color, 0.89 + speck * 0.22 + min(max(height - grid.base, 0), 24) * 0.004 + hash_unit(x, z, face_id % 7) * 0.06)


def make_surface(grid, loops, budget):
    points = lattice(grid, loops, budget * 0.49)
    points.extend(footprint_points(grid, round(budget * 0.12)))
    holes = [loop for loop in loops if area(loop) < 0]
    points = list(dict.fromkeys(p for p in points if not any(inside(p, h) for h in holes)))
    # A pathological dense flood of footprints should never exceed the reserved face budget.
    base_count = sum(len(loop) for loop in loops)
    points = points[:max(0, (budget - base_count - 8) // 2)]
    for _ in range(4):
        xy, faces = triangulate(loops, points)
        heights = grid.vertex_heights(xy)
        reserve = (budget - len(faces)) // 2 - 4
        if reserve < 8:
            break
        score = needs_detail(grid, xy, faces, heights)
        if not score:
            break
        used = set(points)
        for _, x, z in sorted(score, reverse=True)[:reserve]:
            if (x, z) not in used:
                points.append((x, z))
                used.add((x, z))
    xy, faces = triangulate(loops, points)
    assert 0 < len(faces) <= budget, (grid.floor, len(faces), budget)
    heights = np.round(grid.vertex_heights(xy) / QUANTUM) * QUANTUM
    count = clearance(grid, xy, faces, heights)
    print(f"  floor {grid.floor}: {len(faces):,} walkable triangles, {count:,} footprint-intersecting faces clamped")
    vertices = [(float(x), float(y), float(z)) for (x, z), y in zip(xy, heights)]
    colors = []
    result = []
    for index, (va, vb, vc) in enumerate(faces):
        a, b, c = (vertices[k] for k in (va, vb, vc))
        if cross(xy[va], xy[vb], xy[vc]) > 0:
            vb, vc = vc, vb
        x, y, z = ((a[i] + b[i] + c[i]) / 3 for i in range(3))
        slope = (max(a[1], b[1], c[1]) - min(a[1], b[1], c[1])) / max(sqrt(abs(cross(xy[va], xy[vb], xy[vc]))), 0.25)
        colors.append(stone(grid, x, z, y, slope, index))
        result.append((int(va), int(vb), int(vc)))
    return Geometry("surface", vertices, result, colors)
