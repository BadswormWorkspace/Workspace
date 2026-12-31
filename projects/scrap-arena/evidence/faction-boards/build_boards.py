"""Compose the faction style boards from the generated images (#209).

    python -I build_boards.py <jobs/night folder of the worktree> <output folder>

Each board shows picture 3 large and pictures 1, 2 and 4 under it, numbered.
The model draws black bands and invented logos or signatures that the prompt
did not ask for: black rows are painted white and the bottom right corner is
covered.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageStat

BOARDS = (("raiders", "Outside the cities"), ("fortress", "Fortress cities"), ("space", "Space"))


def cleaned(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    draw = ImageDraw.Draw(im)
    paper = im.getpixel((w - 4, h // 2))
    if sum(paper) < 600:
        paper = (255, 255, 255)
    bands = [y for y in list(range(0, 80)) + list(range(h - 80, h))
             if ImageStat.Stat(im.crop((0, y, w, y + 1)).convert("L")).mean[0] < 70]
    for y in bands:
        # Three rows each way take the band's soft edge with it.
        draw.rectangle((0, y - 3, w, y + 3), fill=paper)
    draw.rectangle((w - 250, h - 120, w, h), fill=paper)
    return im


def label(draw, xy, text, size):
    font = ImageFont.load_default(size)
    draw.text(xy, text, fill="black", font=font)


def main(jobs, out):
    out.mkdir(parents=True, exist_ok=True)
    heroes = []
    for key, title in BOARDS:
        name = f"faction-board-{key}-01"
        pictures = [cleaned(jobs / name / "assets" / f"{name}_0000{n}_.png") for n in range(1, 5)]
        board = Image.new("RGB", (1344, 1420), "white")
        draw = ImageDraw.Draw(board)
        label(draw, (28, 18), title, 48)
        board.paste(pictures[2], (0, 80))
        label(draw, (28, 92), "3", 36)
        for slot, n in enumerate((0, 1, 3)):
            board.paste(pictures[n].resize((448, 299)), (slot * 448, 1050))
            label(draw, (slot * 448 + 16, 1012), str(n + 1), 32)
        board.save(out / f"board-{key}.jpg", quality=90)
        heroes.append((title, pictures[2]))
    strip = Image.new("RGB", (3 * 896, 670), "white")
    draw = ImageDraw.Draw(strip)
    for slot, (title, picture) in enumerate(heroes):
        label(draw, (slot * 896 + 24, 16), title, 40)
        strip.paste(picture.resize((896, 597)), (slot * 896, 73))
    strip.save(out / "compare.jpg", quality=90)


main(Path(sys.argv[1]), Path(sys.argv[2]))
