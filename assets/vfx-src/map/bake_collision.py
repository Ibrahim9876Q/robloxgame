"""Bake server-only, invisible Part colliders from the padded Blender map."""

import argparse
import json
import math
import re
import sys
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True

from grid import FOOTPRINT_PAD, FloorGrid, clip_polygon

ROOT = HERE.parents[2]
ART = ROOT / "src/server/World/MapMesh/Data"
OUTPUT = ROOT / "src/server/World/MapMesh/Collision"
EXPORT = ROOT / "build/map-export"
CELL = 116
CHUNK = 38.67
CLEARANCE = 0.41
FIT_TOLERANCE = 1.35
MIN_SIZE = 12
SHORE_SIZE = 19
MAX_SLOPE = math.tan(math.radians(33))


def numbers(lua, field):
    body = re.search(rf"\b{field}\s*=\s*\{{([^}}]+)\}}", lua, flags=re.S).group(1)
    return [float(value) for value in re.findall(r"-?\d+(?:\.\d+)?", body)]


def source_faces(floor, art):
    paths = sorted(art.glob(f"floor{floor}_surface*.luau"))
    if not paths:
        raise FileNotFoundError(f"No Floor {floor} surface chunks in {art}")
    for path in paths:
        lua = path.read_text(encoding="utf-8")
        origin = numbers(lua, "origin")
        quantum = float(re.search(r"\bquantum\s*=\s*([\d.]+)", lua).group(1))
        values = numbers(lua, "vertices")
        indices = [int(value) - 1 for value in numbers(lua, "indices")]
        points = [tuple(origin[axis] + values[i + axis] * quantum for axis in range(3))
                  for i in range(0, len(values), 3)]
        for i in range(0, len(indices), 3):
            yield [points[index] for index in indices[i:i + 3]]


class Surface:
    def __init__(self, floor, art):
        self.index = defaultdict(list)
        for a, b, c in source_faces(floor, art):
            u = tuple(bi - ai for ai, bi in zip(a, b))
            v = tuple(ci - ai for ai, ci in zip(a, c))
            det = u[0] * v[2] - u[2] * v[0]
            if det >= 0:
                continue
            for i in range(math.floor(min(a[0], b[0], c[0]) / 24), math.floor(max(a[0], b[0], c[0]) / 24) + 1):
                for j in range(math.floor(min(a[2], b[2], c[2]) / 24), math.floor(max(a[2], b[2], c[2]) / 24) + 1):
                    self.index[i, j].append((a, u, v, 1 / det))

    def height(self, x, z):
        top = None
        for a, u, v, inv in self.index.get((math.floor(x / 24), math.floor(z / 24)), ()):
            dx, dz = x - a[0], z - a[2]
            s = (dx * v[2] - dz * v[0]) * inv
            t = (u[0] * dz - u[2] * dx) * inv
            if s >= -1e-6 and t >= -1e-6 and s + t <= 1.000001:
                y = a[1] + s * u[1] + t * v[1]
                top = y if top is None else max(top, y)
        return top


def overlap(a, b):
    return a[0] < b[2] and a[2] > b[0] and a[1] < b[3] and a[3] > b[1]


def sections(bounds, holes):
    """Keep the previous logical tile boundaries and partition along lift walls."""
    x0, z0, x1, z1 = bounds
    relevant = [hole for hole in holes if overlap(bounds, hole)]
    xs = sorted({x0, x1} | {x for hole in relevant for x in (hole[0], hole[2]) if x0 < x < x1})
    zs = sorted({z0, z1} | {z for hole in relevant for z in (hole[1], hole[3]) if z0 < z < z1})
    for a, b in zip(xs, xs[1:]):
        for c, d in zip(zs, zs[1:]):
            section = a, c, b, d
            if not any(overlap(section, hole) for hole in relevant):
                yield section


