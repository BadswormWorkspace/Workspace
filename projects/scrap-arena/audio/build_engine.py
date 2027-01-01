"""Makes the tank's engine and tracks (#348) in three versions, to choose by playing.

Each version is three loops: the engine idling, the engine under load and the
tracks running. The game blends the first two by how hard the engine works and
plays the third by how fast the tracks go (game/scripts/effects/drive_sounds.gd).

    A  computed here from sines and seeded noise
    B  a real tank, a Leopard 2A5, from a public domain video of the U.S. Army
    C  a heavy truck's engine and an iron chain dragged on stone, from the libraries

Every loop of a kind is as loud for the ear as the same loop of the other
versions, and closes on itself without a step.

Run from projects/scrap-arena/, ffmpeg on the path, with the folder of the
libraries and the folder that holds the video as dvids_525613.* (see README.md):

    python audio/build_engine.py <folder of the libraries> <folder of the video> game/data/audio

Then open the project in Godot once to import the files.
"""
import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.ndimage import uniform_filter1d

from build_impacts import RATE, band, unit
from cut_library import add_loop_points, decode, level

# How loud each loop is for the ear: under the load above the idle.
LEVELS = {"idle": -24.0, "load": -20.0, "tracks": -22.0}
BLEND = 0.4

# B: where each loop starts in the video, and how long it is, in seconds.
VIDEO = "dvids_525613"
RECORDED = {"idle": (29.2, 3.8), "load": (41.6, 4.2), "tracks": (34.0, 6.0)}

SPORTS = "Game Audio Collection/sportssoundeffectsbundle_row.zip"
TRUCKS = ("Fusehive - SPORTS BUNDLE [SD WAV]/BICYCLE and CAR RACING, SKATEBOARDING, "
          "MOTORCYCLES and TRUCKS [SD WAV]/MONSTER TRUCK - Lorry Heavy Vehicle %s.wav")
INDUSTRIAL = "Game Audio Collection/industrialsoundeffectsbundle_row.zip"
CHAIN = "13411 - Industrial Sound Effects Bundle/Ropes & Chains/Large Iron Chain Drag On Stone 2.wav"
LIBRARY = {"idle": (SPORTS, TRUCKS % "Idle Engine - Loop"),
           "load": (SPORTS, TRUCKS % "Engine Movement - Loop"),
           "tracks": (INDUSTRIAL, CHAIN)}


def around(x, low, high):
    """A loop filtered as it plays: round and round, so its ends still meet."""
    return band(np.tile(x, 3), low, high)[x.size:2 * x.size]


def place(into, at, grain):
    """Adds a grain, what runs past the end coming back at the start."""
    into[(at + np.arange(grain.size)) % into.size] += grain


def diesel(rng, length, firing, ragged, grit):
    """Twelve cylinders firing in turn, no two as hard as each other."""
    x = np.zeros(int(length * RATE))
    count = max(12, round(length * firing / 12) * 12)
    strength = rng.uniform(1.0 - ragged, 1.0, 12)
    t = np.arange(int(0.06 * RATE)) / RATE
    body = (0.6 * np.sin(2 * np.pi * 62 * t) + 0.6 * np.sin(2 * np.pi * 173 * t)) * np.exp(-t / 0.013)
    for number in range(count):
        at = int((number + rng.normal(0.0, 0.03)) * x.size / count)
        bark = band(rng.standard_normal(t.size), 300.0, 1800.0) * np.exp(-t / 0.006)
        place(x, at, strength[number % 12] * (body + 2.5 * grit * bark) * np.minimum(t / 0.001, 1))
    noise = rng.standard_normal(x.size)
    return unit(x) + 0.15 * unit(around(noise, 40.0, 250.0)) + 0.35 * unit(around(noise, 250.0, 1200.0)) + grit * 0.15 * unit(around(noise, 1200.0, 4000.0))


def idle_a():
    return diesel(np.random.default_rng(348), 4.0, 33.0, 0.5, 0.5)


