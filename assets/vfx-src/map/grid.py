"""Height grids, playable footprints, and contour extraction for the Blender map bake."""

from dataclasses import dataclass
from functools import cached_property
from math import atan2, ceil, floor, hypot
import json

import numpy as np

FOOTPRINT_PAD = 1.0


def area(loop):
    return 0.5 * sum(ax * bz - bx * az for (ax, az), (bx, bz) in zip(loop, loop[1:] + loop[:1]))


def mix(first, second, fraction):
    return tuple(a + (b - a) * fraction for a, b in zip(first, second))


def cross(a, b, c):
    return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])


def inside(point, loop):
    x, z = point
    hit = False
    for (ax, az), (bx, bz) in zip(loop, loop[1:] + loop[:1]):
        if (az > z) != (bz > z) and x < ax + (bx - ax) * (z - az) / (bz - az):
            hit = not hit
    return hit


def color_bytes(color):
    if isinstance(color, str):
        return tuple(bytes.fromhex(color.removeprefix("#")))
    return tuple(round(value) for value in color)


@dataclass
class District:
    name: str
    center: tuple
    radius: float
    accent: tuple
    secondary: tuple


@dataclass
class Footprint:
    name: str
    kind: str
    points: list
    height: tuple
    cut: bool = False

    @property
    def bounds(self):
        x, z = zip(*self.points)
        return min(x), min(z), max(x), max(z)

    def top(self, x, z):
        offset, dx, dz = self.height
        return offset + dx * x + dz * z

    @cached_property
    def clearance_polygon(self):
        """Expand the authored convex outline by one stud along its edge normals."""
        points = self.points
        side = 1 if area(points) > 0 else -1
        normals = []
        for (ax, az), (bx, bz) in zip(points, points[1:] + points[:1]):
            dx, dz = bx - ax, bz - az
            length = hypot(dx, dz)
            assert length > 0, self.name
            normals.append((side * dz / length, -side * dx / length))
        padded = []
        for i, (x, z) in enumerate(points):
            ax, az = normals[i - 1]
            bx, bz = normals[i]
            scale = FOOTPRINT_PAD / (1.0 + ax * bx + az * bz)
            padded.append((x + (ax + bx) * scale, z + (az + bz) * scale))
        return padded


def clip_polygon(subject, clip):
    """Intersect a possibly concave subject with a convex, counterclockwise clip."""
    result = subject
    for a, b in zip(clip, clip[1:] + clip[:1]):
        if not result:
            break
        clipped = []
        p = result[-1]
        side = cross(a, b, p)
        for q in result:
            opposite = cross(a, b, q)
            if (side < -1e-7) != (opposite < -1e-7):
                clipped.append(mix(p, q, side / (side - opposite)))
            if opposite >= -1e-7:
                clipped.append(q)
            p, side = q, opposite
        result = clipped
    return result


