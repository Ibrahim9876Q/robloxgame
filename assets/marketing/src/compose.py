"""Compose the five store PNGs from the Eevee renders using Pillow.

Usage: python compose.py [RENDER_DIRECTORY] [FONT] [--output DIRECTORY]
The default inputs are icon, pale, runes, space and rebirth PNGs in src/renders.
The default font is Montserrat Black from Roblox Studio.
"""

import argparse
import math
import os
from pathlib import Path
from random import Random

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps


ROOT = Path(__file__).resolve().parent.parent
INK = (9, 12, 34)
PURPLE = (
    ((0, (202, 159, 255)), (0.46, (161, 106, 251)), (0.49, (175, 72, 249)),
     (0.76, (195, 41, 231)), (1, (212, 20, 188))),
    (244, 219, 255), (216, 103, 250), (86, 18, 125), (36, 6, 56),
)
CYAN = (
    ((0, (190, 255, 255)), (0.46, (104, 244, 241)), (0.49, (53, 221, 223)),
     (0.77, (18, 194, 197)), (1, (0, 149, 162))),
    (225, 255, 255), (76, 213, 217), (6, 89, 107), (5, 36, 58),
)


def mix(left, right, weight):
    return tuple(round(a + (b - a) * weight) for a, b in zip(left, right))


def gradient(size, stops):
    width, height = size
    strip = Image.new("RGB", (1, height))
    pixels = []
    index = 0
    for row in range(height):
        fraction = row / max(1, height - 1)
        while fraction > stops[index + 1][0]:
            index += 1
        start, color = stops[index]
        end, next_color = stops[index + 1]
        pixels.append(mix(color, next_color, (fraction - start) / (end - start)))
    strip.putdata(pixels)
    return strip.resize((width, height))


def shifted(mask, x, y):
    result = Image.new("L", mask.size)
    result.paste(mask, (x, y))
    return result


def expand(mask, radius):
    result = mask.copy()
    for step in range(24):
        angle = step * math.tau / 24
        offset = (round(radius * math.cos(angle)), round(radius * math.sin(angle)))
        result = ImageChops.lighter(result, shifted(mask, *offset))
    return result


def text_masks(font, runs, width, height, pad, slant):
    # Draw the full line for its width, then preserve kerning across color changes.
    content = "".join(label for label, _ in runs)
    left, top, right, bottom = font.getbbox(content)
    top = min(top, font.getbbox("H")[1])
    bottom = max(bottom, font.getbbox("H")[3])
    heft = round(font.size * 0.009)
    masks = []
    prefix = ""
    for label, palette in runs:
        original = Image.new("L", (right - left + 2 * heft, bottom - top + 2 * heft))
        x = font.getlength(prefix + label) - font.getlength(label)
        ImageDraw.Draw(original).text(
            (x - left + heft, heft - top), label, font=font, fill=255, stroke_width=heft
        )
        stage = Image.new("L", (width + 2 * pad, height + 2 * pad))
        stage.paste(original.resize((width, height), Image.Resampling.LANCZOS), (pad, pad))
        stage = stage.transform(
            stage.size, Image.Transform.AFFINE,
            (1, slant, -slant * (pad + height / 2), 0, 1, 0),
            Image.Resampling.BICUBIC,
        )
        masks.append((stage, palette))
        prefix += label
    return masks


