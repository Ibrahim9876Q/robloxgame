"""Headless Blender entry point. Pass preview or export after --."""

import math
import random
import re
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from mesh_tools import ROOT, TAU, Sculpt, bake, blend, clear, local_game, render, rgb, save

from mathutils import Vector

HEROES = ("pale_hollow", "twilight_field", "solar_array", "void_singularity")
FAMILIES = ("blossom", "crystal", "fan", "spire")


def neutral(family):
    return ("Pigment study", family, rgb("B7B6C4"), rgb("FFF7FF"), rgb("FFF8ED"), rgb("605665"))


def palettes():
    source = (ROOT / "src/server/World/Decor/Themes.luau").read_text(encoding="utf-8")
    pattern = r'(\w+) = theme\(\s*"([^"]+)",\s*"(\w+)",\s*\{([^}]+)\}'
    return {key: (label, family, *map(rgb, re.findall(r'"([0-9A-F]+)"', colors)[:4]))
            for key, label, family, colors in re.findall(pattern, source)}


def pendant(color=(255, 247, 229)):
    glass = Sculpt()
    glass.rings([(0, 0, z) for z in (-.42, -.23, -.04, .05, .23, .41)],
                [.025, .24, .34, .31, .24, .025], 8,
                lambda i, j: blend(blend(color, (113, 76, 122), 0.57), color,
                                   (.37, .78, .32, .93, 1, .83)[i] + .13 * math.cos(j*2.7)))
    return glass


def crown_lobe(body, center, angle, size, family, dark, light, rng):
    radial = Vector((math.cos(angle), math.sin(angle), 0))
    if family == "blossom":
        body.orb(center, (size * 0.78, size * 0.84, size * 0.62), dark, light, sides=6,
                 lobes=0.15, direction=(radial.x * 0.32, radial.y * 0.32, 1), compact=True)
        return
    if family == "fan":
        direction = (radial * 0.62 + Vector((0, 0, 0.52))).normalized()
        body.orb(center, (size * 0.63, size * 0.94, size * 0.80), dark, light, sides=6,
                 lobes=0.17, direction=direction, compact=True)
        return
    direction = (radial * (0.56 if family == "crystal" else 0.29) + Vector((0, 0, 1))).normalized()
    length = size * (1.75 if family == "crystal" else 2.22)
    body.gem(center - direction * length * 0.38, center + direction * length * 0.62,
             size * 0.62, 6, dark, light, 0.73 + rng.random() * 0.29, angle)


