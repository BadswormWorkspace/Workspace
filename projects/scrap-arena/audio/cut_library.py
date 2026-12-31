"""Cuts the sounds chosen from the owner's libraries into the game's folder.

The libraries are commercial and the repository is public, so neither they nor
the files made here are in Git (game/.gitignore); library_sounds.json is: it
says which file each sound is cut from, where, and for how long. Run from
projects/scrap-arena/, ffmpeg on the path:

    python audio/cut_library.py <folder of the libraries> game/data/audio/library

Then open the project in Godot once, so that it imports them. Every sound is
48 kHz, 16-bit mono, brought to the same level for the ear as the hits of
build_impacts.py, or as near as its peak lets it.

A sound with a "shape" is made otherwise. A "fuse" grows towards the blast like
those of build_fuses.py, which makes takes 1 to 3; a "take" is its number. A "loop" repeats without a gap: its end blends into
the second before its start, unless it is a whole file that loops already, and
its file holds the loop's points, which Godot reads on import.
"""
import json
import struct
import subprocess
import sys
import zipfile
from pathlib import Path

import numpy as np
from scipy.io import wavfile

from build_fuses import FUSE_DB, grown, level
from build_impacts import RATE, loudest

EAR_DB = -15.0
PEAK = 0.89
START_FADE = 0.002
END_FADE = 0.8
# A cut that runs to its file's own end needs only this.
SHORT_FADE = 0.05
FIRE_DB = -23.0
BLEND = 1.0


def decode(root, sound):
    path = root / sound["archive"]
    raw = zipfile.ZipFile(path).read(sound["path"]) if sound["path"] else path.read_bytes()
    out = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", "pipe:0", "-f", "f32le", "-ac", "1", "-ar", str(RATE), "pipe:1"],
        input=raw, stdout=subprocess.PIPE, check=True).stdout
    return np.frombuffer(out, np.float32).astype(float)


def cut(signal, start, seconds):
    end = int((start + seconds) * RATE)
    piece = signal[int(start * RATE):end].copy()
    fade = min(len(piece) // 3, int(RATE * (SHORT_FADE if end >= len(signal) else END_FADE)))
    piece[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade)) ** 2
    rise = int(START_FADE * RATE)
    piece[:rise] *= np.linspace(0, 1, rise)
    return piece * min(10 ** (EAR_DB / 20) / loudest(piece), PEAK / np.abs(piece).max())


def fuse(signal, sound):
    return level(grown(signal[round(sound["start"] * RATE):], sound["from"], sound["bend"]), FUSE_DB)


def loop(signal, sound):
    """The end blends into what came before the start, at equal power."""
    begin, blend = round(sound["start"] * RATE), int(BLEND * RATE)
    piece = signal[begin:begin + round(sound["seconds"] * RATE)].copy()
    if begin:
        turn = np.linspace(0, np.pi / 2, blend)
        piece[-blend:] = piece[-blend:] * np.cos(turn) + signal[begin - blend:begin] * np.sin(turn)
    return level(piece, FIRE_DB)


def add_loop_points(path, length):
    """Writes a "smpl" chunk: one forward loop over the whole file."""
    head = (0, 0, 10 ** 9 // RATE, 60, 0, 0, 0, 1, 0)  # the note 60, one loop
    points = (0, 0, 0, length - 1, 0, 0)  # forward, first and last sample, for ever
    chunk = struct.pack("<4s16I", b"smpl", 60, *head, *points)
    raw = path.read_bytes() + chunk
    path.write_bytes(raw[:4] + struct.pack("<I", len(raw) - 8) + raw[8:])


SHAPES = {"fuse": fuse, "loop": loop}


def main():
    root, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    chosen = json.loads(Path(__file__).with_name("library_sounds.json").read_text(encoding="utf-8"))
    for name, takes in chosen.items():
        for number, sound in enumerate(takes, 1):
            number = sound.get("take", number)
            shape = sound.get("shape")
            signal = decode(root, sound)
            piece = SHAPES[shape](signal, sound) if shape else cut(signal, sound["start"], sound["seconds"])
            path = out / f"{name}_{number}.wav"
            wavfile.write(path, RATE, np.round(piece * 32767).astype(np.int16))
            if shape == "loop":
                add_loop_points(path, len(piece))
            print(f"{name}_{number}.wav  {sound['code']:4} {len(piece) / RATE:.1f} s")


if __name__ == "__main__":
    main()
