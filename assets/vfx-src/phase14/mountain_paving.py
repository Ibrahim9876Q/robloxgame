"""Build the inclined floor ribbons from the exported walking planes."""

from math import hypot

from mathutils import Vector

from grid import area, inside
from surface import Geometry, hash_unit, palette_blend, tone

STONE = (50, 57, 86)
RIM = (87, 95, 122)
SKIRT = (28, 32, 54)


def join(target, source):
    target.join(source.vertices, source.faces, source.colors)


def sweep(points, profile, supports):
    """Arch a row across each station and seat it against the collision top."""
    directions = []
    for a, b in zip(points, points[1:]):
        dx, dz = b[0] - a[0], b[2] - a[2]
        length = hypot(dx, dz)
        assert length > 0.1, "Route has coincident sample points"
        directions.append(Vector((-dz / length, dx / length)))

    geo = Geometry("seam")
    row = len(profile)
    for i, (x, y, z) in enumerate(points):
        before = directions[max(0, i - 1)]
        after = directions[min(i, len(directions) - 1)]
        bisector = (before + after).normalized()
        normal = bisector / max(0.79, bisector.dot(after))
        for offset, rise, _ in profile:
            px, pz = x + normal.x * offset, z + normal.y * offset
            floor = max((foot.top(px, pz) for foot in supports if inside((px, pz), foot.points)),
                        default=y)
            geo.vertices.append((px, floor + rise, pz))
    for i in range(len(points) - 1):
        x, _, z = points[i]
        for j, (_, _, shade) in enumerate(profile[:-1]):
            a = i * row + j
            geo.faces.extend(((a, a + 1, a + row), (a + 1, a + row + 1, a + row)))
            if shade == STONE:
                shade = tone(shade, .93 + .16 * hash_unit(x, z, 31 + j))
            geo.colors.extend((shade, shade))
    return geo


def deck_profile(half):
    return ((-half, -.78, SKIRT), (-half, -.22, RIM), (-half + .74, .055, STONE),
            (-half + 1.56, .055, STONE), (0, .055, STONE), (half - 1.56, .055, STONE),
            (half - .74, .055, RIM), (half, -.22, SKIRT), (half, -.78, SKIRT))


def rail_profile(half, side):
    spine = side * (half - 1.32)
    return tuple((spine + x, y, shade) for x, y, shade in (
        (-.23, .052, (95, 111, 147)), (-.12, .19, (255, 255, 255)),
        (.12, .19, (132, 151, 183)), (.23, .052, (95, 111, 147))))


def flat_path(foot, number):
    """Bevel the exported approach slabs, preserving their tilted top planes."""
    geo = Geometry("seam")
    points = foot.points if area(foot.points) < 0 else foot.points[::-1]
    count = len(points)
    center_x = sum(x for x, _ in points) / count
    center_z = sum(z for _, z in points) / count
    for offset, height in ((0, -.76), (0, -.17), (.12, .059)):
        for x, z in points:
            distance = hypot(x - center_x, z - center_z)
            x += (center_x - x) * offset / distance
            z += (center_z - z) * offset / distance
            geo.vertices.append((x, foot.top(x, z) + height, z))
    for ring, shade in enumerate((SKIRT, RIM)):
        for i in range(count):
            a, b = ring * count + i, ring * count + (i + 1) % count
            geo.faces.extend(((a, b, b + count), (a, b + count, a + count)))
            geo.colors.extend((shade, shade))
    for i in range(1, count - 1):
        geo.faces.append((2 * count, 2 * count + i, 2 * count + i + 1))
        geo.colors.append(palette_blend(STONE, RIM, (number % 4) * .053))
    return geo
