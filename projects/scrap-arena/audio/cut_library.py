"""Cuts the sounds chosen from the owner's libraries into the game's folder.

The libraries are commercial and the repository is public, so neither they nor
the files made here are in Git (game/.gitignore); library_sounds.json is: it
says which file each sound is cut from, where, and for how long. Run from
projects/scrap-arena/, ffmpeg on the path:

    python audio/cut_library.py <folder of the libraries> game/data/audio/library

Then open the project in Godot once, so that it imports them. Every sound is
48 kHz, 16-bit mono, brought to the same level for the ear as the hits of
build_impacts.py, or as near as its peak lets it.
"""
import json
import subprocess
import sys
import zipfile
from pathlib import Path

import numpy as np
from scipy.io import wavfile

from build_impacts import RATE, loudest

EAR_DB = -15.0
PEAK = 0.89
START_FADE = 0.002
END_FADE = 0.8
# A cut that runs to its file's own end needs only this.
SHORT_FADE = 0.05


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


def main():
    root, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    chosen = json.loads(Path(__file__).with_name("library_sounds.json").read_text(encoding="utf-8"))
    for name, takes in chosen.items():
        for number, sound in enumerate(takes, 1):
            piece = cut(decode(root, sound), sound["start"], sound["seconds"])
            wavfile.write(out / f"{name}_{number}.wav", RATE, np.round(piece * 32767).astype(np.int16))
            print(f"{name}_{number}.wav  {sound['code']:4} {len(piece) / RATE:.1f} s")


if __name__ == "__main__":
    main()
