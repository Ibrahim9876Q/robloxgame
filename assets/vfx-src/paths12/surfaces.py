"""Blender geometry and vertex finishes for the Phase 12 paving library."""

import math
import random

import bpy
from mathutils import noise, Vector


def blender_point(point):
    x, y, z = point
    return x, -z, y


def lerp(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def tint(rgb, change):
    return tuple(max(0, min(255, round(c + change))) for c in rgb)


def grain(x, z):
    return noise.noise_vector(Vector((x * 0.082, z * 0.082, 0.51)))[0]


class Mesh:
    def __init__(self):
        self.vertices = []
        self.faces = []
        self.colors = []
        self.materials = []

    def vertex(self, point, color):
        index = len(self.vertices)
        self.vertices.append(point)
        self.colors.append(tint(color, 0))
        return index

    def face(self, indices, material=0):
        self.faces.append(tuple(indices))
        self.materials.append(material)

    def plane(self, points, rgb, material=0):
        # Counterclockwise in Blender's XY plane faces up.
        area = sum(a[2] * b[0] - a[0] * b[2] for a, b in zip(points, points[1:] + points[:1]))
        indices = [self.vertex(point, rgb) for point in points]
        self.face(indices if area > 0 else indices[::-1], material)

    def join(self, other):
        offset = len(self.vertices)
        self.vertices.extend(other.vertices)
        self.colors.extend(other.colors)
        for face, material in zip(other.faces, other.materials, strict=True):
            self.face((offset + i for i in face), material)

    def object(self, name, collection, materials, origin=(0, 0, 0)):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(
            [blender_point(tuple(a - b for a, b in zip(point, origin))) for point in self.vertices],
            [], self.faces,
        )
        for material in materials:
            mesh.materials.append(material)
        mesh.update()
        colors = mesh.color_attributes.new(name="Inlaid color", type="BYTE_COLOR", domain="POINT")
        for slot, rgb in zip(colors.data, self.colors, strict=True):
            slot.color_srgb = tuple(channel / 255 for channel in rgb) + (1,)
        for polygon, material in zip(mesh.polygons, self.materials, strict=True):
            polygon.material_index = material
        obj = bpy.data.objects.new(name, mesh)
        obj.location = blender_point(origin)
        collection.objects.link(obj)
        return obj


def materials():
    entries = [
        ("Honed indigo slate", 0.61, 0.16, 0.14, 0.21),
        ("Crystal and enamel inlay", 0.31, 0.25, 0.42, 0.0),
        ("Midnight blue glass", 0.29, 0.13, 0.32, 0.035),
        ("Suspended silver and blue flecks", 0.39, 0.27, 0.34, 0.0),
    ]
    result = []
    for name, roughness, metallic, light, texture in entries:
        material = bpy.data.materials.new(name)
        material.use_nodes = True
        nodes = material.node_tree.nodes
        link = material.node_tree.links.new
        shader = nodes.get("Principled BSDF")
        color = nodes.new("ShaderNodeVertexColor")
        color.layer_name = "Inlaid color"
        link(color.outputs["Color"], shader.inputs["Base Color"])
        link(color.outputs["Color"], shader.inputs["Emission Color"])
        shader.inputs["Roughness"].default_value = roughness
        shader.inputs["Metallic"].default_value = metallic
        shader.inputs["Emission Strength"].default_value = light
        if name == "Midnight blue glass":
            shader.inputs["IOR"].default_value = 1.24
            shader.inputs["Specular IOR Level"].default_value = 0.16
            shader.inputs["Specular Tint"].default_value = (0.47, 0.63, 1, 1)
        if texture:
            coordinates = nodes.new("ShaderNodeTexCoord")
            rock = nodes.new("ShaderNodeTexNoise")
            rock.inputs["Scale"].default_value = 2.8
            rock.inputs["Detail"].default_value = 3.5
            bump = nodes.new("ShaderNodeBump")
            bump.inputs["Strength"].default_value = texture
            bump.inputs["Distance"].default_value = 0.10
            link(coordinates.outputs["Object"], rock.inputs["Vector"])
            link(rock.outputs["Fac"], bump.inputs["Height"])
            link(bump.outputs["Normal"], shader.inputs["Normal"])
        result.append(material)
    return result


def rim_loop(width, depth, radius, resolution=4):
    points = []
    for corner in range(4):
        start = corner * math.pi / 2
        x = math.copysign(width / 2 - radius, math.cos(start + math.pi / 4))
        z = -math.copysign(depth / 2 - radius, math.sin(start + math.pi / 4))
        for step in range(resolution + 1):
            angle = start + math.pi / 2 * step / resolution
            points.append((x + math.cos(angle) * radius, z - math.sin(angle) * radius))
    return points


def inset_loop(outline, depth, inset, mesh, color):
    max_x = max(p[0] for p in outline)
    max_z = max(p[1] for p in outline)
    return [mesh.vertex((x * (1 - inset / max_x), depth, z * (1 - inset / max_z)), color) for x, z in outline]


def connect(mesh, outside, inside, material=0):
    for i in range(len(outside)):
        j = (i + 1) % len(outside)
        mesh.face((outside[i], outside[j], inside[j], inside[i]), material)


def stroke(mesh, a, b, width, y, color, material=1):
    dx, dz = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dz)
    x, z = -dz * width / (2 * length), dx * width / (2 * length)
    ax, az = a
    bx, bz = b
    mesh.plane([(ax - x, y, az - z), (bx - x, y, bz - z),
                (bx + x, y, bz + z), (ax + x, y, az + z)], color, material)


