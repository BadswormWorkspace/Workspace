"""Synthesises the heavy impact sounds of Scrap Arena (#100).

Every sample is computed here from sines and seeded noise, so no recording or
third-party material is involved. Running it again gives the same files.

    python build_impacts.py candidates <folder>
    python build_impacts.py takes <folder>

"candidates" writes one WAV for each variant and surface, and one audition
file a surface (variants A, B, C in order, a second apart). "takes" writes the
sounds the game plays: for each surface, the variant the owner chose
(ACCEPTED), first exactly as auditioned, then OTHER_TAKES more of the same
recipe with other noise, at the same loudness, so repeated hits differ.

Both print the technical checks. Those say nothing about how a sound feels:
that takes a listener.
"""

import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, sosfilt

RATE = 48000
PEAK = 10 ** (-1.0 / 20.0)
# Loudest 400 ms of every candidate, so none wins by being louder. It is
# measured above EAR_LOW: the ear, and most speakers, barely count what is below.
TARGET_RMS = 10 ** (-15.0 / 20.0)
EAR_LOW = 150.0

# How much of each layer a variant has. Times are in seconds.
VARIANTS = {
    # Weight first: a deep blow, a dull contact, a short tail.
    "A-mass": dict(crack=0.5, thump=1.0, sweep=(190.0, 52.0), thump_decay=0.2,
                   body=1.3, material=0.6, tail=0.12, tail_decay=0.5, drive=2.6, length=1.6),
    # The surface first: a hard contact, the material giving way.
    "B-tear": dict(crack=0.9, thump=0.8, sweep=(210.0, 58.0), thump_decay=0.15,
                   body=0.7, material=0.9, tail=0.12, tail_decay=0.6, drive=2.2, length=1.8),
    # Power first: a saturated blow and a long low roll after it.
    "C-shell": dict(crack=0.8, thump=1.0, sweep=(230.0, 46.0), thump_decay=0.26,
                    body=1.5, material=0.8, tail=0.5, tail_decay=1.3, drive=3.5, length=2.8),
}
SURFACES = ("steel", "concrete")
# The owner's choice, 2026-12-30.
ACCEPTED = {"steel": "C-shell", "concrete": "A-mass"}
OTHER_TAKES = 3


def band(signal, low, high):
    """The signal between two frequencies; None leaves that side open."""
    if low is None:
        sos = butter(2, high, "lowpass", fs=RATE, output="sos")
    elif high is None:
        sos = butter(2, low, "highpass", fs=RATE, output="sos")
    else:
        sos = butter(2, (low, high), "bandpass", fs=RATE, output="sos")
    return sosfilt(sos, signal)


def unit(signal):
    return signal / max(np.max(np.abs(signal)), 1e-9)


def steel(rng, t):
    """A thick plate: inharmonic modes, the high ones dying first."""
    out = np.zeros_like(t)
    for ratio in (1.0, 1.52, 2.11, 2.83, 3.67, 4.90, 6.35, 8.20, 10.7):
        frequency = 172.0 * ratio * rng.uniform(0.98, 1.02)
        decay = 0.55 / ratio ** 0.65
        # Two close partials beat, as an uneven plate does.
        for detune in (1.0, rng.uniform(1.003, 1.009)):
            out += (np.sin(2 * np.pi * frequency * detune * t + rng.uniform(0, 2 * np.pi))
                    * np.exp(-t / decay) / ratio ** 0.55)
    return unit(out)


def concrete(rng, t):
    """Masonry giving way: a crunch, then chunks and grit thinning out."""
    noise = rng.standard_normal(t.size)
    crunch = unit(band(noise, 250.0, 2600.0) * np.exp(-t / 0.07))
    debris = np.zeros_like(t)
    for _ in range(90):
        at = 0.02 + rng.exponential(0.22)
        start = int(at * RATE)
        if start >= t.size:
            continue
        span = min(int(rng.uniform(0.008, 0.05) * RATE), t.size - start)
        low = rng.uniform(180.0, 1800.0)
        grain = band(rng.standard_normal(span), low, low * 2.2)
        grain *= np.exp(-np.arange(span) / (span * 0.25))
        debris[start:start + span] += unit(grain) * rng.uniform(0.15, 0.7) * np.exp(-at / 0.45)
    return unit(crunch + 0.8 * debris)


