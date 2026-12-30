"""Synthesises the heavy impact sounds of Scrap Arena (#100).

Every sample is computed here from sines and seeded noise, so no recording or
third-party material is involved. Running it again gives the same files.

    python build_impacts.py candidates <folder>
    python build_impacts.py steel-round-2 <folder>
    python build_impacts.py takes <folder>

"candidates" writes one WAV for each variant and surface, and one audition
file a surface (variants A, B, C in order, a second apart). "steel-round-2"
writes the takes of the variants of STEEL_ROUND_2. "takes" writes the
sounds the game plays: for each surface, the variant the owner chose
(ACCEPTED), first exactly as auditioned, then OTHER_TAKES more of the same
recipe with other noise, as loud, so repeated hits differ.

Both print the technical checks. Those say nothing about how a sound feels:
that takes a listener.
"""

import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, sosfilt, welch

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
# Second round for steel: C's blow and roll without its ringing modes, which
# the owner heard as a bell. Each names the function that makes its metal.
STEEL_ROUND_2 = {"D-plate": "plate", "E-armour": "armour", "F-tear": "torn"}
# The owner's choice, 2026-12-30; steel is from the second round.
ACCEPTED = {"steel": "E-armour", "concrete": "A-mass"}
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


def plate(rng, t):
    """Sheet buckling: many short modes, struck again and again, none leading."""
    out = np.zeros_like(t)
    strikes = np.concatenate(([0.0], np.sort(rng.exponential(0.05, 9))))
    for k, at in enumerate(strikes):
        start = int(at * RATE)
        if start >= t.size:
            continue
        local = t[: t.size - start]
        strike = np.zeros_like(local)
        for _ in range(45):
            frequency = np.exp(rng.uniform(np.log(160.0), np.log(3800.0)))
            decay = rng.uniform(0.012, 0.045) * (500.0 / frequency) ** 0.3
            strike += np.sin(2 * np.pi * frequency * local + rng.uniform(0, 2 * np.pi)) * np.exp(-local / decay)
        out[start:] += unit(strike) * (1.0 if k == 0 else rng.uniform(0.2, 0.55) * np.exp(-at / 0.12))
    return unit(out)


def armour(rng, t):
    """Thick armour: one dead clank and the plate settling back, no ring."""
    noise = rng.standard_normal(t.size)
    out = unit(band(noise, 260.0, 1100.0) * np.exp(-t / 0.035))
    out += 0.5 * unit(band(noise, 1100.0, 3200.0) * np.exp(-t / 0.014))
    back = int(rng.uniform(0.045, 0.06) * RATE)
    second = band(rng.standard_normal(t.size - back), 180.0, 750.0) * np.exp(-t[: t.size - back] / 0.05)
    out[back:] += 0.55 * unit(second)
    return unit(out)


def torn(rng, t):
    """Metal ripped open: a rough scrape falling in pitch after the contact."""
    noise = rng.standard_normal(t.size)
    out = unit(band(noise, 500.0, 2800.0) * np.exp(-t / 0.02))
    # The grip and slip of the tear: grains at an uneven rate, ever lower.
    at = 0.015
    while at < 0.42:
        start, span = int(at * RATE), int(rng.uniform(0.006, 0.02) * RATE)
        low = 1500.0 * np.exp(-at / 0.22) * rng.uniform(0.7, 1.4)
        grain = band(rng.standard_normal(span), low, low * 2.5) * np.hanning(span)
        out[start:start + span] += unit(grain) * 0.75 * np.exp(-at / 0.16)
        at += rng.uniform(0.005, 0.016)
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


def impact(variant, surface, seed, metal=steel):
    v = VARIANTS[variant]
    rng = np.random.default_rng(seed)
    t = np.arange(int(v["length"] * RATE)) / RATE
    attack = np.minimum(t / 0.0008, 1.0)

    crack = unit(band(rng.standard_normal(t.size), 1400.0, 9000.0) * np.exp(-t / 0.011))
    high, low = v["sweep"]
    frequency = low + (high - low) * np.exp(-t / 0.045)
    thump = np.sin(2 * np.pi * np.cumsum(frequency) / RATE) * np.exp(-t / v["thump_decay"])
    body = unit(band(rng.standard_normal(t.size), 60.0, 420.0) * np.exp(-t / 0.11))
    material = (metal if surface == "steel" else concrete)(rng, t)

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


def ringing(signal):
    """How far the strongest tone stands out of its surroundings, in dB, from
    0.1 to 0.9 s after the hit: high for a bell, low for a noise."""
    x = signal[int(0.1 * RATE):int(0.9 * RATE)]
    f, power = welch(x, RATE, nperseg=8192, noverlap=6144)
    most = 0.0
    for i in np.flatnonzero((f > 120.0) & (f < 4000.0)):
        around = power[(f > f[i] / 1.26) & (f < f[i] * 1.26)]
        # Tones far below the loudest sound are not heard.
        if power[i] > power.max() * 1e-4:
            most = max(most, 10 * np.log10(power[i] / np.median(around)))
    return most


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
          f"last {db(abs(x[-1])):5.0f} dB  ringing {ringing(x):4.1f} dB  energy <120/<500/<2k/>2k Hz: "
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


def match(signal, reference):
    """The signal as loud as the reference, its peak kept within PEAK."""
    signal = signal * loudest(reference) / loudest(signal)
    return signal * min(1.0, PEAK / np.max(np.abs(signal)))


def steel_round_2(name):
    """The takes of a variant of the second round, as loud as the first C."""
    reference = candidates()["steel", "C-shell"]
    seed = 3000 + 100 * list(STEEL_ROUND_2).index(name)
    metal = globals()[STEEL_ROUND_2[name]]
    return [match(impact("C-shell", "steel", seed + i, metal), reference) for i in range(1 + OTHER_TAKES)]


def write_steel_round_2(folder):
    for name in STEEL_ROUND_2:
        for i, take in enumerate(steel_round_2(name)):
            path = folder / f"impact-steel-{name}-{i + 1}.wav"
            write(path, take)
            check(f"steel {name} {i + 1}", path)


def write_takes(folder):
    concrete_takes = [candidates()["concrete", ACCEPTED["concrete"]]]
    for i in range(OTHER_TAKES):
        concrete_takes.append(match(impact(ACCEPTED["concrete"], "concrete", 2100 + i), concrete_takes[0]))
    for surface, takes in (("steel", steel_round_2(ACCEPTED["steel"])), ("concrete", concrete_takes)):
        for i, take in enumerate(takes):
            path = folder / f"impact_{surface}_{i + 1}.wav"
            write(path, take)
            check(path.stem, path)


def main():
    modes = {"candidates": write_candidates, "steel-round-2": write_steel_round_2, "takes": write_takes}
    if len(sys.argv) != 3 or sys.argv[1] not in modes:
        sys.exit(__doc__)
    folder = Path(sys.argv[2])
    folder.mkdir(parents=True, exist_ok=True)
    modes[sys.argv[1]](folder)


if __name__ == "__main__":
    main()
