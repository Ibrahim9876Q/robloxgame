"""Draw and verify white RGBA flipbooks. Run with Python 3.10+, Pillow 10.1+, and NumPy."""

from pathlib import Path
from math import cos, pi, sin, tau

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont


ROOT = Path(__file__).resolve().parents[2]
SHEETS = ROOT / "assets/textures/flipbooks"
PREVIEWS = ROOT / "build/screenshots/phase11/agent5"
CELL = 256
FRAMES = 16
SS = 2
RES = CELL * SS
LAYERS = ("rim", "body", "core", "glow")
axis = (np.arange(RES, dtype=np.float32) + 0.5) * (2 / RES) - 1
Y, X = np.meshgrid(axis, axis, indexing="ij")
PADDING = np.clip((0.935 - np.maximum(abs(X), abs(Y))) / 0.13, 0, 1)
U = np.linspace(0, 1, 84)


def wave(angle):
    return (1 + cos(angle)) * 0.5


def ramp(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def life(age, enter=0.16, exit=0.85):
    return ramp(age / enter) * ramp((1 - age) / (1 - exit))


def alpha(field):
    return Image.fromarray(np.uint8(np.clip(field, 0, 1) * 255 + 0.5))


def mask():
    return Image.new("L", (RES, RES))


def union(*masks):
    result = mask()
    for item in masks:
        result = ImageChops.lighter(result, item)
    return result


def strength(image, opacity):
    return image.point([round(i * opacity) for i in range(256)])


def erase(material, holes):
    return ImageChops.multiply(material, ImageChops.invert(holes))


def polygon(image, points, opacity=1):
    pixels = [((x + 1) * RES / 2, (y + 1) * RES / 2) for x, y in points]
    ImageDraw.Draw(image).polygon(pixels, fill=int(np.clip(opacity, 0, 1) * 255))


def stroke(image, x, y, width, opacity=1, lean=0.12):
    """Rasterize a variable-width ribbon, with a longer tapered tail on one side."""
    dx, dy = np.gradient(x), np.gradient(y)
    length = np.hypot(dx, dy).clip(1e-6)
    nx, ny = -dy / length, dx / length
    outer = zip(x + nx * width * (1 + lean), y + ny * width * (1 + lean))
    inner = list(zip(x - nx * width * (1 - lean), y - ny * width * (1 - lean)))
    polygon(image, [*outer, *inner[::-1]], opacity)


def taper(u, head=0.44, tail=1.25):
    shape = np.power(u, tail) * np.power(1 - u, head)
    return shape / max(float(np.max(shape)), 1e-6)


def blade(image, x, y, angle, length, width, opacity=1, curl=0):
    along = length * U
    aside = curl * np.sin(pi * U) + length * 0.026 * np.sin(12 * U)
    stroke(
        image,
        x + along * cos(angle) - aside * sin(angle),
        y + along * sin(angle) + aside * cos(angle),
        width * taper(U),
        opacity,
    )


def arc(image, cx, cy, phase, span, radius, width, time, opacity=1, oval=0.91):
    a = phase + U * span
    r = radius * (1 + 0.08 * np.sin(a * 3 + time) + 0.036 * np.cos(a * 8 - time))
    stroke(
        image, cx + np.cos(a) * r, cy + np.sin(a) * r * oval,
        width * taper(U) * (0.82 + 0.18 * np.sin(20 * U + time)), opacity,
    )


def glimmer(image, x, y, size, angle, opacity):
    """A narrow tilted flare with three unequal secondary rays."""
    direction = np.array([cos(angle), sin(angle)])
    normal = direction[::-1] * [-1, 1]
    center = np.array([x, y])
    points = [
        direction * size, (direction + normal) * size * 0.12,
        normal * size * 0.56, (-direction + normal) * size * 0.1,
        -direction * size * 0.61, (-direction - normal) * size * 0.12,
        -normal * size * 0.37, (direction - normal) * size * 0.13,
    ]
    polygon(image, [center + point for point in points], opacity)


def halo(body, rim, blur=24, power=0.64):
    return strength(union(body, strength(rim, 0.7)).filter(ImageFilter.GaussianBlur(blur)), power)


def wisp(t):
    rim, body, core, holes = (mask() for _ in range(4))
    phase = t * tau
    for i in range(5):
        age = (t + 0.21 * i) % 1
        angle = (i - 2) * 0.88
        amount = life(age, 0.26, 0.64)
        length = (0.43 + 0.92 * age) * (1 if i == 2 else 0.78)
        y = 0.57 - 0.31 * age - U * length
        drift = 0.24 * angle + 0.09 * sin(phase + i)
        x = U * drift + 0.16 * np.sin(U * 5 + age * 4 + i) * U + (i - 2) * 0.075
        profile = taper(U, 0.96, 0.44)
        tear = 0.92 + 0.12 * np.sin(17 * U - age * 8 + i) + 0.064 * np.cos(39 * U + i)
        width = (0.18 + 0.025 * (i % 3)) * profile * tear
        stroke(rim, x - 0.019, y, width * 1.38, amount * 0.83)
        stroke(body, x, y + 0.011, width, amount * 0.95)
        stroke(core, x + 0.028 * np.sin(U * pi), y + U * 0.13, width * 0.41, amount)
        blade(holes, x[36] - 0.026, y[36] + 0.02, -pi / 2 + drift,
              length * 0.29, 0.016, amount * 0.85, 0.025)
        if age > 0.42:
            mote = life((age - 0.42) / 0.58)
            blade(rim, x[-1] + 0.025, y[-1] + 0.05, -1.17 + angle * 0.17, 0.11, 0.014, mote)
    body = erase(body, holes)
    core = erase(core, holes)
    return rim, body, core, halo(body, rim, 27, 0.83)


def sparkle(t):
    rim, body, core = (mask() for _ in range(3))
    reach = 1 - (1 - t) ** 2.3
    for i in range(13):
        angle = i * 2.39996 + 0.22 * sin(i * 1.7)
        age = max(0, t - (i % 4) * 0.021)
        visible = life(age, 0.17, 0.56)
        r = (0.12 + 0.60 * reach) * (0.61 + 0.39 * wave(i * 8))
        x, y = r * cos(angle), r * sin(angle) * 0.96
        length = (0.12 + 0.17 * wave(i * 2)) * (1 - 0.78 * t)
        blade(rim, x, y, angle + pi, length * 1.52, 0.034, visible * 0.7, 0.024)
        blade(body, x, y, angle + pi - 0.04, length, 0.021, visible, 0.01)
        if i % 3 != 1:
            glimmer(core, x, y, 0.079 * visible + 0.015, angle + 0.21, visible)
    flash = life(t, 0.12, 0.13) * (1 - t) ** 2
    glimmer(core, 0.008, -0.013, 0.62 * flash, -1.21, flash)
    glimmer(body, 0.008, -0.013, 0.44 * flash, 0.22, flash * 0.8)
    return rim, body, core, halo(union(body, core), rim, 18, 0.88)


def spiral(t):
    rim, body, core, tears = (mask() for _ in range(4))
    for i in range(3):
        age = (t + i / 3) % 1
        angle = i * 2.03 + tau * t + U * (3.95 + 0.32 * i)
        r = (0.19 + 0.56 * U) * (0.73 + 0.24 * age)
        r *= 1 + 0.105 * np.sin(angle * 2 + i)
        x = -0.05 + r * np.cos(angle)
        y = 0.025 + r * np.sin(angle) * 0.85
        width = (0.10 - i * 0.014) * taper(U, 0.75, 1.4)
        width *= 1 + np.sin(U * 25 - age * 8 + i) * 0.16
        visible = life(age, 0.25, 0.65)
        stroke(rim, x, y, width * 1.47, 0.87 * visible)
        stroke(body, x, y, width, visible)
        stroke(core, x - width * 0.38, y + width * 0.21, width * 0.21, 0.86 * visible)
        j = 51 + 4 * i
        blade(tears, x[j], y[j], angle[j] + pi / 2, 0.145, 0.012, visible, 0.017)
        arc(rim, -0.035, 0.02, angle[-1] - 0.12, 0.72, float(r[-1]) + 0.085,
            0.023, age * tau, visible * 0.7)
    body = erase(body, tears)
    return rim, body, core, halo(body, rim, 22, 0.76)


def orb(t):
    time = t * tau
    cx, cy = -0.02 + 0.073 * cos(time), 0.025 * sin(time)
    dx, dy = X - cx, (Y - cy) * 1.16
    twist = np.arctan2(dy, dx)
    radius = np.hypot(dx, dy) * (1 + 0.068 * np.sin(twist * 3.0 + time))
    pulse = 0.53 + 0.09 * cos(time - 0.64)
    body = alpha(np.exp(-((radius / (pulse * 0.73)) ** 2.2)) * 0.81)
    glow = alpha(np.exp(-((radius / (pulse * 1.04)) ** 2.7)) * 0.47)
    hot_distance = np.hypot(dx + 0.087, dy + 0.06)
    core = alpha(np.exp(-((hot_distance / (pulse * 0.35)) ** 2.7)))
    rim = mask()
    for i in range(4):
        age = (t + i * 0.25) % 1
        arc(rim, cx, cy, time + i * 1.64, 1.41 + 0.23 * i,
            pulse * (0.84 + 0.26 * age), 0.038, time,
            life(age, 0.3, 0.55) * 0.83, oval=0.79)
    return rim, body, core, glow


def shockwave(t):
    rim, body, core = (mask() for _ in range(3))
    radius = 0.075 + 0.72 * (1 - (1 - t) ** 1.72)
    width = 0.012 + 0.066 * (1 - t) ** 1.7
    visible = life(t, 0.15, 0.63)
    cx, cy = -0.06 + 0.09 * t, 0.02
    for i in range(6):
        angle = i * 1.04 + 0.36 * (i % 2) - t * 0.25
        length = 1.78 - 0.89 * t - (i % 3) * 0.13
        arc(rim, cx, cy, angle, length, radius * (1.02 + (i % 3) * 0.027),
            width * 1.49, t * 2, visible * 0.66, oval=0.78)
        arc(body, cx, cy, angle + 0.08, length, radius, width,
            t * 2, visible, oval=0.78)
        arc(core, cx, cy, angle + 0.19, length * 0.69, radius * 0.982, width * 0.26,
            t * 2, visible * (1 - 0.45 * t), oval=0.78)
        if i % 2 == 0:
            outer = radius * 1.05
            blade(rim, cx + outer * cos(angle), cy + outer * sin(angle) * 0.78,
                  angle + 0.1, 0.14 * sin(pi * t), width * 0.35, visible, 0.021)
    return rim, body, core, halo(body, rim, 21 + 18 * t, 0.88)


def crackle(t):
    rim, body, core = (mask() for _ in range(3))
    for i in range(7):
        age = (t * (1 if i % 2 else 2) + i * 0.27) % 1
        phase = i * 0.94 + 0.24 * sin(tau * t + i)
        a = phase + U * (0.67 + 0.48 * age)
        knots = np.linspace(0, 1, 12)
        rough = np.interp(U, knots, np.sin(knots * (31 + 4 * i) + i * 6.94 + tau * age))
        r = 0.63 + 0.11 * np.sin(a * 3 + i) + rough * (0.036 + 0.047 * age)
        x, y = np.cos(a) * r, np.sin(a) * r * 1.09
        width = taper(U, 0.88, 0.47) * (0.027 + 0.009 * np.sin(U * 18 + i))
        visible = life(age, 0.17, 0.47)
        stroke(rim, x, y, width * 1.8, visible * 0.89)
        stroke(body, x, y, width, visible)
        stroke(core, x, y, width * 0.42, visible * (0.59 + 0.4 * cos(age * pi)))
        for j in (23, 51):
            branch = a[j] + (0.71 if j == 23 else -0.48)
            blade(rim, x[j], y[j], branch, 0.14 - 0.051 * age, 0.018, visible * 0.75, 0.019)
    return rim, body, core, halo(body, rim, 13, 0.87)


def rune(t):
    rim, body, core = (mask() for _ in range(3))
    phase = t * tau
    tilt = 0.21 + 0.1 * sin(phase)
    glyph = [(-0.37, 0.53), (-0.32, -0.11), (0.19, -0.56), (0.47, -0.24),
             (0.07, 0.13), (0.29, 0.53), (0.46, 0.36)]
    center = [(-0.49, -0.31), (-0.26, -0.24), (-0.04, 0.15), (-0.33, 0.36)]
    for branch, points in enumerate((glyph, center)):
        for i, ((x, y), (x1, y1)) in enumerate(zip(points, points[1:])):
            x, y, x1, y1 = x + y * tilt, y, x1 + y1 * tilt, y1
            shine = wave(phase - i * 0.85 + branch * 1.5)
            dx, dy = x1 - x, y1 - y
            angle, distance = np.arctan2(dy, dx), np.hypot(dx, dy)
            blade(rim, x, y, angle, distance, 0.067, 0.43 + shine * 0.49)
            blade(body, x, y, angle, distance, 0.035, 0.71 + 0.27 * shine)
            blade(core, x, y, angle, distance * (0.8 + shine * 0.19), 0.013, shine)
    for i in range(5):
        age = (t + i * 0.2) % 1
        arc(rim, 0, -0.02, 0.41 + i * 1.28 + age * 0.4, 0.72, 0.72,
            0.026, phase, 0.81 * life(age, 0.3, 0.53))
    glimmer(core, 0.07, 0.13, 0.13 + 0.07 * wave(phase + 0.7), -1.39, 0.93)
    return rim, body, core, halo(body, rim, 20, 0.75)


def petal(t):
    rim, body, core = (mask() for _ in range(3))
    phase = t * tau
    skew = 0.26 + 0.18 * cos(phase)
    width = 0.13 + 0.16 * wave(phase + 0.4)
    x = (U - 0.37) * skew + 0.12 * np.sin(pi * U + phase)
    y = 0.5 - 1.05 * U
    profile = width * taper(U, 0.72, 1.42)
    profile *= 1 - 0.21 * np.exp(-((U - 0.86) / 0.12) ** 2)
    stroke(rim, x, y, profile * 1.08, 0.88, lean=0.34)
    stroke(body, x - 0.01, y + 0.006, profile * 0.92, 0.91, lean=0.31)
    stroke(core, x + profile * 0.56, y + 0.032, profile * 0.13, 0.8, lean=0.23)
    veins = mask()
    blade(veins, x[39] + 0.022, y[39], -0.62, width * 0.75, 0.021, 0.51, 0.028)
    blade(veins, x[49], y[49], -2.28, width * 0.58, 0.018, 0.61)
    body = erase(body, veins)
    return strength(erase(rim, strength(body, 0.55)), 0.95), body, core, halo(body, rim, 18, 0.62)


def star(t):
    rim, body, core = (mask() for _ in range(3))
    phase = t * tau
    breath = 0.48 + 0.52 * wave(phase) ** 1.3
    size = breath * 0.58
    angle = -1.35 + 0.2 * sin(phase)
    glimmer(rim, -0.035, 0.01, size * 1.13, angle, 0.78)
    glimmer(body, -0.033, 0.015, size * 0.85, angle + 0.012, 0.98)
    glimmer(core, -0.02, 0.007, size * 0.59, angle + 0.029, 1)
    for i in range(3):
        age = (t + i * 0.33) % 1
        radius = 0.27 + 0.31 * age
        theta = i * 2.42 + angle * 0.6
        glimmer(body, radius * cos(theta), radius * sin(theta),
                0.17 * life(age, 0.27, 0.61), theta + pi * 0.5, life(age, 0.2, 0.59))
    return rim, body, core, halo(union(body, core), rim, 20, 0.84)


def smoke(t):
    phase = t * tau
    speed = 1 - (1 - t) ** 1.7
    density = np.zeros_like(X)
    for i in range(9):
        age = t - i * 0.011
        visibility = life(age, 0.22, 0.7 - 0.04 * (i % 3))
        theta = i * 2.39996
        radius = (0.085 + 0.10 * wave(i * 6)) * (0.57 + 0.96 * speed)
        spread = (0.68 + 0.32 * wave(i * 2.13)) * speed
        cx = cos(theta) * (0.065 + 0.61 * spread) + 0.12 * t
        cy = 0.31 + sin(theta) * (0.08 + 0.36 * spread) - t * (0.44 + 0.17 * wave(i))
        dx = (X - cx) * (0.8 + 0.1 * cos(theta))
        dy = Y - cy
        distort = (
            0.106 * np.sin(X * 24 + Y * 14 + phase + i)
            + 0.084 * np.sin(X * 17 - Y * 21 - phase * 1.4)
            + 0.054 * np.cos(X * 37 + Y * 41 + 2 * phase)
        )
        field = np.exp(-((np.hypot(dx, dy) / radius + distort) ** 2))
        density = 1 - (1 - density) * (1 - field * visibility * (0.68 + 0.22 * wave(i * 3)))
    for i, (x, y, width, length) in enumerate((
        (-0.18, -0.19, 0.10, 0.20), (0.12, -0.05, 0.07, 0.18),
        (-0.32, 0.05, 0.09, 0.14), (0.31, 0.03, 0.07, 0.13), (-0.02, 0.22, 0.06, 0.11),
    )):
        angle = 0.91 * i + 0.72 * t
        dx = X - x * speed - 0.075 * sin(angle)
        dy = Y - y * speed - 0.23 * (0.5 - t)
        across = (dx * cos(angle) - dy * sin(angle)) / width
        along = (dx * sin(angle) + dy * cos(angle)) / length
        carve = np.exp(-((across + 0.41 * np.sin(along * 2.7 + i)) ** 2 + along ** 2))
        density *= 1 - carve * ramp((t - 0.34 - i * 0.039) / 0.54) * 0.78
    rim = alpha(ramp((density - 0.075) * 3.6) * (1 - ramp((density - 0.49) * 2.5)) * 0.56)
    body = alpha(ramp((density - 0.09) * 1.49) * 0.76)
    side_light = np.clip(1 - (X + 0.11) * 0.6 - (Y - 0.02) * 0.9, 0.27, 1)
    core = alpha(ramp((density - 0.37) * 2.6) * side_light * 0.61)
    glow = alpha(density ** 0.71 * 0.40).filter(ImageFilter.GaussianBlur(19))
    threads = mask()
    trail = life(t, 0.33, 0.69)
    blade(threads, -0.37 * speed, 0.18 - 0.28 * t, -2.31, 0.33 * speed, 0.031, trail * 0.39, 0.061)
    blade(threads, 0.28 * speed, -0.23 * t, -0.64, 0.29 * speed, 0.022, trail * 0.26, -0.057)
    rim = union(rim, threads.filter(ImageFilter.GaussianBlur(3)))
    return rim, body, core, glow


EFFECTS = (
    ("wisp", wisp, True, "#ff7b25", "#ffcf70"),
    ("sparkle", sparkle, False, "#e845e6", "#ffb6fb"),
    ("spiral", spiral, True, "#3e78fd", "#92d9ff"),
    ("orb", orb, True, "#5960f9", "#d9b4ff"),
    ("shockwave", shockwave, False, "#43b9ed", "#a9fffe"),
    ("crackle", crackle, True, "#704afb", "#cb90ff"),
    ("rune", rune, True, "#12ba8b", "#9effbb"),
    ("petal", petal, True, "#f36eaa", "#ffc3d7"),
    ("star", star, True, "#ffb845", "#fff5b0"),
    ("smoke", smoke, False, "#677dc5", "#c9dbfe"),
)


def to_cell(opacity):
    smoothed = alpha(np.asarray(opacity, dtype=np.float32) / 255 * PADDING)
    smoothed = smoothed.resize((CELL, CELL), Image.Resampling.LANCZOS)
    white = Image.new("RGBA", (CELL, CELL), "white")
    white.putalpha(smoothed)
    return white


def render():
    SHEETS.mkdir(parents=True, exist_ok=True)
    for name, painter, looping, _, _ in EFFECTS:
        sheets = {layer: Image.new("RGBA", (CELL * 4, CELL * 4), (255, 255, 255, 0)) for layer in LAYERS}
        for i in range(FRAMES):
            time = i / (FRAMES if looping else FRAMES - 1)
            release = 1 if looping else float(ramp((1 - time) / 0.15))
            for layer, opacity in zip(LAYERS, painter(time), strict=True):
                cell = to_cell(strength(opacity, release)) if release < 1 else to_cell(opacity)
                sheets[layer].paste(cell, (i % 4 * CELL, i // 4 * CELL))
        for layer, sheet in sheets.items():
            sheet.save(SHEETS / f"{name}_{layer}.png", optimize=True)


def read_cells(name, looping):
    layers = {}
    for layer in LAYERS:
        path = SHEETS / f"{name}_{layer}.png"
        with Image.open(path) as sprite:
            assert sprite.mode == "RGBA" and sprite.size == (1024, 1024), path
            assert all(bounds == (255, 255) for bounds in sprite.getextrema()[:3]), path
            cells = []
            for i in range(FRAMES):
                x, y = (i % 4) * CELL, (i // 4) * CELL
                cell = sprite.crop((x, y, x + CELL, y + CELL)).getchannel("A")
                bounds = cell.getbbox()
                assert bounds is None or (
                    min(bounds[0], bounds[1]) >= 4 and max(bounds[2], bounds[3]) <= CELL - 4
                ), (path, i, bounds)
                cells.append(cell)
        values = np.array([np.asarray(cell, dtype=np.float32) / 255 for cell in cells])
        assert values.max() >= 0.12, path
        intervals = abs(np.diff(values, axis=0)).mean(axis=(1, 2))
        assert sum(intervals > 0.0005) >= 12, path
        if looping:
            seam = abs(values[-1] - values[0]).mean()
            assert seam <= intervals.max() * 1.32, (path, seam, intervals)
        else:
            assert values[0].max() <= 0.02 and values[-1].max() <= 0.02, path
        layers[layer] = cells
    return layers


def composite(layers, i, accent, bright, size):
    canvas = Image.new("RGB", (size, size), "#171b2a")
    for layer, pigment in zip(("glow", "rim", "body", "core"), (accent, accent, bright, "#fff6ed")):
        opacity = layers[layer][i].resize((size, size), Image.Resampling.LANCZOS)
        canvas.paste(pigment, (0, 0, size, size), opacity)
    return canvas


def preview():
    PREVIEWS.mkdir(parents=True, exist_ok=True)
    font = ImageFont.load_default(size=17)
    small = ImageFont.load_default(size=13)
    data = [read_cells(name, looping) for name, _, looping, _, _ in EFFECTS]
    with (PREVIEWS / "owner-uploads.tsv").open("w", encoding="utf-8", newline="\n") as manifest:
        manifest.write("PNG path\tConfig key\n")
        for name, _, _, _, _ in EFFECTS:
            for layer in LAYERS:
                manifest.write(f"assets/textures/flipbooks/{name}_{layer}.png\tAssets.Flipbooks.{name}.{layer}\n")
    contact = Image.new("RGB", (1190, 1470), "#11131d")
    labels = ImageDraw.Draw(contact)
    labels.text((24, 19), "FLIPBOOKS / TINTED PREVIEW AND WHITE LAYERS", fill="#e3eaf8", font=font)
    for col, text in enumerate(("Tinted", "Rim", "Body", "Hot core", "Glow", "Late frame")):
        labels.text((155 + col * 169, 57), text, fill="#a6b1ce", font=small)
    for row, ((name, _, _, tint, hot), layers) in enumerate(zip(EFFECTS, data, strict=True)):
        y = 75 + row * 137
        i = 4 if name in ("sparkle", "shockwave", "smoke") else 7
        labels.text((24, y + 35), name.upper(), fill="#e3eaf8", font=font)
        contact.paste(composite(layers, i, tint, hot, 128), (155, y))
        for col, layer in enumerate(LAYERS, 1):
            opacity = layers[layer][i].resize((128, 128), Image.Resampling.LANCZOS)
            contact.paste("#171b2a", (155 + col * 169, y, 283 + col * 169, y + 128))
            contact.paste("#ffffff", (155 + col * 169, y, 283 + col * 169, y + 128), opacity)
        contact.paste(composite(layers, 11, tint, hot, 128), (155 + 5 * 169, y))
    contact.save(PREVIEWS / "flipbook-contact.png")

    frames = []
    for i in range(FRAMES):
        grid = Image.new("RGB", (1050, 470), "#11131d")
        draw = ImageDraw.Draw(grid)
        draw.text((19, 12), f"PHASE 11   /   FRAME {i + 1:02d} OF 16", fill="#e3eaf8", font=font)
        for j, ((name, _, looping, tint, hot), layers) in enumerate(zip(EFFECTS, data, strict=True)):
            x, y = 10 + j % 5 * 209, 42 + j // 5 * 211
            grid.paste(composite(layers, i, tint, hot, 181), (x, y))
            draw.text((x, y + 187), f"{name.upper()}   {'LOOP' if looping else 'ONE-SHOT'}",
                      fill="#a6b1ce", font=small)
        frames.append(grid)
    frames[0].save(PREVIEWS / "flipbook-motion.gif", save_all=True, append_images=frames[1:],
                   duration=[40] * FRAMES, loop=0, disposal=2, optimize=False)
    with Image.open(PREVIEWS / "flipbook-motion.gif") as movie:
        assert movie.n_frames == FRAMES
        for i in range(FRAMES):
            movie.seek(i)
            assert movie.info["duration"] == 40
    # A strip of points in time is useful in image viewers that display only the first GIF frame.
    strip = Image.new("RGB", (1045, 660), "#11131d")
    strip_draw = ImageDraw.Draw(strip)
    for col, i in enumerate((1, 4, 7, 10, 13, 15)):
        strip_draw.text((112 + col * 152, 12), f"FRAME {i + 1:02d}", fill="#a6b1ce", font=small)
        for row, effect in enumerate((0, 1, 2, 4, 5, 9)):
            name, _, _, tint, hot = EFFECTS[effect]
            if col == 0:
                strip_draw.text((12, 72 + row * 104), name.upper(), fill="#e3eaf8", font=small)
            strip.paste(composite(data[effect], i, tint, hot, 100), (112 + col * 152, 31 + row * 104))
    strip.save(PREVIEWS / "flipbook-timeline.png")
    print(f"Verified {len(data) * len(LAYERS)} sheets and {len(data) * len(LAYERS) * FRAMES} cells.")


if __name__ == "__main__":
    render()
    preview()