def diamond(mesh, x, z, width, depth, y, color, material=1):
    mesh.plane([(x - width, y, z), (x, y, z - depth), (x + width, y, z),
                (x, y, z + depth)], color, material)


def ring_arc(mesh, center, radius, width, start, finish, y, color, steps):
    prior = None
    for i in range(steps + 1):
        angle = start + (finish - start) * i / steps
        dx, dz = math.cos(angle), -math.sin(angle)
        x, z = center
        row = [mesh.vertex((x + dx * r, y, z + dz * r), color)
               for r in (radius + width / 2, radius - width / 2)]
        if prior:
            mesh.face((prior[0], row[0], row[1], prior[1]), 1)
        prior = row


def medallion(mesh, center, radius, accent, secondary=False):
    color = lerp((51, 58, 91), accent, 0.55)
    shadow = lerp((44, 57, 76), accent, 0.30)
    y = 0.025
    for segment in range(8):
        angle = segment * math.tau / 8
        ring_arc(mesh, center, radius, 0.14, angle + 0.052, angle + math.tau / 8 - 0.052, y, color, 8)
        ring_arc(mesh, center, radius * 0.87, 0.075, angle + 0.10, angle + math.tau / 8 - 0.10, y, shadow, 6)
        dx, dz = math.cos(angle), math.sin(angle)
        a = (center[0] + dx * radius * 0.65, center[1] + dz * radius * 0.65)
        b = (center[0] + dx * radius * 1.10, center[1] + dz * radius * 1.10)
        stroke(mesh, a, b, 0.105, y + 0.007, color)
        if segment % 2 == 0:
            diamond(mesh, b[0], b[1], 0.23, 0.23, y + 0.014, color)
    if secondary:
        x, z = center
        for index in range(4):
            angle = index * math.pi / 2
            dx, dz = math.cos(angle), math.sin(angle)
            length = radius * (0.62 if index % 2 == 0 else 0.49)
            points = [(x + dx * length, y, z + dz * length),
                      (x - dz * 0.54, y, z + dx * 0.54), (x, y, z)]
            mesh.plane(points, color)
            mesh.plane([points[0], points[2], (x + dz * 0.54, y, z - dx * 0.54)], shadow)


def deck(width, depth, thickness, accent, rune=None):
    mesh = Mesh()
    outline = rim_loop(width, depth, min(depth * 0.12, 0.92))
    rings = [
        inset_loop(outline, -thickness, 0.08, mesh, (20, 22, 40)),
        inset_loop(outline, -min(0.32, thickness * 0.55), 0.0, mesh, (30, 34, 57)),
        inset_loop(outline, -0.031, 0.28, mesh, (67, 78, 108)),
        inset_loop(outline, 0, 0.73, mesh, (48, 55, 82)),
    ]
    for lower, upper in zip(rings, rings[1:]):
        connect(mesh, lower, upper)
    mesh.face(rings[0][::-1])
    # Interior centers follow the edge fans so the slate hue changes slowly.
    inner = [mesh.vertex((x * 0.48, 0, z * 0.48), tint((51, 59, 87), grain(x, z) * 16)) for x, z in outline]
    connect(mesh, rings[-1], inner)
    center = mesh.vertex((0, 0, 0), (43, 50, 76))
    for i, start in enumerate(inner):
        mesh.face((start, inner[(i + 1) % len(inner)], center))
    dark = lerp((54, 61, 91), accent, 0.28)
    enamel = lerp((61, 68, 97), accent, 0.61)
    end = depth / 2 - 1.6
    for side in (-1, 1):
        x = side * (width / 2 - 1.16)
        stroke(mesh, (x, -end), (x, end), 0.13, 0.011, dark)
        for i in range(max(2, int(depth / 8))):
            z = -end + (end * 2) * (i + 0.5) / max(2, int(depth / 8))
            stroke(mesh, (x, z - 1.17), (x, z + 1.17), 0.20, 0.02, enamel)
            diamond(mesh, x, z, 0.27, 0.48, 0.029, enamel)
            x2 = x - side * 0.65
            stroke(mesh, (x2, z - 0.78), (x2, z + 0.78), 0.09, 0.014, dark)
        for part in (-1, 1):
            # Broad fields of mauve-blue slate meeting in oblique hairline joints.
            x2 = x - side * 1.6
            z = part * (depth / 2 - 1.75)
            outside = [(x2, z), (x2 - side * width * 0.13, z),
                       (x2 - side * width * 0.27, z - part * depth * 0.29),
                       (x2, z - part * depth * 0.18)]
            shade = lerp((52, 59, 86), accent, 0.055)
            mesh.plane([(a, 0.011, b) for a, b in outside], tint(shade, part * 3), 0)
            for a, b in zip(outside, outside[1:]):
                stroke(mesh, a, b, 0.04, 0.019, tint(shade, -7), 0)
    if rune:
        center, radius, compass = rune
        medallion(mesh, center, radius, accent, compass)
    return mesh