def tree(palette, variant):
    label, family, leaf, tip, glow, bark = palette
    rng = random.Random(19411 + 191 * variant + 43 * FAMILIES.index(family))
    body = Sculpt()
    shadow = blend(bark, (28, 19, 49), 0.60)
    bark_light = blend(bark, leaf, 0.24)
    leaf_dark = blend(leaf, (29, 16, 53), 0.45)
    lift = (0.94, 1.10, 0.97, 1.22)[variant]
    spread = (1.11, 0.86, 1.04, 1.16)[variant]
    yaw = (0.21, 0.64, -0.49, 0.44)[variant]
    lean = (-0.73, 0.61, 1.76, -1.43)[variant]
    branches = 5
    spine = [(0, 0, -0.31), (-0.28, 0.13, 0.62), (-0.40, 0.10, 1.56),
             (-0.24 + (0.43 if variant == 3 else 0), -0.04, 2.52), (0.22 * lean, -0.19, 3.59 * lift),
             (0.68 * lean, -0.22, 4.78 * lift), (lean, 0.09, 6.03 * lift),
             (1.02 * lean, 0.26, 7.21 * lift), (1.22 * lean, 0.11, 8.50 * lift)]
    body.tube(spine, [0.94, 0.90, 0.73, 0.67, 0.61, 0.54, 0.43, 0.35, 0.12],
              13, shadow, bark_light, yaw, 0.14)

    for i in range(6):
        angle = yaw + i*TAU/6 + rng.uniform(-0.25, 0.25)
        root = Vector((math.cos(angle), math.sin(angle), 0))
        end = root * rng.uniform(1.48, 2.35)
        body.tube([(0, 0, 1.03), root * 0.68 + Vector((0, 0, 0.54)),
                   end * 0.71 + Vector((0, 0, 0.12)), end + Vector((0, 0, -0.28))],
                  [0.37, 0.32, 0.19, 0.035], 6, shadow, bark_light, angle, 0.09)

    for groove in range(5):
        ridge = []
        for i, point in enumerate(spine[1:7]):
            angle = groove * TAU / 5 + i * 0.16
            offset = (0.78, 0.66, 0.61, 0.56, 0.47, 0.35)[i]
            ridge.append(Vector(point) + Vector((math.cos(angle)*offset, math.sin(angle)*offset, 0)))
        body.tube(ridge, [0.07, 0.08, 0.075, 0.055, 0.042, 0.021], 4, shadow, bark_light)

    sockets, crown_heads = [], []
    for i in range(branches):
        angle = yaw + i*TAU/branches + rng.uniform(-0.21, 0.21)
        radial = Vector((math.cos(angle), math.sin(angle), 0))
        side = Vector((-radial.y, radial.x, 0))
        rank = (i * 2 % branches) / branches
        radius = spread * (2.8 + rank * 1.45)
        height = lift * (6.9 + rank * (2.52 if variant == 1 else 1.74))
        if variant == 2:
            radius *= 0.9 + 0.21 * radial.x
            height += 0.48 * radial.x
        start = Vector(spine[4 + i % 3])
        elbow = start.lerp(radial * radius + Vector((lean * 0.52, 0, height)), 0.62)
        end = radial * radius + Vector((lean * 0.71, 0, height))
        body.tube([start, start.lerp(elbow, 0.54) + Vector((0, 0, 0.15)), elbow,
                   elbow.lerp(end, 0.53) + side*0.21, end], [0.43, 0.38, 0.27, 0.16, 0.047],
                  7, shadow, bark_light, angle, 0.11)
        for fork in (-1, 1):
            branch_tip = end + radial * rng.uniform(0.25, 0.62) + side * (fork * 0.83)
            branch_tip.z += rng.uniform(0.17, 0.54)
            body.tube([elbow, elbow.lerp(branch_tip, 0.69), branch_tip],
                      [0.18, 0.11, 0.025], 5, shadow, bark_light, angle)
        crown_heads.append((end, angle, False))
        if i != 1 or variant == 3:
            lip = elbow.lerp(end, 0.69) + side * (0.18 * (-1)**i)
            drop = rng.uniform(0.96, 1.80)
            socket = lip - Vector((0, 0, drop))
            sockets.append(socket)
            body.tube([lip, socket + Vector((0, 0, 0.22))], [0.038, 0.038], 5, shadow, bark_light)
            for z, r in ((-0.34, 0.14), (0.34, 0.16)):
                body.tube([socket + Vector((0, 0, z)), socket + Vector((0, 0, z + .12))],
                          [r, r*.67], 6, shadow, bark_light)
    crown_heads.append((Vector(spine[-1]) + Vector((0.36, -0.19, 0.21)), yaw, True))

    for head, angle, top in crown_heads:
        count = 5
        for j in range(count):
            orbit = angle + j*TAU/count + rng.uniform(-0.3, 0.3)
            radial = Vector((math.cos(orbit), math.sin(orbit), 0))
            reach = rng.uniform(0.50, 1.47) * (1.09 if top else 1)
            center = head + radial * reach
            center.z += rng.uniform(-0.18, 0.91) + (0.27 if top else 0)
            size = rng.uniform(0.88, 1.48) * (1.11 if top else 1)
            dark = blend(leaf_dark, leaf, rng.uniform(0, 0.36))
            bright = blend(leaf, tip, rng.uniform(0.66, 1))
            crown_lobe(body, center, orbit, size, family, dark, bright, rng)

    # A few exposed tips read as drifts of petals or mineral shards at the tree's feet.
    for i in range(4):
        angle = yaw + (i + 0.45)*TAU/4
        radial = Vector((math.cos(angle), math.sin(angle), 0))
        base = radial * rng.uniform(0.92, 1.52)
        base.z = -0.04
        top = base + radial * 0.35 + Vector((0, 0, rng.uniform(0.36, 0.83)))
        body.gem(base, top, rng.uniform(0.12, 0.26), 5, leaf_dark, tip, phase=angle)
    return body, sockets, glow