class FloorGrid:
    def __init__(self, floor_number, base, origin, step, heights, districts, footprints=(), ids=None):
        self.floor = floor_number
        self.base = float(base)
        self.origin = tuple(origin)
        self.step = step
        self.heights = np.asarray(heights, dtype=np.float64)
        self.valid = np.isfinite(self.heights)
        self.districts = districts
        self.footprints = list(footprints)
        self.ids = None if ids is None else np.asarray(ids)
        assert self.heights.ndim == 2 and self.valid.any()
        self.foot_bins = {}
        self.bin_width = 32
        for i, footprint in enumerate(self.footprints):
            a, b, c, d = footprint.bounds
            for cell in self.bins(a, b, c, d):
                self.foot_bins.setdefault(cell, []).append(i)

    @classmethod
    def load(cls, source):
        raw = json.loads(source.read_text(encoding="utf-8-sig"))
        assert raw["schemaVersion"] == 1, source
        grid = raw["grid"]
        base = raw["center"][1]
        districts = [
            District(d["id"], tuple(d["center"]), d["radius"], color_bytes(d["accent"]), color_bytes(d["accent2"]))
            for d in raw["districts"]
        ]
        footprints = []
        for f in raw["footprints"]:
            dx, dz, height = f.get("topPlane", (0, 0, f["topY"]))
            footprints.append(Footprint(f["name"], f["kind"], [tuple(p) for p in f["polygon"]], (height, dx, dz)))
        for i, hole in enumerate(raw["holes"]):
            x0, z0 = hole["min"]
            x1, z1 = hole["max"]
            points = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
            footprints.append(Footprint(f"Lift shaft {i + 1}", "shaft", points, (base, 0, 0), True))
        width, depth = grid["size"]
        heights = np.asarray(grid["heights"], dtype=np.float64).reshape(depth, width)
        ids = np.asarray(grid["districtIds"], dtype=int).reshape(depth, width)
        return cls(raw["floor"], base, grid["origin"], grid["step"], heights, districts, footprints, ids)

    def bins(self, x0, z0, x1, z1):
        width = self.bin_width
        for x in range(floor(x0 / width), floor(x1 / width) + 1):
            for z in range(floor(z0 / width), floor(z1 / width) + 1):
                yield x, z

    def near(self, x0, z0, x1, z1):
        found = set()
        for cell in self.bins(x0, z0, x1, z1):
            found.update(self.foot_bins.get(cell, ()))
        for i in sorted(found):
            footprint = self.footprints[i]
            a, b, c, d = footprint.bounds
            if a <= x1 and b <= z1 and c >= x0 and d >= z0:
                yield footprint

    def height(self, x, z):
        """Bilinear export interpolation with normalized weights at the shoreline."""
        height, width = self.heights.shape
        gx = np.clip((np.asarray(x) - self.origin[0]) / self.step, 0, width - 1.0001)
        gz = np.clip((np.asarray(z) - self.origin[1]) / self.step, 0, height - 1.0001)
        ix, iz = gx.astype(int), gz.astype(int)
        u, v = gx - ix, gz - iz
        samples = np.stack([self.heights[iz, ix], self.heights[iz, ix + 1],
                            self.heights[iz + 1, ix], self.heights[iz + 1, ix + 1]])
        weights = np.stack([(1 - u) * (1 - v), u * (1 - v), (1 - u) * v, u * v])
        present = np.isfinite(samples)
        used = np.sum(weights * present, axis=0)
        with np.errstate(invalid="ignore", divide="ignore"):
            return np.where(used > 1e-7,
                            np.nansum(samples * weights, axis=0) / np.maximum(used, 1e-7),
                            np.nan)

    def vertex_heights(self, points):
        x, z = np.asarray(points).T
        heights = self.height(x, z)
        invalid = np.flatnonzero(~np.isfinite(heights))
        for i in invalid:
            # Simplifying a coast can move a vertex slightly beyond the last sample.
            candidates = self.height(
                x[i] + self.step * np.asarray([0, -1, 1, 0, 0, -2, 2, 0, 0]),
                z[i] + self.step * np.asarray([0, 0, 0, -1, 1, 0, 0, -2, 2]),
            )
            samples = candidates[np.isfinite(candidates)]
            if not samples.size:
                raise ValueError(f"Floor {self.floor} outline lacks coverage at {points[i]}")
            heights[i] = samples[0]
        return heights

    def district(self, x, z):
        if self.ids is not None:
            iz = round((z - self.origin[1]) / self.step)
            ix = round((x - self.origin[0]) / self.step)
            if 0 <= iz < self.ids.shape[0] and 0 <= ix < self.ids.shape[1]:
                value = self.ids[iz, ix]
                if 1 <= value <= len(self.districts):
                    return self.districts[value - 1]
        return min(
            self.districts,
            key=lambda d: hypot(x - d.center[0], z - d.center[-1]) - d.radius * 0.4,
        )


def simplify(points, error):
    a, b = np.array(points[0]), np.array(points[-1])
    delta = b - a
    square = np.dot(delta, delta)
    if len(points) <= 2 or square <= 1e-9:
        return points
    offsets = np.array(points[1:-1]) - a
    fractions = np.clip(offsets @ delta / square, 0, 1)
    distances = np.sum((offsets - fractions[:, None] * delta) ** 2, axis=1)
    index = int(np.argmax(distances))
    if distances[index] <= error ** 2:
        return [points[0], points[-1]]
    middle = index + 1
    return simplify(points[:middle + 1], error)[:-1] + simplify(points[middle:], error)


def resample(loop, length):
    dense = []
    for a, b in zip(loop, loop[1:] + loop[:1]):
        pieces = max(1, ceil(hypot(a[0] - b[0], a[1] - b[1]) / length))
        dense.extend(mix(a, b, step / pieces) for step in range(pieces))
    return dense


