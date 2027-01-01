"""Makes the tank's shot and shell blast (#347) in three versions, to choose by playing.

The owner's points (direction.md, 2027-01-01): the shot is in the open, dry
and heavy, with a short tail that fades into the distance and does not pile up;
the blast sounds of the same weapon and is immediate. So no take has a room or
an echo, each grows darker as it dies, and a shot is shorter than the heavy
cannon's 1.5 s between two.

    A  computed here from sines and seeded noise
    B  the real guns of cannon_*.wav (build_cannon.py), their long tail taken off
    C  one gun of the libraries, Stormwave's Light Naval Cannon Blast

The blast of B and C is other takes, or the same ones, of the same gun played
slower, with debris computed here. Every take is as loud for the ear as the
others, so that no version wins by being louder.

Run from projects/scrap-arena/, ffmpeg on the path, after build_cannon.py (or
"npm run assets -- restore"), with the folder of the libraries:

    python audio/build_tank.py <folder of the libraries> game/data/audio

Then open the project in Godot once to import the files.
"""
import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly

from build_impacts import RATE, band, loudest, unit
from cut_library import EAR_DB, PEAK, decode

SHOT_SECONDS = 1.3
BLAST_SECONDS = 1.6
FADE = 0.3
ARCHIVE = "Game Audio Collection/scifigamesoundeffectsbundle_row.zip"
STORMWAVE = "Stormwave Audio Sci-Fi Sound Effects Bundle/Weapons/Ballistic Weapons/Light Naval Cannon Blast %d.wav"
# The takes of the library's gun: those that reach their peak at once and drop
# soonest. The blast is cut from others, so a hit does not repeat its shot.
SHOT_TAKES = (3, 6, 12, 10)
BLAST_TAKES = (2, 13, 15, 18)


def seconds(length):
    return np.arange(int(length * RATE)) / RATE


def finished(x):
    """Faded out at its end, and as loud for the ear as every other take."""
    rise = int(0.001 * RATE)
    x[:rise] *= np.linspace(0, 1, rise)
    fade = int(FADE * RATE)
    x[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade)) ** 2
    return x * min(10 ** (EAR_DB / 20) / loudest(x), PEAK / np.abs(x).max())


def pressure(t, low, high, fall, decay):
    """The blow itself: the pressure wave, and a thump falling in pitch."""
    u = t / 0.014
    pitch = low + high * np.exp(-t / fall)
    thump = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t / decay) * np.minimum(t / 0.003, 1)
    return (1 - u) * np.exp(-u), thump


def distance(rng, t, high, middle, low):
    """The tail: each band dies at its own pace, the high first, so it moves away."""
    out = np.zeros_like(t)
    for (bottom, top, gain), decay in zip(((800, 2600, 0.5), (220, 800, 0.8), (50, 220, 1.0)), (high, middle, low)):
        out += gain * unit(band(rng.standard_normal(t.size), bottom, top)) * np.exp(-t / decay)
    return out * (1 - np.exp(-t / 0.05))


def debris(rng, length, level):
    """Bits thrown up and falling back: short grains, thinning out."""
    out = np.zeros(int(length * RATE))
    for _ in range(70):
        at = int((0.04 + rng.exponential(0.25)) * RATE)
        size = int(rng.uniform(0.005, 0.03) * RATE)
        if at + size >= out.size:
            continue
        grain = band(rng.standard_normal(size), 700.0, 6000.0) * np.exp(-np.arange(size) / (size / 4))
        out[at:at + size] += unit(grain) * rng.uniform(0.2, 1.0) * np.exp(-at / RATE / 0.35)
    return level * out


def snap(rng, t, decay):
    """The edge of the blow, what a dry shot in the open has and a muffled one lacks."""
    crack = unit(band(rng.standard_normal(t.size), 2000.0, None) * np.exp(-t / decay))
    return crack + unit(band(rng.standard_normal(t.size), 700.0, 3500.0) * np.exp(-t / (2.5 * decay)))


def synthesized(rng, t, thump_low, thump_high, thump_decay, body_decay, tail, edge):
    wave, thump = pressure(t, thump_low, thump_high, 0.07, thump_decay)
    body = unit(band(rng.standard_normal(t.size), 150.0, 1600.0) * np.exp(-t / body_decay))
    x = edge * snap(rng, t, 0.012) + 0.45 * wave + 2.2 * body + 0.55 * thump + 0.5 * distance(rng, t, *tail)
    return np.tanh(1.4 * x) / np.tanh(1.4)


def shot_a(seed):
    rng, t = np.random.default_rng(seed), seconds(SHOT_SECONDS)
    return finished(synthesized(rng, t, 45.0, 75.0, 0.16, 0.085, (0.12, 0.24, 0.34), 1.3))


def blast_a(seed):
    rng, t = np.random.default_rng(seed), seconds(BLAST_SECONDS)
    x = synthesized(rng, t, 34.0, 60.0, 0.24, 0.13, (0.15, 0.30, 0.42), 0.9)
    return finished(x + debris(rng, BLAST_SECONDS, 0.3))


def dried(signal, length, hold, decay):
    """A recording's blow as it is, then its tail cut short and growing darker."""
    onset = int(np.argmax(np.abs(signal) > 0.18 * np.abs(signal).max()))
    x = signal[max(onset - int(0.003 * RATE), 0):][:int(length * RATE)].copy()
    x = np.pad(x, (0, int(length * RATE) - x.size))
    t = seconds(length)
    dark = np.clip((t - hold) / 0.5, 0, 1)
    x = x * (1 - dark) + band(x, None, 500.0) * dark
    return x * np.exp(-np.maximum(t - hold, 0) / decay)


def slowed(signal, seed):
    """The gun's own blow, lower and longer, with debris: its shell going off."""
    low = resample_poly(signal, 5, 4)
    x = unit(dried(low, BLAST_SECONDS, 0.12, 0.32))
    return finished(x + debris(np.random.default_rng(seed), BLAST_SECONDS, 0.25))


def save(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    wavfile.write(path, RATE, np.round(x * 32767).astype(np.int16))
    print(f"{path.as_posix()}  {len(x) / RATE:.1f} s")


def main():
    libraries, audio = Path(sys.argv[1]), Path(sys.argv[2])
    for number in range(1, 5):
        save(audio / "tank/a" / f"shot_{number}.wav", shot_a(347 + number))
        save(audio / "tank/a" / f"blast_{number}.wav", blast_a(357 + number))

    recorded = [wavfile.read(audio / "cannon" / f"cannon_{n}.wav")[1].astype(float) / 32768 for n in range(1, 6)]
    for number, take in enumerate(recorded, 1):
        save(audio / "tank/b" / f"shot_{number}.wav", finished(dried(take, SHOT_SECONDS, 0.07, 0.22)))
    for number, take in enumerate(recorded[:4], 1):
        save(audio / "tank/b" / f"blast_{number}.wav", slowed(take, 367 + number))

    # Cut from a library that may not be published: into library/, which Git ignores.
    gun = lambda n: decode(libraries, {"archive": ARCHIVE, "path": STORMWAVE % n})
    for number, take in enumerate(SHOT_TAKES, 1):
        save(audio / "library" / f"tank_c_shot_{number}.wav", finished(dried(gun(take), SHOT_SECONDS, 0.10, 0.30)))
    for number, take in enumerate(BLAST_TAKES, 1):
        save(audio / "library" / f"tank_c_blast_{number}.wav", slowed(gun(take), 377 + number))


if __name__ == "__main__":
    main()