def add_tree(key, palette, variant, at=(0, 0, 0), yaw=0):
    asset = f"{key}_{variant+1}"
    body, sockets, glow = tree(palette, variant)
    art = body.object(asset)
    lights = Sculpt()
    for socket in sockets:
        lights.clone_into(pendant(glow), socket, 1.19 if variant == 3 else 1)
    glass = lights.object("Hanging crystal lanterns", True)
    for shape in (art, glass):
        shape.location = at
        shape.rotation_euler.z = yaw
    total = len(body.faces) + len(lights.faces)
    if not 1500 <= total <= 4000:
        raise ValueError(f"{asset} totals {total} triangles")
    return art, sockets


def preview(themes):
    showcase = ("pale_hollow", "twilight_field", "solar_array", "void_singularity")
    for key in showcase:
        clear()
        for variant in range(4):
            add_tree(key, themes[key], variant, ((variant-1.5)*14.5, 0, 0), -0.3*variant)
        render(f"trees-{key}", (0, 0, 5.8), (0, -48, 17), 61, (1920, 680))
    other = [key for key in themes if key not in showcase]
    for page in range(0, len(other), 2):
        clear()
        for row, key in enumerate(other[page:page+2]):
            for variant in range(3):
                add_tree(key, themes[key], variant, ((variant-1)*15.5, row*24.0, 0), .24*variant)
        render(f"trees-gallery-{page//2+1}", (0, 12, 5.0), (0, -35, 32), 53, (1536, 1310))
    clear()
    for i, key in enumerate(themes):
        x, y = (i % 7 - 3) * 14.5, (1 - i // 7) * 19.5
        add_tree(key, themes[key], i % 3, (x, y, 0), i * 0.30)
    render("trees-district-palettes", (0, 8, 5), (0, -53, 42), 102, (2200, 950))
    clear()
    add_tree("pale_hollow", themes["pale_hollow"], 3)
    render("tree-blossom-detail", (0, 0, 5.7), (20, -21, 7), 15, (1200, 1200))
    render("tree-blossom-back", (0, 0, 5.7), (-19, 20, 12), 15, (1200, 1200))
    clear()
    for i, family in enumerate(FAMILIES):
        for row, variant in enumerate((0, 2)):
            add_tree(family, neutral(family), variant, ((i-1.5)*14, row*14, 0), i*.31)
    render("trees-shared-silhouettes", (0, 5, 6), (0, -35, 28), 61, (1750, 995))


def export(themes):
    records, hero_records = {}, {}
    for key, palette in themes.items():
        variants = []
        for variant in range(4 if key in HEROES else 3):
            clear()
            name = f"{key}_{variant+1}"
            art, sockets = add_tree(key, palette, variant)
            save("trees", name)
            bake(art, "trees", name, sockets=[round(n, 3) for socket in sockets for n in local_game(socket)])
            variants.append(name)
        records[palette[0]] = variants[1]
        if key in HEROES:
            hero_records[palette[0]] = variants[3]
    shared = {}
    for family in FAMILIES:
        shared[family] = []
        for variant in (0, 2):
            clear()
            name = f"shared_{family}_{variant+1}"
            art, sockets = add_tree(f"shared_{family}", neutral(family), variant)
            save("trees", name)
            bake(art, "trees", name, sockets=[round(n, 3) for socket in sockets for n in local_game(socket)])
            shared[family].append(name)
    clear()
    lantern = pendant().object("Hanging crystal lantern", True)
    save("trees", "pendant")
    bake(lantern, "trees", "pendant")
    header = "--!strict\n-- Generated by model_trees.py. Keys are the decor theme names.\n"
    header += "local Sockets = require(script.Parent.TreeSockets)\ntype TreeData = typeof(Sockets.pale_hollow_2)\n\n"
    header += "local district: { [string]: TreeData } = {\n"
    for label, name in records.items():
        header += f"\t{label} = Sockets.{name},\n"
    header += "}\nlocal hero: { [string]: TreeData? } = {\n"
    for label, name in hero_records.items():
        header += f"\t{label} = Sockets.{name},\n"
    header += "}\nlocal shared: { [string]: { TreeData } } = {\n"
    for family, names in shared.items():
        header += f"\t{family} = {{ " + ", ".join(f"Sockets.{name}" for name in names) + " },\n"
    header += "}\nreturn { district = district, hero = hero, shared = shared }\n"
    (ROOT / "src/server/Mesh/TreeCatalog.luau").write_text(header, encoding="ascii", newline="\n")


if __name__ == "__main__":
    mode = sys.argv[sys.argv.index("--")+1]
    {"preview": preview, "export": export}[mode](palettes())
