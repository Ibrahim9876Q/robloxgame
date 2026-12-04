"""Swept ribbons following MapPaths center lines and their existing collision grade."""

import json
import math
import re
from bisect import bisect_left
from collections import defaultdict

from surfaces import Mesh, grain, lerp, tint


def area(a, b, c):
    return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])


def group(items, width):
    return list(zip(*(iter(items),) * width, strict=True))


def luau_array(code, name, cast):
    value = re.search(r"\b" + name + r"\s*=\s*\{([^}]*)\}", code)[1]
    return [cast(match) for match in re.findall(r"-?\d+(?:\.\d+)?", value)]


class Terrain:
    """Sample the actual quantized Phase 11 surface, also used in previews."""

    def __init__(self, root, floor):
        self.faces = []
        self.bins = defaultdict(list)
        folder = root / "src/server/World/MapMesh/Data"
        for name in sorted(folder.glob(f"floor{floor}_surface*.luau")):
            code = name.read_text(encoding="ascii")
            origin = luau_array(code, "origin", float)
            quantum = float(re.search(r"quantum = ([\d.]+)", code)[1])
            vertices = [tuple(round(a + b * quantum, 5) for a, b in zip(origin, p))
                        for p in group(luau_array(code, "vertices", int), 3)]
            palette = [(code >> 16, (code >> 8) & 255, code & 255) for code in luau_array(code, "colors", int)]
            shades = luau_array(code, "faceColors", int)
            for face, shade in zip(group(luau_array(code, "indices", int), 3), shades, strict=True):
                points = tuple(vertices[v - 1] for v in face)
                self.faces.append((points, palette[shade - 1]))
                x, _, z = zip(*points)
                for ix in range(math.floor(min(x) / 8), math.floor(max(x) / 8) + 1):
                    for iz in range(math.floor(min(z) / 8), math.floor(max(z) / 8) + 1):
                        self.bins[ix, iz].append(points)
        assert self.faces, f"No existing terrain on floor {floor}"

    def height(self, x, z):
        best = -math.inf
        for a, b, c in self.bins[math.floor(x / 8), math.floor(z / 8)]:
            a2, b2, c2 = ((p[0], p[2]) for p in (a, b, c))
            total = area(a2, b2, c2)
            if abs(total) < 1e-9:
                continue
            u, v = area(a2, (x, z), c2) / total, area(a2, b2, (x, z)) / total
            if u >= -1e-8 and v >= -1e-8 and u + v <= 1 + 1e-8:
                best = max(best, a[1] + u * (b[1] - a[1]) + v * (c[1] - a[1]))
        return best