def load_a():
    x = diesel(np.random.default_rng(358), 4.0, 66.0, 0.25, 1.0)
    # The turbocharger: a whole number of turns, so the loop closes on it.
    t = np.arange(x.size) / RATE
    return x + 0.05 * np.sin(2 * np.pi * 1450.0 * t) * (1.0 + 0.3 * np.sin(2 * np.pi * 3.0 * t))


def tracks_a():
    """Link after link coming down on its wheels, over their rumble."""
    rng = np.random.default_rng(368)
    x = np.zeros(int(6.0 * RATE))
    count = round(6.0 * 11.0)
    t = np.arange(int(0.12 * RATE)) / RATE
    for number in range(count):
        at = int((number + rng.normal(0.0, 0.08)) * x.size / count)
        clank = unit(band(rng.standard_normal(t.size), 900.0, 4000.0) * np.exp(-t / 0.012))
        for frequency in (610.0, 1130.0, 1730.0):
            clank += 0.2 * np.sin(2 * np.pi * frequency * rng.uniform(0.93, 1.07) * t) * np.exp(-t / 0.025)
        thud = np.sin(2 * np.pi * 85.0 * t) * np.exp(-t / 0.03)
        place(x, at, rng.uniform(0.5, 1.0) * (clank + 0.9 * thud) * np.minimum(t / 0.001, 1))
    return unit(x) + 0.3 * unit(around(rng.standard_normal(x.size), 50.0, 220.0))


def steadied(signal, window=0.5):
    """Held at one level: a recorded vehicle comes and goes, a loop must not."""
    envelope = np.sqrt(uniform_filter1d(signal ** 2, int(window * RATE)))
    return signal / np.maximum(envelope, 0.2 * np.median(envelope))


def looped(signal, start, seconds):
    """A stretch whose end blends into what came before its start, at equal power."""
    begin, blend = round(start * RATE), round(BLEND * RATE)
    piece = signal[begin:begin + round(seconds * RATE)].copy()
    turn = np.linspace(0, np.pi / 2, blend)
    piece[-blend:] = piece[-blend:] * np.cos(turn) + signal[begin - blend:begin] * np.sin(turn)
    return piece


def recorded(signal, kind):
    x = looped(steadied(signal), *RECORDED[kind])
    # The video's microphone kept little of what is felt: the low end is raised.
    return around(x, 600.0, None) if kind == "tracks" else x + 1.5 * around(x, 40.0, 160.0)


def save(path, x, kind):
    path.parent.mkdir(parents=True, exist_ok=True)
    x = level(x, LEVELS[kind])
    wavfile.write(path, RATE, np.round(x * 32767).astype(np.int16))
    add_loop_points(path, len(x))
    print(f"{path.as_posix()}  {len(x) / RATE:.1f} s")


def main():
    libraries, videos, audio = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
    for kind, loop in (("idle", idle_a), ("load", load_a), ("tracks", tracks_a)):
        save(audio / "tank/a" / f"{kind}.wav", loop(), kind)

    source = next(videos.glob(VIDEO + ".*"))
    video = decode(videos, {"archive": source.name, "path": None})
    for kind in RECORDED:
        save(audio / "tank/b" / f"{kind}.wav", recorded(video, kind), kind)

    # Cut from libraries that may not be published: into library/, which Git ignores.
    for kind, (archive, path) in LIBRARY.items():
        signal = decode(libraries, {"archive": archive, "path": path})
        # Without its first and last 0.2 s, where the sound starts and stops.
        x = looped(steadied(signal), 0.2 + BLEND, len(signal) / RATE - BLEND - 0.4)
        # The truck is nearly all rumble: its middle is raised, for small speakers.
        if kind != "tracks":
            x = x + 2.0 * around(x, 200.0, 2000.0)
        save(audio / "library" / f"tank_c_{kind}.wav", x, kind)


if __name__ == "__main__":
    main()
