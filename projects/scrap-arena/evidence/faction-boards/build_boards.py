"""Compose the final faction style boards from the generated images (#209).

    python -I build_boards.py <jobs/night folder of the worktree> <output folder>

Each board shows the owner's chosen picture large and three others of the same
job under it, numbered as the owner saw them. all-latest.jpg has all six of each
of those jobs, a row per faction.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

# key, title, job, chosen picture, the pictures shown under it
BOARDS = (
    ("raiders", "Outside the cities", "faction-board-raiders-04", 5, (2, 3, 4)),
    ("fortress", "Fortress cities", "faction-board-fortress-03", 2, (1, 3, 6)),
    ("space", "Space", "faction-board-space-03", 1, (4, 5, 6)),
)


def picture(jobs, job, number):
    # One job saves numbered files; a job of several prompts saves one per "-vN".
    assets = jobs / job / "assets"
    found = list(assets.glob(f"{job}-v{number}_*.png")) or list(assets.glob(f"{job}_{number:05d}_.png"))
    return Image.open(found[0]).convert("RGB")


def label(draw, xy, text, size):
    draw.text(xy, text, fill="black", font=ImageFont.load_default(size))


def main(jobs, out):
    out.mkdir(parents=True, exist_ok=True)
    strip = Image.new("RGB", (3 * 896, 670), "white")
    strip_draw = ImageDraw.Draw(strip)
    sheet = Image.new("RGB", (6 * 672, len(BOARDS) * 520), "white")
    sheet_draw = ImageDraw.Draw(sheet)
    for slot, (key, title, job, chosen, others) in enumerate(BOARDS):
        hero = picture(jobs, job, chosen)
        board = Image.new("RGB", (1344, 1420), "white")
        draw = ImageDraw.Draw(board)
        board.paste(hero, (0, 80))
        label(draw, (28, 18), title, 48)
        label(draw, (28, 92), str(chosen), 36)
        for place, number in enumerate(others):
            board.paste(picture(jobs, job, number).resize((448, 299)), (place * 448, 1050))
            label(draw, (place * 448 + 16, 1012), str(number), 32)
        board.save(out / f"board-{key}.jpg", quality=90)
        label(strip_draw, (slot * 896 + 24, 16), title, 40)
        strip.paste(hero.resize((896, 597)), (slot * 896, 73))
        label(sheet_draw, (24, slot * 520 + 10), title, 48)
        for number in range(1, 7):
            corner = ((number - 1) * 672, slot * 520 + 72)
            sheet.paste(picture(jobs, job, number).resize((672, 448)), corner)
            label(sheet_draw, (corner[0] + 12, corner[1] + 2), str(number), 40)
    strip.save(out / "compare.jpg", quality=90)
    sheet.save(out / "all-latest.jpg", quality=90)


main(Path(sys.argv[1]), Path(sys.argv[2]))
