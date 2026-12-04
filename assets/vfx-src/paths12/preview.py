"""Studio-independent art review cameras and game-scale reference geometry."""

import math

import bpy
from mathutils import Matrix, Vector

from surfaces import Mesh, blender_point, lerp


def point_at(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()


def link_copy(scene, obj, position=None, rotation=None, scale=None):
    copy = obj.copy()
    scene.collection.objects.link(copy)
    copy.hide_render = False
    if position is not None:
        copy.location = blender_point(position)
    if rotation is not None:
        basis = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
        copy.rotation_euler = (basis @ Matrix([rotation[i:i + 3] for i in (0, 3, 6)]) @ basis.transposed()).to_euler()
    if scale is not None:
        copy.scale = (scale[0], scale[2], scale[1])
    return copy


def solid(name, color, roughness=0.6, emissive=0):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Emission Color"].default_value = (*color, 1)
    shader.inputs["Emission Strength"].default_value = emissive
    return material


def lamp(scene, name, location, color, energy, target=None, size=1):
    data = bpy.data.lights.new(name, "AREA" if target else "POINT")
    data.energy, data.color = energy, color
    if target:
        data.shape, data.size = "DISK", size
    else:
        data.shadow_soft_size = size
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location = location
    if target:
        point_at(obj, target)


def stage(name, target):
    scene = bpy.data.scenes.new("Preview | " + name)
    bpy.context.window.scene = scene
    scene.world = bpy.data.worlds.new("Night sky")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.018, 0.026, 0.049, 1)
    bg.inputs["Strength"].default_value = 0.35
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 18
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 5
    scene.render.resolution_x, scene.render.resolution_y = 1200, 780
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = 0.30
    base = Vector(blender_point(target))
    for name, offset, color, energy, size in [
        ("Overcast starlight", (-29, -40, 49), (0.75, 0.84, 1), 53000, 52),
        ("Violet side light", (25, 36, 26), (0.51, 0.58, 1), 19500, 34),
        ("Silver reflected edge", (-36, 31, 15), (0.65, 0.80, 1), 8500, 18),
    ]:
        lamp(scene, name, base + Vector(offset), color, energy, base, size)
    return scene


def orb(scene, position, scale, glass):
    # A faceted green essence stand-in. Preview scene only, no runtime mesh.
    x, y, z = position
    mesh = Mesh()
    poles = [mesh.vertex((x, y + h * scale, z), (0, 0, 0)) for h in (-0.65, 1.20)]
    rings = []
    for height, radius in [(-0.4, 0.51), (0, 0.62), (0.42, 0.37)]:
        rings.append([mesh.vertex((x + math.cos(i * math.pi / 4) * radius * scale,
                                   y + height * scale, z + math.sin(i * math.pi / 4) * radius * scale), (0, 0, 0))
                      for i in range(8)])
    for i in range(8):
        j = (i + 1) % 8
        mesh.face((rings[0][i], rings[0][j], poles[0]))
        for a, b in zip(rings, rings[1:]):
            mesh.face((a[i], b[i], b[j], a[j]))
        mesh.face((rings[2][i], poles[1], rings[2][j]))
    mesh.object("Essence stand-in", scene.collection, [glass])
    lamp(scene, "Essence wash", blender_point((x, y - scale * 0.72, z)), (0.09, 1, 0.32), 32 * scale, size=1.1)


def ground(scene, terrain, crop, rock):
    x, z, width, depth = crop
    mesh = Mesh()
    index = {}
    for points, color in terrain.faces:
        cx = sum(point[0] for point in points) / 3
        cz = sum(point[2] for point in points) / 3
        if abs(cx - x) > width / 2 or abs(cz - z) > depth / 2:
            continue
        shaded = lerp(color, (25, 33, 66), 0.35)
        face = []
        for point in points:
            key = point, color
            if key not in index:
                index[key] = mesh.vertex(point, shaded)
            face.append(index[key])
        mesh.face(face)
    mesh.object("Phase 11 polygon terrain | context", scene.collection, [rock])


def make_camera(scene, target, offset, span):
    camera = bpy.data.objects.new("Paving review camera", bpy.data.cameras.new("Paving review camera"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    at = Vector(blender_point(target))
    camera.location = at + Vector(offset)
    point_at(camera, at)
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = span
    camera.data.clip_end = 720
    return camera


def take(scene, destination, name, target, offset, span):
    make_camera(scene, target, offset, span)
    scene.render.filepath = str(destination / (name + ".png"))
    bpy.ops.render.render(write_still=True)


def render(library, objects, layout, root, destination, local_only):
    from ribbons import Terrain

    green = solid("Preview green essence", (0.008, 0.63, 0.085), 0.24, 1.75)
    rock = objects["court"].data.materials[0]
    scene = stage("Pale Hollow", (0, 0, 6))
    ground(scene, Terrain(root, 1), (0, 0, 210, 242), rock)
    link_copy(scene, objects["pale_field"], (0, 0.18, 0))
    for site in layout["decks"]:
        if ".Pale Hollow." not in site["name"]:
            continue
        frame, size = site["frame"], site["size"]
        spawn = site["name"].endswith("Spawn Plaza")
        xyz = (frame[0], frame[1] + size[1] / 2, frame[2])
        scale = (1, 1, 1) if spawn else (size[0] / 48, size[1] / 1.1, size[2] / 22)
        link_copy(scene, objects["spawn_plaza" if spawn else "court"], xyz, frame[3:], scale)
    for x, z, h, size in [(-14, 12, 2.1, 1.6), (-19, 0, 1.82, 1.25), (-23, -11, 2.25, 1.45),
                           (13, 8, 1.72, 1.2), (26, -7, 2, 1.6), (-25, 22, 1.78, 1.3),
                           (18, 28, 1.63, 1.2), (10, -24, 2.12, 1.45)]:
        orb(scene, (x, h, z), size, green)
    for key, obj in objects.items():
        if key.startswith("floor1_"):
            link_copy(scene, obj)
    take(scene, destination, "01-pale-hollow-aerial", (0, 0, 14), (58, -98, 107), 171)
    take(scene, destination, "02-pale-field-orb-level", (-4, 0, 1), (10, -62, 22), 87)
    if not local_only:
        route = stage("Rune Sanctum causeway", (6, 2, -118))
        ground(route, Terrain(root, 1), (0, -117, 120, 157), rock)
        for key, obj in objects.items():
            if key.startswith("floor1_"):
                link_copy(route, obj)
        take(route, destination, "03-rune-causeway-sweep", (5, 3.7, -123), (28, -22, 49), 91)
        take(route, destination, "04-rune-ribbon-low", (10, 3.2, -126), (21, -35, 12), 58)
    gallery = stage("Arrival plaza and threshold", (-4, 0, 3))
    link_copy(gallery, objects["arrival_plaza_2"])
    link_copy(gallery, objects["lift_approach"], (25, -0.2, 35))
    take(gallery, destination, "05-arrival-plaza-compass", (-3, 0.3, 4), (42, -45, 60), 100)
    variant = stage("Nebula and Astral glass", (2, 0, 0))
    link_copy(variant, objects["nebula_field"], (-36, 0, 1))
    link_copy(variant, objects["astral_field"], (43, 0, -6))
    orb(variant, (-34, 1.8, 8), 1.4, green)
    orb(variant, (33, 1.8, 1), 1.6, green)
    take(variant, destination, "06-upper-field-finishes", (1, 0, -1), (22, -63, 111), 165)
    bpy.context.window.scene = library
    for current in tuple(bpy.data.scenes):
        if current != library:
            bpy.data.scenes.remove(current)