def impact(variant, surface, seed):
    v = VARIANTS[variant]
    rng = np.random.default_rng(seed)
    t = np.arange(int(v["length"] * RATE)) / RATE
    attack = np.minimum(t / 0.0008, 1.0)

    crack = unit(band(rng.standard_normal(t.size), 1400.0, 9000.0) * np.exp(-t / 0.011))
    high, low = v["sweep"]
    frequency = low + (high - low) * np.exp(-t / 0.045)
    thump = np.sin(2 * np.pi * np.cumsum(frequency) / RATE) * np.exp(-t / v["thump_decay"])
    body = unit(band(rng.standard_normal(t.size), 60.0, 420.0) * np.exp(-t / 0.11))
    material = (steel if surface == "steel" else concrete)(rng, t)

    dry = (v["crack"] * crack + v["thump"] * thump + v["body"] * body
           + v["material"] * material) * attack
    # Saturation adds the harmonics that carry the low blow on small speakers.
    dry = np.tanh(v["drive"] * dry / np.max(np.abs(dry)))

    room = band(rng.standard_normal(t.size), 45.0, 900.0) * np.exp(-t / v["tail_decay"] * 2.3)
    room[: int(0.012 * RATE)] = 0.0
    wet = unit(fftconvolve(dry, room)[: t.size])
    out = band(dry + v["tail"] * wet, 28.0, None)

    fade = int(0.25 * RATE)
    out[-fade:] *= np.cos(np.linspace(0.0, np.pi / 2, fade)) ** 2
    return out


def loudest(signal, seconds=0.4):
    span = int(seconds * RATE)
    total = np.concatenate(([0.0], np.cumsum(band(signal, EAR_LOW, None) ** 2)))
    return float(np.sqrt(np.max(total[span:] - total[:-span]) / span))


def level(signals):
    """Brings all to one loudness, lowered together if a peak would pass PEAK."""
    matched = [s * TARGET_RMS / loudest(s) for s in signals]
    highest = max(np.max(np.abs(s)) for s in matched)
    return [s * min(1.0, PEAK / highest) for s in matched]


def write(path, signal):
    wavfile.write(path, RATE, np.round(signal * 32767.0).astype(np.int16))


def db(value):
    return 20 * np.log10(max(value, 1e-9))


def check(name, path):
    rate, data = wavfile.read(path)
    x = data / 32768.0
    power = np.abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(x.size, 1 / rate)
    share = [100 * power[(f >= a) & (f < b)].sum() / power.sum()
             for a, b in ((0, 120), (120, 500), (500, 2000), (2000, 24000))]
    onset = 1000 * np.argmax(np.abs(x) > 0.1 * np.abs(x).max()) / rate
    print(f"{name:20s} {x.size / rate:4.1f}s  peak {db(np.abs(x).max()):6.2f} dBFS  "
          f"400ms {db(loudest(x)):6.2f} dB  onset {onset:4.1f} ms  dc {x.mean():+.4f}  "
          f"last {db(abs(x[-1])):5.0f} dB  energy <120/<500/<2k/>2k Hz: "
          + "/".join(f"{s:.0f}%" for s in share))


def candidates():
    """Every variant on every surface, by (surface, variant), at one loudness."""
    names, signals = [], []
    for s, surface in enumerate(SURFACES):
        for v, variant in enumerate(VARIANTS):
            names.append((surface, variant))
            signals.append(impact(variant, surface, 1000 + 10 * s + v))
    return dict(zip(names, level(signals)))


def write_candidates(folder):
    sounds = candidates()
    for (surface, variant), signal in sounds.items():
        path = folder / f"impact-{surface}-{variant}.wav"
        write(path, signal)
        check(f"{surface} {variant}", path)
    gap = np.zeros(RATE)
    for surface in SURFACES:
        parts = [part for (of, _), signal in sounds.items() if of == surface
                 for part in (signal, gap)]
        write(folder / f"audition-{surface}-A-B-C.wav", np.concatenate(parts[:-1]))


def write_takes(folder):
    sounds = candidates()
    for s, surface in enumerate(SURFACES):
        variant = ACCEPTED[surface]
        takes = [sounds[surface, variant]]
        for i in range(OTHER_TAKES):
            other = impact(variant, surface, 2000 + 100 * s + i)
            other *= loudest(takes[0]) / loudest(other)
            takes.append(other * min(1.0, PEAK / np.max(np.abs(other))))
        for i, take in enumerate(takes):
            path = folder / f"impact_{surface}_{i + 1}.wav"
            write(path, take)
            check(path.stem, path)


def main():
    modes = {"candidates": write_candidates, "takes": write_takes}
    if len(sys.argv) != 3 or sys.argv[1] not in modes:
        sys.exit(__doc__)
    folder = Path(sys.argv[2])
    folder.mkdir(parents=True, exist_ok=True)
    modes[sys.argv[1]](folder)


if __name__ == "__main__":
    main()