def distance(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def polygon_margin(point, polygon):
    inside = 1 if area(*polygon[:3]) > 0 else -1
    return min(area(a, b, point) * inside / distance(a, b) for a, b in zip(polygon, polygon[1:] + polygon[:1]))


def height_at(foot, point):
    x, z = point
    a, b, c = foot["topPlane"]
    return a * x + b * z + c


class Path:
    def __init__(self, entry, footprints):
        self.start = tuple(entry["start"][i] for i in (0, 2))
        self.end = tuple(entry["finish"][i] for i in (0, 2))
        self.length = distance(self.start, self.end)
        self.forward = tuple((b - a) / self.length for a, b in zip(self.start, self.end))
        self.side = -self.forward[1], self.forward[0]
        self.bend, self.width, self.accent = entry["bend"], entry["width"], entry["accent"]
        self.id = entry["id"]
        self.floor = entry["floor"]
        self.limits = (0, 1)
        if self.id == "pale_hollow":
            # Continue the original straight spokes into the new beveled field edge.
            self.limits = (0, 1 + 0.44 / self.length) if self.start[1] > 0 else (-2.94 / self.length, 1)
        self.feet = []
        for foot in footprints:
            name = foot["name"]
            if foot["kind"] != "path" or not name.startswith(entry["parent"] + ".") or name.endswith("Lift Approach"):
                continue
            polygon = foot["polygon"]
            center = tuple(sum(v) / len(v) for v in zip(*polygon))
            if len(polygon) == 4 and distance(center, self.point(self.project(center))) < self.width * 0.68:
                self.feet.append(foot)
        assert self.feet, entry

    def project(self, point):
        delta = tuple(p - s for p, s in zip(point, self.start))
        t = sum(a * b for a, b in zip(delta, self.forward)) / self.length
        return min(self.limits[1], max(self.limits[0], t))

    def point(self, t):
        amount = self.bend * math.sin(math.pi * t) ** 2
        return tuple(a + d * self.length * t + n * amount for a, d, n in zip(self.start, self.forward, self.side))

    def station(self, t, lateral):
        x, z = self.point(t)
        lateral_change = self.bend * math.pi * math.sin(math.tau * t)
        dx = self.forward[0] * self.length + self.side[0] * lateral_change
        dz = self.forward[1] * self.length + self.side[1] * lateral_change
        norm = math.hypot(dx, dz)
        return x - dz * lateral / norm, z + dx * lateral / norm

    def support(self, t):
        point = self.point(t)
        nearest = [(polygon_margin(point, foot["polygon"]), height_at(foot, point), foot) for foot in self.feet]
        containing = [triple for triple in nearest if triple[0] > -0.009]
        if containing:
            return max(containing, key=lambda item: item[1])[2]
        return max(nearest, key=lambda item: item[0])[2]

    def samples(self, softened_risers=False):
        start, end = self.limits
        curvature = abs(self.bend) * 2 * math.pi ** 2 / self.length ** 2
        interval = min(8.4, math.sqrt(8 * 0.10 / curvature)) if curvature else 10.2
        count = max(1, math.ceil(self.length * (end - start) / interval))
        times = [start + (end - start) * i / count for i in range(count + 1)]
        ordinary = times[:]
        # Use center-line intersections with the existing stair boundaries.
        # Ordinary slopes share interpolating stations, and staircase risers are preserved.
        previous_t, previous = start, self.support(start + 1e-5)
        for step in range(1, math.ceil(self.length / 0.32) + 1):
            t = min(end, start + step * 0.32 / self.length)
            current = self.support(t)
            if current is not previous and any(f["name"].endswith("Terrace Stair") for f in (current, previous)):
                low, high = previous_t, t
                for _ in range(12):
                    mid = (low + high) * 0.5
                    if self.support(mid) is previous:
                        low = mid
                    else:
                        high = mid
                switch = (low + high) * 0.5
                point = self.point(switch)
                rise = height_at(current, point) - height_at(previous, point)
                if abs(rise) > 0.11:
                    bevel = min(0.22, max(0.10, abs(rise) * 0.28)) if softened_risers else 0.035
                    before = max(start, switch - (bevel if rise > 0 else 0.035) / self.length)
                    after = min(end, switch + (bevel if rise < 0 else 0.035) / self.length)
                    times.extend([before, after])
                    ordinary = [point for point in ordinary if abs(point - switch) * self.length > 0.29]
            previous_t, previous = t, current
        times = [*times[count + 1:], *ordinary, start, end]
        result = []
        for t in sorted(set(times)):
            if not result or (t - result[-1]) * self.length >= 0.028:
                result.append(t)
        if softened_risers:
            for foot in self.feet:
                if not foot["name"].endswith("Terrace Stair"):
                    continue
                center = tuple(sum(axis) / 4 for axis in zip(*foot["polygon"]))
                t = self.project(center)
                index = bisect_left(result, t)
                if index == 0 or index == len(result) or self.support(t) is not foot:
                    continue
                a, b = result[index - 1:index + 1]
                y0, y1 = (height_at(self.support(p), self.point(p)) for p in (a, b))
                grade = y0 + (y1 - y0) * (t - a) / (b - a)
                if abs(grade - height_at(foot, self.point(t))) > 0.055:
                    result.insert(index, t)
        return result


def sweep(path, terrain, upper=False):
    mesh = Mesh()
    half = path.width / 2
    # From the left underside through two bevels and narrow crystal fillets to the right underside.
    fillet = lerp((49, 63, 91), path.accent, 0.51)
    collar = lerp((53, 66, 96), path.accent, 0.19)
    profile = [(-half, -0.56, (23, 30, 50)), (-half, -0.18, collar),
               (-half + 0.37, -0.006, fillet), (-half + 0.53, 0.001, fillet),
               (-half + 0.70, 0.0, (55, 67, 96)), (0, 0.0, (51, 59, 88)),
               (half - 0.70, 0.0, (55, 67, 96)), (half - 0.53, 0.001, fillet),
               (half - 0.37, -0.006, fillet), (half, -0.18, collar), (half, -0.56, (23, 30, 50))]
    if upper:
        del profile[5]
    crystal = (2, len(profile) - 4)
    previous = None
    first = None
    peak_raise = 0
    for t in path.samples(softened_risers=upper and path.floor == 3):
        foot = path.support(t)
        row = []
        for i, (lateral, rise, rgb) in enumerate(profile):
            x, z = path.station(t, lateral)
            collider = height_at(foot, (x, z))
            ground = terrain.height(x, z)
            bump = max(0, ground + 0.078 - (collider + 0.035)) if 2 <= i <= len(profile) - 3 else 0
            peak_raise = max(peak_raise, bump)
            y = collider + 0.035 + rise + bump
            if i in (0, len(profile) - 1) and math.isfinite(ground):
                y = min(y, ground - 0.09)
            bias = 2 * round((9 * grain(x, z) + 3 * math.sin(t * path.length * 0.31 + i * 0.8)) / 2)
            row.append(mesh.vertex((x, y, z), tint(rgb, bias)))
        if previous:
            for i in range(len(row) - 1):
                mesh.face((previous[i], previous[i + 1], row[i + 1], row[i]), 1 if i in crystal else 0)
        else:
            first = row
        previous = row
    mesh.face(first[::-1])
    mesh.face(previous)

    def inset(t, lateral, y_offset):
        x, z = path.station(t, lateral)
        foot = path.support(t)
        return x, max(height_at(foot, (x, z)) + 0.035, terrain.height(x, z) + 0.078) + y_offset, z

    for marker in range(1, math.floor(path.length / 9.9) + 1):
        t = marker * 9.7 / path.length
        if t > 0.92 or path.support(t)["name"].endswith("Terrace Stair"):
            continue
        if path.support(t - 0.55 / path.length) is not path.support(t + 0.55 / path.length):
            continue
        for side in (-1, 1):
            x = side * (half - 1.24)
            bright = lerp(fillet, (179, 190, 224), 0.19)
            dt = 0.51 / path.length
            mesh.plane([inset(t - dt, x, 0.018), inset(t, x + 0.195, 0.018),
                        inset(t + dt, x, 0.018), inset(t, x - 0.195, 0.018)], bright, 1)
            mesh.plane([inset(t - dt * 0.64, x - side * 0.44, 0.016), inset(t, x - side * 0.34, 0.016),
                        inset(t + dt * 0.64, x - side * 0.44, 0.016), inset(t, x - side * 0.54, 0.016)], collar, 1)
    print(f"Floor {path.floor} {path.id} | {len(mesh.faces)} faces | raised at terrain by {peak_raise:.2f}")
    return mesh


def build_routes(layout, root, floors=(1, 2, 3), upper=False):
    districts = {
        1: [("pale_hollow", "rune_sanctum", "aura_shrine")],
        2: [("storm_spire", "starfall_isle"), ("twilight_field", "lunar_crater"), ("comet_reach", "rift")],
        3: [("astral_field", "solar_array"), ("nebula_drift", "void_singularity"), ("constellation_peak",)],
    }
    for floor in floors:
        filename = root / "build/map-export" / f"floor{floor}.json"
        info = json.loads(filename.read_text(encoding="utf-8-sig"))
        terrain = Terrain(root, floor)
        floor_paths = [entry for entry in layout["paths"] if entry["floor"] == floor]
        assert {path["id"] for path in floor_paths} == {id for ids in districts[floor] for id in ids}
        for index, ids in enumerate(districts[floor], 1):
            mesh = Mesh()
            for entry in floor_paths:
                if entry["id"] in ids:
                    mesh.join(sweep(Path(entry, info["footprints"]), terrain, upper=upper))
            origin = tuple(round((min(axis) + max(axis)) / 2, 2) for axis in zip(*mesh.vertices))
            yield f"floor{floor}_paths{index:02d}", mesh, origin