def projection(x, z, width, depth, sx, sz):
    """Projected top of a sloped box that covers the requested XZ rectangle."""
    u = 1 / math.sqrt(1 + sx * sx)
    n = 1 / math.sqrt(1 + sx * sx + sz * sz)
    vx, vz = -sx * sz * u * n, (1 + sx * sx) * u * n
    length = depth / vz
    breadth = (width + abs(vx) * length) / u
    corners = [(x + a * u * breadth / 2 + b * vx * length / 2, z + b * depth / 2)
               for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    return breadth, length, corners


def fitted_plane(grid, surface, bounds, holes):
    x0, z0, x1, z1 = bounds
    x, z = (x0 + x1) / 2, (z0 + z1) / 2
    w, d = x1 - x0, z1 - z0
    points = []
    for i in range(5):
        for j in range(5):
            xx, zz = x0 + w * i / 4, z0 + d * j / 4
            yy = surface.height(xx, zz)
            if yy is not None:
                points.append((xx, yy, zz))
    if not points:
        return None, 0, False

    top = surface.height(x, z)
    partial = len(points) != 25
    if top is None:
        return None, 0, partial
    def at(xx, zz):
        height = surface.height(xx, zz)
        return top if height is None else height

    if partial:
        sx = (at(x1, z) - at(x0, z)) / w
        sz = (at(x, z1) - at(x, z0)) / d
    else:
        # The centered regular sample lattice makes the two least-squares axes independent.
        sx = sum((xx - x) * yy for xx, yy, _ in points) / sum((xx - x) ** 2 for xx, _, _ in points)
        sz = sum((zz - z) * yy for _, yy, zz in points) / sum((zz - z) ** 2 for _, _, zz in points)
    n = max(1, math.hypot(sx, sz) / MAX_SLOPE)
    sx, sz = sx / n, sz / n
    rw, rd, polygon = projection(x, z, w, d, sx, sz)
    xs, zs = zip(*polygon)
    bounds = min(xs), min(zs), max(xs), max(zs)
    if any(overlap(bounds, hole) for hole in holes):
        # With a single slope axis the projection is axis-aligned at a shaft wall.
        sx, sz = (sx, 0) if abs(sx) >= abs(sz) else (0, sz)
        rw, rd, polygon = projection(x, z, w, d, sx, sz)
        bounds = x0, z0, x1, z1

    shift = sorted(yy - (sx * (xx - x) + sz * (zz - z)) for xx, yy, zz in points)
    y = shift[len(shift) // 2] - 0.19
    margin = FOOTPRINT_PAD * 1.5
    for foot in grid.near(bounds[0] - margin, bounds[1] - margin, bounds[2] + margin, bounds[3] + margin):
        if foot.cut:
            continue
        for px, pz in clip_polygon(foot.clearance_polygon, polygon):
            y = min(y, foot.top(px, pz) - CLEARANCE - sx * (px - x) - sz * (pz - z))

    errors = sorted(abs(y + sx * (xx - x) + sz * (zz - z) - yy) for xx, yy, zz in points)
    error = errors[math.ceil(len(errors) * 0.9) - 1]
    return (x, y, z, rw, rd, sx, sz), error, partial


def pieces(grid, surface, bounds, holes, result, depth=0):
    size = max(bounds[2] - bounds[0], bounds[3] - bounds[1])
    part, error, partial = fitted_plane(grid, surface, bounds, holes)
    if depth < 3 and (error > FIT_TOLERANCE and size > MIN_SIZE or partial and size > SHORE_SIZE):
        x0, z0, x1, z1 = bounds
        mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
        for a, b in ((x0, mx), (mx, x1)):
            for c, d in ((z0, mz), (mz, z1)):
                pieces(grid, surface, (a, c, b, d), holes, result, depth + 1)
    elif part:
        result.append(part)


def write_tile(path, floor, records):
    lines = ["--!strict", "-- Generated by assets/vfx-src/map/bake_collision.py.", "-- stylua: ignore",
             f"return {{ floor = {floor}, boxes = {{"]
    for box in records:
        lines.append("\t" + ", ".join(f"{v:.5f}" for v in box) + ",")
    lines.append("} }\n")
    path.write_text("\n".join(lines), encoding="utf-8", newline="\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--floor", type=int, choices=(1, 2, 3))
    parser.add_argument("--art", type=Path, default=ART)
    parser.add_argument("--output", type=Path, default=OUTPUT)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    floors = (args.floor,) if args.floor else (1, 2, 3)
    emitted = set()
    for floor in floors:
        source = EXPORT / f"floor{floor}.json"
        layout = json.loads(source.read_text(encoding="utf-8"))
        grid = FloorGrid.load(source)
        surface = Surface(floor, args.art)
        # Reserve 0.12 studs inside each wall for the short tilted box's bottom edge.
        holes = [(item["min"][0] - .12, item["min"][1] - .12, item["max"][0] + .12, item["max"][1] + .12)
                 for item in layout["holes"]]
        extent = math.ceil((layout["radius"] + 32) / CELL)
        count = boxes = 0
        for i in range(-extent, extent):
            for j in range(-extent, extent):
                for x0, z0, x1, z1 in sections((i * CELL, j * CELL, (i + 1) * CELL, (j + 1) * CELL), holes):
                    records = []
                    rows, cols = math.ceil((z1 - z0) / CHUNK), math.ceil((x1 - x0) / CHUNK)
                    for a in range(cols):
                        for b in range(rows):
                            w, d = (x1 - x0) / cols, (z1 - z0) / rows
                            bounds = x0 + a * w, z0 + b * d, x0 + (a + 1) * w, z0 + (b + 1) * d
                            pieces(grid, surface, bounds, holes, records)
                    if records:
                        count += 1
                        boxes += len(records)
                        path = args.output / f"floor{floor}_collision{count:03}.luau"
                        write_tile(path, floor, records)
                        emitted.add(path)
        print(f"floor {floor} {count} collision tiles, {boxes} primitive boxes")
    for floor in floors:
        for path in args.output.glob(f"floor{floor}_collision*.luau"):
            if path not in emitted:
                path.unlink()


if __name__ == "__main__":
    main()
