"""Edits the 30-second concept trailer (#274): six clips, the end card, the sound.

    python projects/scrap-arena/trailer/assemble.py --clips <jobs/night folder> --sound <folder of build_sound.py> --out <folder>

The clips are those of the night jobs, <jobs/night folder>/trailer-s1 to
trailer-s6, each with its video in assets/ (#273). A shot whose clip is not
there yet gets a slate that says so, and the files are then named "animatic",
so it cannot pass for the trailer. The end card is set in type and laid over
the last 1.5 s. Picture and counts are those of
docs/scrap-arena/trailer-30s-storyboard.md.

It writes <name>.mp4 (with the music) and <name>-no-music.mp4, where <name> is
"draft" or "animatic", and needs ffmpeg and Pillow.
"""

import argparse
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FPS = 24
SIZE = (1280, 720)
SHOTS = 6
FRAMES = 120  # a shot
CARD_FROM = 28.5
CARD_FADE = 0.25
FONTS = Path("C:/Windows/Fonts")
VIDEO = ["-c:v", "libx264", "-preset", "slow", "-crf", "17", "-pix_fmt", "yuv420p"]
ACTIONS = [
    "Badlands: the buggy drives in; a Martian machine on the horizon",
    "The blade severs a limb; it lies on the ground",
    "Martian outpost: base, column, drones",
    "The bastion crumbles: a chain in several steps",
    "Fortress city: Salvagers push in and are driven back",
    "The garrison out of the smoke; the card",
]


def font(name, size):
    return ImageFont.truetype(str(FONTS / name), size)


def centred(draw, y, text, face, fill, stroke=0):
    width = draw.textlength(text, font=face)
    draw.text(((SIZE[0] - width) / 2, y), text, font=face, fill=fill, stroke_width=stroke, stroke_fill=(0, 0, 0, 230))


def card(path):
    image = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    # A band behind the type, so it reads on whatever the last shot shows.
    for y in range(200, 540):
        strength = min(1.0, (y - 200) / 90, (540 - y) / 90)
        draw.line([(0, y), (SIZE[0], y)], fill=(8, 8, 10, int(185 * strength)))
    centred(draw, 252, "SCRAP ARENA", font("impact.ttf", 128), (244, 236, 220, 255), 4)
    centred(draw, 408, "DISTRUGGI. RECUPERA. RICOSTRUISCI.", font("bahnschrift.ttf", 42), (255, 171, 64, 255), 2)
    centred(draw, 668, "Concept trailer, not gameplay", font("bahnschrift.ttf", 22), (225, 225, 225, 235), 2)
    image.save(path)


def slate(path, number):
    image = Image.new("RGB", SIZE, (30, 27, 26))
    draw = ImageDraw.Draw(image)
    centred(draw, 250, f"SHOT {number}", font("impact.ttf", 96), (244, 236, 220))
    centred(draw, 380, ACTIONS[number - 1], font("bahnschrift.ttf", 32), (255, 171, 64))
    centred(draw, 450, f"{(number - 1) * 5:02d}-{number * 5:02d} s | placeholder: the clip is not generated yet",
            font("bahnschrift.ttf", 24), (170, 170, 170))
    image.save(path)


def ffmpeg(*arguments):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *[str(a) for a in arguments]], check=True)


def clip_of(folder, number):
    videos = sorted((folder / f"trailer-s{number}" / "assets").glob("*.mp4"), key=lambda p: p.stat().st_mtime)
    return videos[-1] if videos else None


def frames_of(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-count_frames",
                          "-show_entries", "stream=nb_read_frames", "-of", "csv=p=0", str(path)],
                         check=True, capture_output=True, text=True).stdout
    return int(out.strip().rstrip(","))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--clips", type=Path, required=True)
    parser.add_argument("--sound", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory() as temporary:
        work = Path(temporary)
        segments, missing = [], []
        for number in range(1, SHOTS + 1):
            segment = work / f"segment-{number}.mp4"
            clip = clip_of(options.clips, number)
            if clip:
                # 1280x704 as generated: crop to 16:9 first, so nothing is stretched.
                ffmpeg("-i", clip, "-vf", f"crop=1252:704,scale={SIZE[0]}:{SIZE[1]}:flags=lanczos,setsar=1,fps={FPS}",
                       "-frames:v", FRAMES, "-an", *VIDEO, segment)
                print(f"shot {number}: {clip}")
            else:
                missing.append(number)
                slate(work / f"slate-{number}.png", number)
                ffmpeg("-loop", "1", "-framerate", FPS, "-i", work / f"slate-{number}.png",
                       "-frames:v", FRAMES, *VIDEO, segment)
                print(f"shot {number}: no clip, slate")
            if frames_of(segment) != FRAMES:
                sys.exit(f"shot {number} has {frames_of(segment)} frames, not {FRAMES}: its clip is too short")
            segments.append(segment)

        listing = work / "segments.txt"
        listing.write_text("".join(f"file '{s.as_posix()}'\n" for s in segments), encoding="utf-8")
        ffmpeg("-f", "concat", "-safe", "0", "-i", listing, "-c", "copy", work / "picture.mp4")
        card(work / "card.png")
        overlay = (f"[1:v]format=rgba,fade=in:st={CARD_FROM}:d={CARD_FADE}:alpha=1[card];"
                   f"[0:v][card]overlay=enable='gte(t,{CARD_FROM})'[v]")
        ffmpeg("-i", work / "picture.mp4", "-loop", "1", "-framerate", FPS, "-t", SHOTS * FRAMES / FPS, "-i", work / "card.png",
               "-filter_complex", overlay, "-map", "[v]", "-frames:v", SHOTS * FRAMES, *VIDEO, work / "titled.mp4")

        name = "animatic" if missing else "draft"
        for suffix, sound in (("", "mix.wav"), ("-no-music", "mix-no-music.wav")):
            target = options.out / f"{name}{suffix}.mp4"
            ffmpeg("-i", work / "titled.mp4", "-i", options.sound / sound, "-map", "0:v", "-map", "1:a",
                   "-c:v", "copy", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", target)
            print(f"{target}: {frames_of(target)} frames")
    if missing:
        print(f"placeholders for shots {', '.join(map(str, missing))}: this is not the draft")


if __name__ == "__main__":
    main()
