"""Makes the heavy cannon's shots (#103) from recordings of real guns.

The recordings are in the public domain; README.md gives the page of each. A
take is the recording cut to one shot, or that with the low end a camera's
microphone loses, made here: the pressure wave of the blast (a Friedlander
pulse), a falling thump and a short rumble. Every take is as loud for the ear
as the library's sounds (cut_library.py). Run from projects/scrap-arena/,
ffmpeg on the path:

    python audio/build_cannon.py <folder of the recordings> game/data/audio/cannon

The folder holds the videos as downloaded, or their sound, named as in TAKES,
with any extension. Then open the project in Godot once to import the files.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, sosfiltfilt

from build_impacts import RATE, loudest
from cut_library import EAR_DB, PEAK

COAST, AIR, ARMY = "dvids_913363", "dvids_944473", "dvids_944056"
# The takes the owner chose, by the code they were auditioned under: the
# recording, the second of the shot, the length, the share of added low end
# (0: the recording alone) and the seed of its noise.
TAKES = {
    "R1": (COAST, 23.55, 3.8, 1.0, 9),
    "R3": (AIR, 34.07, 4.0, 1.0, 11),
    "R7": (ARMY, 41.43, 5.0, 1.0, 15),
    "V5": (ARMY, 22.45, 4.0, 0, 0),
    "V9": (ARMY, 41.43, 5.0, 0, 0),
}
BEFORE = 0.004


def recording(path):
    """The recording in mono, with the peaks its microphone cut off redrawn."""
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(path), "-vn", "-ar", str(RATE), "-c:a", "pcm_s16le", "-f", "wav", "pipe:1"],
        stdout=subprocess.PIPE, check=True).stdout
    mono = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", "pipe:0", "-af", "volume=-9dB,adeclip=t=8,pan=mono|c0=0.5*c0+0.5*c1",
         "-f", "f32le", "-ar", str(RATE), "pipe:1"], input=raw, stdout=subprocess.PIPE, check=True).stdout
    return np.frombuffer(mono, np.float32).astype(float)


def onset(signal, near):
    """The first sample of the shot, sought around the second given."""
    first = int(max(near - 0.12, 0) * RATE)
    window = np.abs(signal[first:int((near + 0.15) * RATE)])
    return first + int(np.argmax(window > 0.18 * window.max()))


def low_end(length, seed):
    rng = np.random.default_rng(seed)
    t = np.arange(length) / RATE
    wave = (1 - t / 0.016) * np.exp(-t / 0.016)
    pitch = 36.0 + 62.0 * np.exp(-t / 0.055)
    thump = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t / 0.20) * np.minimum(t / 0.004, 1)
    rumble = sosfilt(butter(3, [28, 110], "band", fs=RATE, output="sos"), rng.standard_normal(length))
    rumble *= np.minimum(t / 0.05, 1) * np.exp(-t / 0.75) / np.abs(rumble).max()
    return 0.8 * wave + 1.0 * thump + 0.75 * rumble


def shot(signal, near, seconds, added, seed):
    begin = max(onset(signal, near) - int(BEFORE * RATE), 0)
    x = signal[begin:begin + int(seconds * RATE)].copy()
    x = sosfiltfilt(butter(2, 24, "high", fs=RATE, output="sos"), x)
    x /= np.abs(x).max()
    if added:
        lows = np.zeros(len(x))
        at = int(BEFORE * RATE)
        lows[at:] = low_end(len(x) - at, seed)
        x = np.tanh(1.5 * (x + 0.9 * added * lows / np.abs(lows).max())) / np.tanh(1.5)
    fade = int(min(1.2, seconds / 3) * RATE)
    x[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade)) ** 2
    rise = int(0.002 * RATE)
    x[:rise] *= np.linspace(0, 1, rise)
    return x * min(10 ** (EAR_DB / 20) / loudest(x), PEAK / np.abs(x).max())


def main():
    folder, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    loaded = {}
    for number, (code, (source, near, seconds, added, seed)) in enumerate(TAKES.items(), 1):
        if source not in loaded:
            loaded[source] = recording(next(folder.glob(source + ".*")))
        x = shot(loaded[source], near, seconds, added, seed)
        wavfile.write(out / f"cannon_{number}.wav", RATE, np.round(x * 32767).astype(np.int16))
        print(f"cannon_{number}.wav  {code}  {len(x) / RATE:.1f} s")


if __name__ == "__main__":
    main()
