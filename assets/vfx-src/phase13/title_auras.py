"""Model, preview, and bake the seven Phase 13 equipped title auras in Blender."""

import argparse
from math import cos, pi, sin, tau
from pathlib import Path
import sys

import bpy
from mathutils import Vector

SOURCE = Path(__file__).resolve()
sys.dont_write_bytecode = True
sys.path.insert(0, str(SOURCE.parents[1] / "blender-vfx"))
from model_vfx import Shape, WHITE, material, pack, polar, rgb, taper, tint, to_object

ROOT = SOURCE.parents[3]
PREVIEWS = ROOT / "build/screenshots/phase13/blender/agent5"
ART = ROOT / "assets/models/phase13"
DATA = ROOT / "src/shared/Mesh/Data/vfx"
DARK = rgb("21103f")


def ribbon(shape, radius, start, extent, width, colors, steps=32, height=0, ripple=0):
    shape.sweep(
        lambda t: polar(radius(t), start + t * extent, height + ripple * sin(t * tau + start)),
        width, lambda i: tint(*colors, (0.1 + 0.9 * sin(pi * (i // 2) / steps))),
        count=steps, guide=(0, 1, 0),
    )


def band(shape, r0, r1, start, extent, color, *, count=32, plane="floor", lift=0):
    def point(radius, angle):
        x, y, z = polar(radius, angle, lift)
        return (x, -z, y) if plane == "wall" else (x, y, z)

    vertices, faces = [], []
    for i in range(count + 1):
        a = start + extent * i / count
        vertices.extend((point(r0, a), point(r1, a)))
        if i < count:
            n = 2 * i
            faces.extend(((n, n + 1, n + 3), (n, n + 3, n + 2)))
    shape.add(vertices, faces, color)


def sphere(shape, center, radius, dark, light, count=12, rings=6):
    x, y, z = center
    vertices = [(x, y, z - radius)]
    for j in range(1, rings):
        a = pi * j / rings
        for i in range(count):
            vx, vy, vz = polar(radius * sin(a), tau * i / count, -radius * cos(a))
            vertices.append((x + vx, y + vy, z + vz))
    vertices.append((x, y, z + radius))
    faces = []
    for i in range(count):
        nxt = (i + 1) % count
        faces.append((0, 1 + nxt, 1 + i))
        for row in range(rings - 2):
            a, b = 1 + row * count + i, 1 + row * count + nxt
            faces.extend(((a, b, b + count), (a, b + count, a + count)))
        offset = 1 + (rings - 2) * count
        faces.append((offset + i, offset + nxt, len(vertices) - 1))
    shape.add(vertices, faces, lambda i: tint(dark, light, 0.5 + 0.49 * sin(i * 0.83)))


def diamond(shape, x, z, w, h, color, y=0):
    shape.add([(x, y, z + h), (x - w, y, z), (x, y, z - h), (x + w, y, z),
               (x, y - w * 0.42, z)],
              [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (0, 3, 2), (0, 2, 1)],
              lambda i: color if i % 2 else tint(color, WHITE, 0.57))


def nebula():
    crown, planets = Shape(), Shape()
    shades = [rgb(c) for c in ("a65afa", "69e4ff", "fa97ff", "4d64bd")]
    for i in range(6):
        radius = 4 + i % 3 * 0.46
        ribbon(crown, lambda t: radius + 0.3 * sin(t * tau), i * tau / 6, 1.37,
               lambda t: 0.24 * taper(t), (shades[i % 4], shades[(i + 1) % 4]),
               28, (i % 3 - 1) * 0.34, 0.26)
    for i in range(5):
        a = i * tau / 5 - 0.35
        r = 3.7 + (i % 3) * 0.62
        x, y, z = polar(r, a, 0.52 * sin(a * 2) + 0.16)
        size = (0.65, 0.4, 0.83, 0.48, 0.56)[i]
        sphere(planets, (x, y, z), size, tint(DARK, shades[i % 4], 0.36), shades[i % 4])
        if i in (0, 2):
            for j in range(22):
                angle, after = j * tau / 22, (j + 1) * tau / 22
                points = []
                for rad, theta in ((1.35, angle), (1.63, angle), (1.63, after), (1.35, after)):
                    dx, dy, _ = polar(rad * size, theta)
                    points.append((x + dx, y + dy, z + 0.32 * dx))
                planets.add(points, [(0, 1, 2), (0, 2, 3)], shades[(i + 1) % 4])
    return crown, planets


def starfall():
    astrolabe, comets = Shape(), Shape()
    ice, gold, blue = map(rgb, ("8dd9ff", "ffda91", "426cdf"))
    for i in range(8):
        a = i * tau / 8
        band(astrolabe, 4.1, 4.2, a + 0.09, 0.60, blue, plane="wall", count=12)
        band(astrolabe, 4.59, 4.64, a - 0.20, 0.40, ice, plane="wall", count=8)
        diamond(astrolabe, cos(a) * 4.6, sin(a) * 4.6, 0.15, 0.32 if i % 2 else 0.60, gold)
    for i in range(9):
        a = i * tau / 9 + 0.27
        x, y, z = polar(4.8 + 0.55 * sin(i * 2.2), a, 1.6 + 2.5 * sin(i * 3.1))
        comets.gem((x, y, z), 0.14, 0.68 if i % 2 else 1.12, (-0.33, 0.46), ice, sides=4)
        comets.sweep(lambda t: (x - 0.9 * t, y + 0.66 * t, z + 2.26 * t + 0.18 * t * t),
                     lambda t: 0.15 * (1 - t) ** 1.2 + 0.006,
                     lambda n: tint(gold if i % 3 == 0 else ice, blue, n / 28),
                     depth=0.50, count=5, sides=3)
    return astrolabe, comets


def horizon():
    lens, shadow = Shape(), Shape()
    ink, amethyst, amber, hot = map(rgb, ("0e0a20", "8c50fb", "ff8344", "fff3b1"))
    sphere(shadow, (0, 0, 0), 2.13, ink, rgb("231335"), count=22, rings=12)
    band(lens, 2.16, 2.25, 0, tau, hot, plane="wall", count=64)
    for i in range(5):
        a = i * tau / 5
        ribbon(lens, lambda t: 2.32 + 3.18 * t, a, tau * 1.21,
               lambda t: 0.28 * taper(t), (amber if i % 2 else amethyst, hot),
               56, (i - 2) * 0.028, 0.13)
    for i in range(4):
        extent = 1.17 if i % 2 else 1.69
        band(lens, 2.39 + i * 0.10, 2.43 + i * 0.10, i * 1.48, extent, amethyst,
             plane="wall", count=19, lift=0.08)
    return lens, shadow


def quasar():
    jets, coil = Shape(), Shape()
    magenta, cyan, pink, white = map(rgb, ("ff4496", "7bf5ff", "ee8cff", "fefaff"))
    for sign in (-1, 1):
        for i in range(5):
            a = i * tau / 5
            height = 5.6 + 0.92 * sin(i * 3.8)
            color = (magenta, cyan, pink, white, cyan)[i]
            jets.sweep(
                lambda t: (sign * (0.26 + height * t), 0.63 * sin(t * tau + a) * sin(t * pi),
                           sign * (0.28 + 0.68 * height * t) + 0.63 * cos(t * tau + a) * sin(t * pi)),
                lambda t: (0.10 + 0.38 * taper(t)) * (1.02 - 0.98 * t),
                lambda n: tint(color, white, 0.58 - 0.53 * ((n // 6) / 29)),
                depth=0.57, count=29, sides=3)
        for i in range(5):
            d = 2.65 + i * 0.67
            diamond(jets, d * sign, (0.56 * d + 0.62 * sin(i * 4)) * sign, 0.11,
                    0.20 + 0.08 * (i % 2), cyan if i % 2 else magenta)
    coil.gem((0, 0, 0), 0.79, 3.04, (1.3, 0), pink, sides=7)
    for i in range(5):
        ribbon(coil, lambda t: 1.14 + t * 2.2, i * tau / 5, 3.12,
               lambda t: 0.12 * taper(t), (magenta, cyan), 24, 0, 0.23)
    return jets, coil


def clock_ring(radius, mint, gold, divisions, offset):
    clock = Shape()
    for i in range(divisions):
        a, interval = tau * i / divisions + offset, tau / divisions
        band(clock, radius - 0.02, radius + 0.12, a + 0.042, interval - 0.083,
             gold if i % 3 == 0 else mint, plane="wall", count=6)
        band(clock, radius - 0.55, radius - 0.49, a + 0.018, interval - 0.04, mint,
             plane="wall", count=6)
        for j in range(3):
            angle = a + interval * j / 3
            width = 0.016 if j else 0.032
            band(clock, radius - (0.45 if j else 0.68), radius - 0.25, angle, width,
                 gold if j == 0 else mint, plane="wall", count=1)
        if i % 3 == 0:
            x, z, _ = polar(radius + 0.36, a)
            diamond(clock, x, z, 0.16, 0.38, gold)
    return clock


def chrono():
    mint, gold, amber = map(rgb, ("7dffd1", "ffda89", "ff8c4c"))
    clock = clock_ring(5.7, mint, gold, 12, 0)
    escaped = clock_ring(4.58, gold, mint, 9, 0.18)
    for i, a in enumerate((0.6, 2.72, 4.76)):
        r = 3.65 if i != 1 else 2.93
        escaped.sweep(lambda t: (cos(a) * r * t, 0, sin(a) * r * t),
                      lambda t: 0.17 * taper(t), amber if i % 2 else mint,
                      depth=0.48, count=10, sides=3)
        diamond(escaped, r * cos(a), r * sin(a), 0.13, 0.31, gold)
    return clock, escaped


def genesis():
    creation, seeds = Shape(), Shape()
    gold, alabaster, rose, coral, lilac = map(rgb, ("ffdc79", "fff3b1", "ff87bc", "df4c9e", "9c80fc"))
    for i in range(7):
        a = i * tau / 7
        for strand in range(2):
            creation.sweep(
                lambda t: polar(2.23 + t * (4.85 + 1.42 * sin(a + strand)), a + 2.29 * t,
                                0.12 + (8.8 + strand * 0.82) * sin(t * pi / 2) ** 1.4),
                lambda t: (0.49 if strand == 0 else 0.11) * taper(t),
                lambda n: tint((rose, coral, lilac)[i % 3], alabaster, 0.88 - 0.55 * (n // 6) / 22),
                depth=0.50, count=22, sides=3)
    for i in range(18):
        a = i * 2.39996
        r = 4.6 + 2.5 * sin(i * 2.7) ** 2
        position = polar(r, a, (i % 9) * 0.83 - 3.3)
        seeds.gem(position, 0.13 + 0.11 * sin(i * 1.75) ** 2,
                  0.82 + 0.93 * cos(i * 1.95) ** 2, (0.63 * cos(a), 0.63 * sin(a)), gold if i % 3 else rose,
                  sides=4)
    return creation, seeds


def absolute():
    portal, starlight = Shape(), Shape()
    frost, white, purple, indigo = map(rgb, ("b3dcff", "f3faff", "ac9aff", "423399"))
    for i in range(6):
        a = i * tau / 6 + pi / 6
        band(portal, 6.48, 6.65, a + 0.035, tau / 6 - 0.07, white, plane="wall", count=1)
        band(portal, 6.87, 7.1, a + 0.019, tau / 6 - 0.039, indigo, plane="wall", count=1)
        band(portal, 5.41, 5.46, a + 0.08, tau / 6 - 0.16, purple, plane="wall", count=12)
        band(portal, 6.03, 6.14, a + 0.09, tau / 6 - 0.18, frost, plane="wall", count=12)
        for j in range(4):
            b = a + (0.18 + j * 0.17) * tau / 6
            band(portal, 6.21, 6.52, b, 0.039, indigo if j % 2 else purple, plane="wall", count=1)
        x, z, _ = polar(7.1, a)
        diamond(portal, x, z, 0.25, 0.66, white)
        for j in (0.13, 0.29, 0.76, 0.91):
            b = a + j * tau / 6
            x, z, _ = polar(5.72, b)
            diamond(portal, x, z, 0.07, 0.19, purple if j < 0.5 else frost)
    for i in range(6):
        a = i * tau / 6 + pi / 2
        for strand in range(2):
            side = 1 if strand else -1
            starlight.sweep(
                lambda t: ((9.2 - 6.95 * t) * cos(a + side * t * 0.22),
                           side * (0.45 + 1.26 * sin(pi * t)),
                           (8.4 - 6.55 * t) * sin(a + side * t * 0.22)),
                lambda t: (0.13 if strand else 0.23) * taper(t),
                lambda n: tint(purple if strand else frost, white, 0.25 + 0.7 * (n // 6) / 20),
                depth=0.48, count=20, sides=3)
        diamond(starlight, cos(a) * 8.3, sin(a) * 7.8, 0.21, 0.56, white)
        for j in range(1, 4):
            b = a - 0.032 * j
            x, z, _ = polar(8.7 - j * 1.2, b)
            diamond(starlight, x, z, 0.09, 0.23, purple if j % 2 else frost, 0.62 * (-1) ** j)
    return portal, starlight


# Blender uses Z-up. Offsets here mirror the foot-relative runtime staging.
DESIGNS = {
    "nebula_sovereign": (nebula, (0, 0, 2.85), (0, 0, 2.85), (0.28, -0.1, 0), (0.26, -0.1, 0.13)),
    "starfall_oracle": (starfall, (0, 2.6, 5.25), (0, 0, 4.0), (0.04, 0.02, 0), (0, 0, 0.18)),
    "event_horizon": (horizon, (0, 3.05, 5.5), (0, 3.05, 5.5), (0.26, -0.18, -0.20), (0, 0, 0)),
    "quasar_heart": (quasar, (0, 2.21, 5.65), (0, 2.21, 5.65), (0.07, 0, 0), (0.77, 0.34, 0.12)),
    "chrono_rift": (chrono, (0, 3, 6.35), (0, 2.85, 6.35), (0.11, -0.14, 0.01), (-0.1, 0.15, 0.58)),
    "genesis": (genesis, (0, 0, 0.36), (0, 0, 5.05), (0, 0, -0.27), (0, 0, 0.31)),
    "the_absolute": (absolute, (0, 3.5, 8.65), (0, 3.82, 8.65), (0.13, 0.03, 0.06), (0.12, 0.19, 0.02)),
}


def review_scene():
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 8
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "AgX"
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.06, 0.08, 0.17, 1)
    bg.inputs["Strength"].default_value = 0.4
    scene.render.resolution_x, scene.render.resolution_y = 850, 740
    scene.render.image_settings.file_format = "PNG"
    compositor = bpy.data.node_groups.new("Aura preview bloom", "CompositorNodeTree")
    compositor.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    scene.compositing_node_group = compositor
    layers = compositor.nodes.new("CompositorNodeRLayers")
    glow = compositor.nodes.new("CompositorNodeGlare")
    glow.inputs["Type"].default_value = "Fog Glow"
    compositor.links.new(layers.outputs["Image"], glow.inputs["Image"])
    destination = compositor.nodes.new("NodeGroupOutput")
    compositor.links.new(glow.outputs["Image"], destination.inputs["Image"])

    def prop(name, location, half_size, color, bevel=0):
        bpy.ops.mesh.primitive_cube_add(size=2, location=location)
        obj = bpy.context.object
        obj.name = name
        obj.scale = half_size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        mat.diffuse_color = (*color, 1)
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = (*color, 1)
        shader.inputs["Roughness"].default_value = 0.82
        obj.data.materials.append(mat)
        if bevel:
            modifier = obj.modifiers.new("Soft corners", "BEVEL")
            modifier.width, modifier.segments = bevel, 3
        return obj

    prop("Review floor", (0, 0, -0.37), (200, 200, 0.33), (0.012, 0.019, 0.045))
    prop("Avatar torso", (0, 0, 3.2), (0.98, 0.54, 0.98), (0.039, 0.060, 0.102), 0.16)
    prop("Avatar head", (0, -0.03, 4.82), (0.61, 0.57, 0.6), (0.47, 0.55, 0.73), 0.20)
    for side in (-1, 1):
        prop("Avatar arm", (side * 1.29, 0, 3.17), (0.31, 0.36, 0.93), (0.11, 0.16, 0.26), 0.12)
        prop("Avatar leg", (side * 0.48, 0, 1.17), (0.42, 0.42, 1.17), (0.031, 0.049, 0.086), 0.12)
    for angle, energy, color in (((0.62, -0.45, -0.58), 1.1, (0.4, 0.55, 1)),
                                 ((-0.42, 0.50, -0.54), 0.82, (0.68, 0.53, 1))):
        light = bpy.data.lights.new("Review light", "SUN")
        light.energy, light.color = energy, color
        obj = bpy.data.objects.new(light.name, light)
        scene.collection.objects.link(obj)
        obj.rotation_euler = angle
    camera = bpy.data.objects.new("Aura review camera", bpy.data.cameras.new("Aura review camera"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.data.type = "ORTHO"
    return scene, camera


def run(publish, only, skip_previews):
    for item in list(bpy.context.scene.objects):
        bpy.data.objects.remove(item, do_unlink=True)
    PREVIEWS.mkdir(parents=True, exist_ok=True)
    if publish:
        ART.mkdir(parents=True, exist_ok=True)
        DATA.mkdir(parents=True, exist_ok=True)
    scene, camera = review_scene()
    radiance = material("Aura light", 1.28)
    shadow = material("Event horizon shadow", 0)
    native = []
    for index, (title, (design, lead, extra, front, tilt)) in enumerate(DESIGNS.items()):
        if only and title != only:
            continue
        meshes = [
            to_object(f"title_{title}_{role}", shape, shadow if title == "event_horizon" and role == "detail" else radiance)
            for role, shape in zip(("hero", "detail"), design(), strict=True)
        ]
        for obj, position, rotation in zip(meshes, (lead, extra), (front, tilt), strict=True):
            obj.location, obj.rotation_euler = position, rotation
        target = Vector((0, 0, (4.0, 5.1, 5.3, 5.3, 6.2, 5.1, 7.6)[index]))
        camera.data.ortho_scale = (14.0, 15.9, 16.4, 17.3, 17.9, 20.0, 22.6)[index]
        if not skip_previews:
            for suffix, heading in (("front", (1.2, -17, 8.0)), ("angle", (10, -17, 12))):
                camera.location = target + Vector(heading)
                camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
                scene.render.filepath = str(PREVIEWS / f"{title}-{suffix}.png")
                bpy.ops.render.render(write_still=True)
        for obj in meshes:
            if publish:
                placement, attitude = obj.location.copy(), obj.rotation_euler.copy()
                obj.location, obj.rotation_euler = (0, 0, 0), (0, 0, 0)
                bpy.ops.object.select_all(action="DESELECT")
                obj.select_set(True)
                bpy.context.view_layer.objects.active = obj
                count = pack(DATA / f"{obj.name}.luau", obj, SOURCE.relative_to(ROOT).as_posix(),
                             emissive=obj.data.materials[0] != shadow)
                bpy.ops.export_scene.fbx(filepath=str(ART / f"{obj.name}.fbx"), use_selection=True,
                                         object_types={"MESH"}, axis_forward="-Z", axis_up="Y", colors_type="SRGB")
                print(f"{obj.name}: {count} triangles", flush=True)
                obj.location, obj.rotation_euler = placement, attitude
                collection = bpy.data.collections.get(title)
                if collection is None:
                    collection = bpy.data.collections.new(title)
                    scene.collection.children.link(collection)
                collection.objects.link(obj)
                scene.collection.objects.unlink(obj)
                native.append((obj, index))
            obj.hide_render = True
    if publish:
        for obj, index in native:
            obj.hide_render = False
            obj.location.x += (index - 3) * 21
        camera.data.ortho_scale = 155
        target = Vector((0, 0, 6))
        camera.location = target + Vector((0, -48, 24))
        camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(ART / "title-auras.blend"), compress=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--publish", action="store_true")
    parser.add_argument("--only", choices=DESIGNS)
    parser.add_argument("--skip-previews", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    if args.publish and args.only:
        parser.error("--only is for reviewing a single aura. Bake the complete library with --publish.")
    run(args.publish, args.only, args.skip_previews)
