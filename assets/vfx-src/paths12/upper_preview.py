"""In-layout art review for the upper floors, with the existing polygon terrain."""

import json

import bpy

from bake import deck_sites
from preview import ground, link_copy, orb, solid, stage, take
from ribbons import Terrain
from surfaces import lerp


def field_set(scene, key, objects, field, green, count):
    pose, footprint = field["frame"], field["size"]
    x, y, z = pose[:3]
    y += footprint[1] / 2
    link_copy(scene, objects[key], (x, y, z), pose[3:])
    marks = [(-17, 10, 1.6), (-19, -7, 1.25), (12, 17, 1.6), (21, -5, 1.45), (3, -20, 1.35), (13, 1, 1.12)]
    for dx, dz, size in marks[:count]:
        orb(scene, (x + dx, y + 1.8, z + dz), size, green)
    return x, y, z


def place_terraces(scene, sites, objects, floor, focus, districts):
    for site in sites:
        if site["floor"] != floor:
            continue
        pose = site["pose"]
        if abs(pose[0] - focus[0]) > 112 or abs(pose[2] - focus[2]) > 112:
            continue
        copy = link_copy(scene, objects[site["key"]], tuple(pose[:3]), pose[3:], site["scale"])
        accent = districts.get(site["district"], (173, 145, 207))
        tint = lerp((255, 255, 255), accent, 0.24)
        # Bake the same per-instance tint into a review copy, leaving library geometry intact.
        copy.data = copy.data.copy()
        for swatch in copy.data.color_attributes["Inlaid color"].data:
            values = swatch.color_srgb
            swatch.color_srgb = tuple(values[index] * tint[index] / 255 for index in range(3)) + (1,)


def set_world(scene, floor, focus, sizes, terrains, objects, sites, colors):
    rock = objects["court"].data.materials[0]
    ground(scene, terrains[floor], (focus[0], focus[2], *sizes), rock)
    for key, obj in objects.items():
        if key.startswith(f"floor{floor}_"):
            link_copy(scene, obj)
    place_terraces(scene, sites, objects, floor, focus, colors[floor])


def render(library, root, destination, objects, layout, sites):
    terrains = {floor: Terrain(root, floor) for floor in (2, 3)}
    colors = {}
    for floor in terrains:
        filename = root / "build/map-export" / f"floor{floor}.json"
        colors[floor] = {d["id"]: d["accent"] for d in json.loads(filename.read_text(encoding="utf-8-sig"))["districts"]}
    green = solid("Green essence review stand-in", (0.008, 0.63, 0.085), 0.24, 1.75)
    for key, floor, name in [("twilight_field", 2, "01-twilight-midnight"), ("astral_field", 3, "02-astral-midnight")]:
        field = layout["fields"][key]
        focus = tuple(field["frame"][:3])
        scene = stage(key, focus)
        set_world(scene, floor, focus, (169, 172), terrains, objects, sites, colors)
        top = field_set(scene, key, objects, field, green, 6)
        take(scene, destination, name, top, (37, -49, 64), 124)

    focus = (-19, 448, -129)
    scene = stage("Solar terrace and stepped ribbon", focus)
    set_world(scene, 3, focus, (112, 144), terrains, objects, sites, colors)
    take(scene, destination, "03-solar-causeway-aerial", focus, (39, -56, 58), 95)
    take(scene, destination, "04-solar-stepped-ramp-close", (-23, 445, -119), (28, -26, 13), 61)

    focus = (66, 224, -174)
    scene = stage("Starfall paving and portal foundation", focus)
    set_world(scene, 2, focus, (192, 176), terrains, objects, sites, colors)
    for deck in deck_sites(layout):
        if not (".starfall_isle." in deck["name"] or (".Floor2." in deck["name"] and ".Arrival Court." in deck["name"])):
            continue
        pose = deck["topFrame"]
        link_copy(scene, objects[deck["key"].split("/")[-1]], tuple(pose[:3]), pose[3:], deck["scale"])
    take(scene, destination, "05-starfall-court-and-foundation", focus, (63, -54, 73), 136)

    scene = stage("Starfall and Nebula field comparison", (0, 0, 0))
    for key, x in [("star_field", -39), ("nebula_field", 39)]:
        link_copy(scene, objects[key], (x, 0, 0))
        orb(scene, (x + 2, 1.8, 5), 1.65, green)
    link_copy(scene, objects["basin_approach"], (72.4, -0.5, 0))
    take(scene, destination, "06-star-and-nebula-fields", (3.5, 0, 0), (27, -47, 93), 178)

    scene = stage("Slate terrace and board plinth details", (0, 0, 0))
    link_copy(scene, objects["terrace_wall"], (-10, 1, 0))
    link_copy(scene, objects["board_retaining_foot"], (7, -0.48, 1.6))
    link_copy(scene, objects["portal_foundation"], (8, -0.55, -9.1))
    take(scene, destination, "07-terrace-and-plinth-kit", (1, 0, -1), (19, -27, 24), 49)

    basin = layout["basins"][1]
    focus = tuple(basin["center"])
    scene = stage("Upper basin waters", focus)
    rock = objects["court"].data.materials[0]
    ground(scene, terrains[2], (focus[0], focus[2], 169, 169), rock)
    scale = basin["radius"] / 16
    link_copy(scene, objects["basin_water"], focus, scale=(scale, 1, scale))
    take(scene, destination, "08-polygon-basin-water", focus, (-26, -37, 72), 83)

    bpy.context.window.scene = library
    for scene in tuple(bpy.data.scenes):
        if scene != library:
            bpy.data.scenes.remove(scene)