def contours(grid):
    """Trace the occupied cells with consistently oriented coasts and holes."""
    mask = np.pad(grid.valid, 1)
    h, w = grid.valid.shape
    sides = ((-1, 0, (0, 0), (1, 0)), (0, 1, (1, 0), (1, 1)),
             (1, 0, (1, 1), (0, 1)), (0, -1, (0, 1), (0, 0)))
    graph = {}
    for dz, dx, a, b in sides:
        borders = grid.valid & ~mask[1 + dz:1 + dz + h, 1 + dx:1 + dx + w]
        for z, x in np.argwhere(borders):
            start, end = (x + a[0], z + a[1]), (x + b[0], z + b[1])
            graph.setdefault(start, []).append(end)
    rings = []
    while graph:
        start = min(graph)
        route = [start]
        current = start
        while True:
            options = graph[current]
            if len(options) == 1 or len(route) == 1:
                next_point = options.pop(0)
            else:
                previous = route[-2]
                next_point = max(options, key=lambda p: atan2(
                    cross(previous, current, p),
                    (current[0] - previous[0]) * (p[0] - current[0])
                    + (current[1] - previous[1]) * (p[1] - current[1]),
                ))
                options.remove(next_point)
            if not options:
                del graph[current]
            if next_point == start:
                break
            route.append(next_point)
            current = next_point
        ox, oz = grid.origin
        points = [(float(ox + (x - 0.5) * grid.step), float(oz + (z - 0.5) * grid.step)) for x, z in route]
        # Leave authored lift bores to the exact footprints when their raster contour overlaps.
        if area(points) < 0:
            center = tuple(np.mean(points, axis=0))
            if any(p.cut and inside(center, p.points) for p in grid.near(*center, *center)):
                continue
        half = len(points) // 2
        error = min(2.45, grid.step * 1.09)
        loop = simplify(points[:half + 1], error)[:-1] + simplify(points[half:] + points[:1], error)[:-1]
        if len(loop) >= 3:
            rings.append(resample(loop, 20))
    for hole in grid.footprints:
        if hole.cut:
            loop = hole.points[:]
            rings.append(loop if area(loop) < 0 else loop[::-1])
    assert any(area(ring) > 0 for ring in rings)
    return rings


def synthetic():
    """A small standalone art test with terraces, pads, a ridge and a through-shaft."""
    step = 2
    origin = (-120, -116)
    x, z = np.meshgrid(np.arange(-120, 122, step), np.arange(-116, 118, step))
    bearing = np.arctan2(z, x)
    shore = 101 + 8.8 * np.cos(bearing * 4 + 0.4) + 7.6 * np.sin(bearing * 7)
    radius = np.hypot(x, z)
    terrain = 1.8 * np.sin(x / 17) + 1.45 * np.sin((z - x) / 16)
    for cx, cz, rx, rz, rise in ((-39, 31, 43, 42, 19), (44, 37, 30, 36, 16), (31, -49, 42, 28, 12)):
        weight = np.maximum(0, 1 - ((x - cx) / rx) ** 2 - ((z - cz) / rz) ** 2)
        terrain += rise * np.minimum(1, weight * 1.55) ** 2
    terrain -= 6 * np.maximum(0, 1 - ((x + 53) / 30) ** 2 - ((z + 40) / 31) ** 2)
    terrain += np.clip(radius - (shore - 26), 0, 16) * (0.24 + 0.18 * np.sin(bearing * 4.6) ** 2)
    pads = [
        Footprint("Arrival Plaza", "plaza", [(-24, -23), (24, -23), (24, 23), (-24, 23)], (1.8, 0, 0)),
        Footprint("Stardust Approach", "path", [(-8, -75), (8, -75), (8, -23), (-8, -23)], (1.8, 0, 0)),
        Footprint("Crystal Shrine", "plaza", [(31, 23), (54, 23), (54, 44), (31, 44)], (14, 0, 0)),
        Footprint("Lift Bore", "shaft", [(-45, 0), (-32, 0), (-32, 13), (-45, 13)], (0, 0, 0), True),
    ]
    terrain[(radius > shore)] = np.nan
    for pad in pads:
        a, b, c, d = pad.bounds
        if not pad.cut:
            covered = (x >= a) & (x <= c) & (z >= b) & (z <= d) & np.isfinite(terrain)
            terrain[covered] = pad.height[0] - 0.22
    districts = [
        District("Duskwave", (-65, 32), 65, (216, 104, 255), (129, 97, 240)),
        District("Twilight Crystal", (55, 28), 75, (81, 232, 255), (113, 142, 255)),
        District("Stardust", (12, -49), 68, (255, 175, 108), (249, 112, 218)),
    ]
    return FloorGrid(1, 0, origin, step, terrain, districts, pads)