def gloss(size, palette):
    stops, _, _, _, _ = palette
    face = gradient(size, stops)
    texture = Image.new("RGBA", size)
    draw = ImageDraw.Draw(texture)
    width, height = size
    step = max(9, round(height * 0.106))
    for x in range(0, width, step):
        draw.line((x, 0, x, height), fill=(255, 255, 255, 30))
    for y in range(0, height, step):
        draw.line((0, y, width, y), fill=(255, 255, 255, 34))
    for y in range(step // 2, height, max(4, step // 4)):
        draw.line((0, y, width, y), fill=(28, 20, 69, 10))
    random = Random(733)
    for x in range(0, width, step):
        for y in range(0, height, step):
            if random.random() < 0.66:
                star = random.randint(max(2, step // 4), max(4, step // 2))
                opacity = random.randint(31, 91) if y < height * 0.5 else random.randint(19, 51)
                draw.rounded_rectangle((x + 3, y + 3, x + 3 + star, y + 3 + star),
                                       radius=1, fill=(255, 255, 255, opacity))
    return Image.alpha_composite(face.convert("RGBA"), texture).convert("RGB")


def word(canvas, font, runs, center, top, width, height, *, slant=0.20, depth_ratio=0.145):
    width = round(width - height * abs(slant))
    stroke = max(5, round(height * 0.057))
    lip = max(2, round(height * 0.020))
    depth = max(8, round(height * depth_ratio))
    pad = depth + stroke + round(height * abs(slant)) + 25
    origin = (round(center - width / 2 - depth * 0.28) - pad, top - pad)
    masks = text_masks(font, runs, width, height, pad, slant)
    full = Image.new("L", masks[0][0].size)
    for mask, _ in masks:
        full = ImageChops.lighter(full, mask)

    outline = expand(full, stroke)
    shadow = outline.filter(ImageFilter.GaussianBlur(max(4, height * 0.038)))
    canvas.paste((12, 9, 34), (origin[0] + depth, origin[1] + depth + 8),
                 shadow.point(lambda value: round(value * 0.68)))
    # Make the solid edge first, then run the colored facets inside it.
    for amount in range(depth, -1, -2):
        canvas.paste(INK, (origin[0] + round(amount * 0.60), origin[1] + amount), outline)
    for mask, palette in masks:
        _, highlight, lower_rim, wall, deep = palette
        upper_side = expand(mask, max(1, round(stroke * 0.37)))
        for amount in range(depth - 2, 0, -2):
            side = mix(wall, deep, 0.67 * amount / depth)
            canvas.paste(side, (origin[0] + round(amount * 0.60), origin[1] + amount), upper_side)

        bounds = mask.getbbox()
        face_mask = mask.crop(bounds)
        point = (origin[0] + bounds[0], origin[1] + bounds[1])
        rim = gradient(face_mask.size, ((0, highlight), (0.47, highlight), (1, lower_rim)))
        canvas.paste(rim, point, face_mask)
        # A narrow bright bevel tapers to a darker lip at the foot of each letter.
        inner = expand(ImageChops.invert(mask), lip)
        inner = ImageChops.invert(inner).crop(bounds)
        face = gloss(face_mask.size, palette)
        canvas.paste(face, point, inner)


def scene(renders, name, size, *, blur=1.4):
    path = renders / f"{name}.png"
    with Image.open(path) as source:
        image = ImageOps.fit(source.convert("RGB"), size, Image.Resampling.LANCZOS)
    return image.filter(ImageFilter.GaussianBlur(blur))


def crystal(image, position, size, angle, purple=False):
    # A beveled lozenge with one lit face and a narrow, dark side wall.
    x, y = position
    primary = (173, 55, 240) if purple else (45, 105, 245)
    light = (222, 115, 255) if purple else (103, 162, 255)
    dark = (84, 17, 147) if purple else (25, 43, 153)
    radians = math.radians(angle)
    cos, sin = math.cos(radians), math.sin(radians)

    def transform(points, shadow=0):
        return [(x + size * (u * cos - v * sin) + shadow,
                 y + size * (u * sin + v * cos) + shadow) for u, v in points]

    shape = [(-0.27, -0.56), (0.27, -0.56), (0.44, -0.36), (0.44, 0.37),
             (0.23, 0.57), (-0.28, 0.57), (-0.44, 0.36), (-0.44, -0.37)]
    draw = ImageDraw.Draw(image)
    draw.polygon(transform(shape, 8), fill=dark, outline=INK, width=8)
    draw.polygon(transform(shape), fill=primary, outline=INK, width=8)
    draw.polygon(transform([(-0.26, -0.46), (0.24, -0.46), (0.34, -0.29), (-0.32, -0.02),
                            (-0.34, -0.30)]), fill=light)
    draw.polygon(transform([(0.34, -0.29), (0.34, 0.31), (0.18, 0.45), (-0.31, 0.32),
                            (-0.31, 0.17)]), fill=dark)


def arrow(image, center, width, height):
    x, y = center
    points = [
        (x - width * 0.48, y - height * 0.22), (x - width * 0.08, y - height * 0.22),
        (x - width * 0.08, y - height * 0.46), (x + width * 0.49, y),
        (x - width * 0.08, y + height * 0.46), (x - width * 0.08, y + height * 0.22),
        (x - width * 0.48, y + height * 0.22),
    ]
    draw = ImageDraw.Draw(image)
    draw.polygon([(a + 6, b + 13) for a, b in points], fill=(15, 56, 123), outline=INK, width=10)
    draw.polygon(points, fill=(77, 184, 250), outline=INK, width=9)
    draw.line(points[:4], fill=(198, 244, 255), width=5)


def save(image, filename, output):
    path = output / filename
    image.save(path, optimize=True)
    if path.stat().st_size >= 3_000_000:
        # Preserve RGB while reducing the entropy of the least significant bits.
        levels = [round(channel / 2) * 2 if channel < 255 else 255 for channel in range(256)]
        image.point(levels * 3).save(path, optimize=True)
    if path.stat().st_size >= 3_000_000:
        raise ValueError(f"{filename} exceeds the 3 MB limit")
    print(f"{filename}: {image.width}x{image.height}, {path.stat().st_size:,} bytes")


def compose(renders, font, output):
    size = (1920, 1080)
    icon = scene(renders, "icon", (1024, 1024), blur=1.5)
    word(icon, font, (("E", PURPLE),), 370, 283, 555, 414, depth_ratio=0.11)
    word(icon, font, (("I", CYAN),), 775, 283, 249, 414, depth_ratio=0.11)
    save(icon, "icon.png", output)

    logo = scene(renders, "pale", size)
    crystal(logo, (380, 415), 102, 45)
    crystal(logo, (1511, 414), 102, -44)
    crystal(logo, (256, 540), 102, 45, purple=True)
    crystal(logo, (1652, 543), 102, -44, purple=True)
    word(logo, font, (("ESSENCE", PURPLE),), 960, 392, 1150, 174)
    word(logo, font, (("INCREMENTAL", CYAN),), 960, 563, 1445, 151)
    save(logo, "thumb1_logo.png", output)

    titles = scene(renders, "runes", size)
    word(titles, font, (("ULTRA RARE ", PURPLE), ("TITLES!", CYAN)), 960, 778, 1610, 153)
    save(titles, "thumb2_titles.png", output)

    space = scene(renders, "space", size)
    word(space, font, (("NEW ", PURPLE), ("FLOOR!", CYAN)), 960, 98, 1220, 152)
    arrow(space, (960, 565), 214, 181)
    save(space, "thumb3_space.png", output)

    rebirth = scene(renders, "rebirth", size)
    word(rebirth, font, (("REBIRTH", PURPLE),), 960, 91, 1100, 164)
    word(rebirth, font, (("+1.5M", CYAN),), 452, 730, 650, 142)
    word(rebirth, font, (("+INF", PURPLE),), 1473, 706, 601, 175)
    arrow(rebirth, (967, 785), 194, 167)
    save(rebirth, "thumb4_rebirth.png", output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("renders", type=Path, nargs="?", default=ROOT / "src" / "renders")
    parser.add_argument("font", type=Path, nargs="?")
    parser.add_argument("--output", type=Path, default=ROOT)
    args = parser.parse_args()
    fonts = Path(os.environ.get("LOCALAPPDATA", ".")) / "Roblox" / "Versions"
    font_path = args.font or next(fonts.glob("*/content/fonts/Montserrat-Black.ttf"), None)
    if font_path is None:
        parser.error("Pass the path to Montserrat-Black.ttf")
    args.output.mkdir(parents=True, exist_ok=True)
    compose(args.renders, ImageFont.truetype(str(font_path), 450), args.output)
