"""Makes the synthesised fuses (#181): takes 1 to 3 of the sound "fuse".

A fuse lasts as long as the game's fuse_seconds and grows towards the blast.
M1 is a hiss with sparks, M2 gas under pressure with a rattle, M3 coarse
sparks. Takes 4 and 5 are cut from the owner's libraries (cut_library.py).
Run from projects/scrap-arena/:

    python audio/build_fuses.py game/data/audio/library

The files stay out of Git, by the owner's rule of 2026-12-31: written in
teo-audio-vfx's chat and confirmed in the producer's (#230). Then open the project in Godot once to import the files.
"""
import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile

from build_impacts import RATE, band, loudest, unit

FUSE = 1.0
FUSE_DB = -20.0
CEILING = 0.89
SEED = 181


def level(signal, db):
    """As loud for the ear as asked; cracks near the ceiling are rounded off."""
    gain = 10 ** (db / 20) / loudest(signal)
    knee = CEILING / 2
    for _ in range(12):
        out = signal * gain
        over = np.abs(out) > knee
        out[over] = np.sign(out[over]) * knee * (1 + np.tanh(2 * np.abs(out[over]) / CEILING - 1))
        gain *= 10 ** (db / 20) / loudest(out)
    return out


def grown(signal, start=0.12, bend=1.6):
    """Rises from start to full over the fuse, and stops where the blast begins."""
    n = int(FUSE * RATE)
    out = signal[:n].copy()
    out *= start + (1 - start) * np.linspace(0, 1, n) ** bend
    rise, end = int(0.004 * RATE), int(0.012 * RATE)
    out[:rise] *= np.linspace(0, 1, rise)
    out[-end:] *= np.linspace(1, 0, end)
    return out


def slow(rng, n, rate, low, high):
    """A random curve between two values, with about rate turns a second."""
    k = max(4, int(n / RATE * rate) + 3)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), rng.uniform(low, high, k))


def sparks(rng, n, low, high, span=(0.002, 0.012), power=2.2):
    """Cracks at random moments, more and more often."""
    out = np.zeros(n)
    t = 0.0
    while True:
        t += rng.exponential(1 / (25 + 190 * t ** 1.6))
        i, m = int(t * RATE), int(rng.uniform(*span) * RATE)
        if i + m >= n:
            return out
        f = np.exp(rng.uniform(np.log(low), np.log(high)))
        crack = band(rng.standard_normal(m), f, min(f * 2.5, 20000)) * np.exp(-np.arange(m) / (m / 4))
        out[i:i + m] += unit(crack) * rng.uniform(0.15, 1) ** power


def takes():
    # One generator for all, so the order of the draws is part of the recipe.
    rng = np.random.default_rng(SEED)
    n = int(FUSE * RATE)
    t = np.arange(n) / RATE
    hiss = unit(band(rng.standard_normal(n), 2600, 11000)) * slow(rng, n, 45, 0.55, 1)
    # Noise whose band climbs, in steps blended together.
    vent = np.zeros(n)
    for k, f in enumerate(np.geomspace(350, 2200, 9)):
        vent += unit(band(rng.standard_normal(n), f, f * 2.6)) * np.clip(1 - np.abs(t / FUSE * 8 - k), 0, None)
    beat = np.sign(np.sin(2 * np.pi * np.cumsum(14 + 26 * t) / RATE))
    rattle = band(unit(band(rng.standard_normal(n), 70, 260)) * (0.55 + 0.45 * beat), 60, 500)
    return [
        grown(hiss + 1.1 * sparks(rng, n, 1500, 7000)),
        grown(unit(vent) + 0.35 * hiss + 0.9 * unit(rattle), 0.1),
        grown(1.6 * sparks(rng, n, 900, 6000, (0.004, 0.02), 1.4) + 0.22 * hiss, 0.3, 1.2),
    ]


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for number, take in enumerate(takes(), 1):
        take = level(take, FUSE_DB)
        wavfile.write(out / f"fuse_{number}.wav", RATE, np.round(take * 32767).astype(np.int16))
        print(f"fuse_{number}.wav  M{number}  {len(take) / RATE:.1f} s")


if __name__ == "__main__":
    main()
