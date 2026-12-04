"""Compare Blender mattes with Phase 11 sprites and publish selected effect families."""

import argparse
from pathlib import Path
import shutil
import sys

from PIL import Image, ImageDraw, ImageFont


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(HERE.parent))
sys.dont_write_bytecode = True

import draw_flipbooks as preview


OUT = ROOT / "build/vfx-blender"
ART = ROOT / "assets/textures/flipbooks"
BEFORE = OUT / "phase11-sheets"
CANDIDATES = OUT / "candidates"
REVIEW = ROOT / "build/screenshots/phase11/blender/agent5"
EFFECTS = {name: (loop, tint, hot) for name, _, loop, tint, hot in preview.EFFECTS}


def validate(folder, name):
    preview.SHEETS = folder
    return preview.read_cells(name, EFFECTS[name][0])


def compare():
    REVIEW.mkdir(parents=True, exist_ok=True)
    BEFORE.mkdir(parents=True, exist_ok=True)
    font = ImageFont.load_default(size=17)
    grid = Image.new("RGB", (1170, 1360), "#131722")
    labels = ImageDraw.Draw(grid)
    labels.text((132, 12), "PHASE 11 RASTERS", font=font, fill="#f1edff")
    labels.text((682, 12), "BLENDER BLACK / WHITE MASKS", font=font, fill="#f1edff")
    failures = []
    for row, (name, (_, tint, hot)) in enumerate(EFFECTS.items()):
        for layer in preview.LAYERS:
            baseline = BEFORE / f"{name}_{layer}.png"
            if not baseline.exists():
                shutil.copyfile(ART / baseline.name, baseline)
        old = validate(BEFORE, name)
        ready = all((CANDIDATES / f"{name}_{layer}.png").exists() for layer in preview.LAYERS)
        try:
            rendered = validate(CANDIDATES, name) if ready else None
        except AssertionError as error:
            failures.append(f"{name}: {error}")
            rendered = None
        height = 44 + row * 130
        labels.text((16, height + 45), name.upper(), font=font, fill="#e5edf9")
        for version, layers in enumerate((old, rendered)):
            if layers is None:
                continue
            for index, frame in enumerate((4, 8, 12)):
                grid.paste(preview.composite(layers, frame, tint, hot, 124), (132 + version * 550 + 163 * index, height))
    grid.save(REVIEW / "flipbook-comparison.png")
    for failure in failures:
        print(failure)


def publish(choices):
    for name in choices:
        validate(CANDIDATES, name)
    for name in EFFECTS:
        source = CANDIDATES if name in choices else BEFORE
        for layer in preview.LAYERS:
            filename = f"{name}_{layer}.png"
            shutil.copyfile(source / filename, ART / filename)
    preview.SHEETS = ART
    preview.PREVIEWS = REVIEW
    preview.preview()
    sources = {name: ("Blender dual-background render" if name in choices else "Phase 11 procedural raster")
               for name in EFFECTS}
    with (REVIEW / "owner-uploads.tsv").open("w", encoding="utf-8", newline="\n") as out:
        out.write("PNG path\tConfig key\tSource\n")
        for name, source in sources.items():
            for layer in preview.LAYERS:
                out.write(f"assets/textures/flipbooks/{name}_{layer}.png\tAssets.Flipbooks.{name}.{layer}\t{source}\n")
    preserved = ROOT / "build/screenshots/phase11/agent5"
    preserved.mkdir(parents=True, exist_ok=True)
    for name in ("flipbook-contact.png", "flipbook-motion.gif", "flipbook-timeline.png", "owner-uploads.tsv"):
        shutil.copyfile(REVIEW / name, preserved / name)
    with (REVIEW / "flipbook-sources.tsv").open("w", encoding="utf-8", newline="\n") as out:
        out.write("Flipbook\tSource\n")
        for name, source in sources.items():
            out.write(f"{name}\t{source}\n")


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--publish", nargs="+", choices=tuple(EFFECTS) + ("all",))
    args = cli.parse_args()
    compare()
    if args.publish:
        publish(EFFECTS if "all" in args.publish else args.publish)