def midnight(width, depth, thickness, palette, seed, apron=None):
    mesh = Mesh()
    outline = rim_loop(width, depth, min(width, depth) * 0.043, 6)
    if apron:
        base = rim_loop(*apron, 0.58, 6)
        bottom = inset_loop(base, -thickness, 0.06, mesh, (14, 17, 33))
        shoulder = inset_loop(base, -0.43, 0.02, mesh, (27, 37, 63))
    else:
        bottom = inset_loop(outline, -thickness, 0.05, mesh, (14, 17, 33))
        shoulder = inset_loop(outline, -0.23, 0.0, mesh, (24, 31, 56))
    edge = inset_loop(outline, -0.065, 0.0, mesh, tuple(palette))
    lip = inset_loop(outline, -0.015, 0.55, mesh, tint(palette, 12))
    socket = inset_loop(outline, -0.004, 1.12, mesh, tint(palette, -10))
    inner = inset_loop(outline, 0.0, 1.75, mesh, (18, 26, 52))
    for lower, upper, index in [(bottom, shoulder, 0), (shoulder, edge, 0), (edge, lip, 2), (lip, socket, 2), (socket, inner, 2)]:
        connect(mesh, lower, upper, index)
    mesh.face(bottom[::-1])
    rng = random.Random(seed)
    prev = inner
    for factor in (0.86, 0.70, 0.54, 0.39, 0.25, 0.12):
        loop = []
        for i, (x, z) in enumerate(outline):
            x, z = x * factor, z * factor
            # Break the analytic radial pattern without changing the surface plane.
            jitter = 1 + 0.035 * math.sin(i * 1.79 + seed)
            x, z = x * jitter, z * jitter
            vein = (0.5 + 0.5 * math.cos(z * 0.06 + x * 0.055 + 1.9 * grain(x, z))) ** 5
            tone = (round(10 + vein * 8), round(15 + vein * 14), round(33 + vein * 20))
            loop.append(mesh.vertex((x, 0, z), tone))
        connect(mesh, prev, loop, 2)
        prev = loop
    center = mesh.vertex((0, 0, 0), (11, 17, 36))
    for i in range(len(prev)):
        mesh.face((prev[i], prev[(i + 1) % len(prev)], center), 2)
    for index in range(round(width * depth * 0.014)):
        x, z = rng.uniform(-0.43, 0.43) * width, rng.uniform(-0.43, 0.43) * depth
        star = index % 19 == 0
        radius = rng.uniform(0.045, 0.135) * (1.75 if star else 1)
        shade = rng.randint(0, 30)
        color = (63 + shade, 84 + shade, 125 + shade) if star else (29 + shade, 42 + shade, 69 + shade)
        if star:
            points = []
            for corner in range(8):
                angle = corner * math.pi / 4
                size = radius if corner % 2 == 0 else radius * 0.25
                points.append((x + math.cos(angle) * size, 0.016, z + math.sin(angle) * size * 1.3))
            mesh.plane(points, color, 3)
        else:
            diamond(mesh, x, z, radius, radius * rng.uniform(0.68, 1.25), 0.012, color, 3)
    # Keep the soft edge interrupted by four short carved markers at the axes.
    for x, z, dx, dz in [(width / 2 - 1.43, 0, 0, 1), (-width / 2 + 1.43, 0, 0, 1),
                          (0, depth / 2 - 1.43, 1, 0), (0, -depth / 2 + 1.43, 1, 0)]:
        color = tint(palette, 20)
        stroke(mesh, (x - dx * 1.45, z - dz * 1.45), (x + dx * 1.45, z + dz * 1.45), 0.16, 0.014, color)
        diamond(mesh, x, z, 0.29 + dx * 0.32, 0.29 + dz * 0.32, 0.025, tint(color, 12))
    return mesh
