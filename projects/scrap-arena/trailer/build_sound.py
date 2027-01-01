"""Makes the sound of the 30-second concept trailer (#274).

Every sample is computed here from sines and seeded noise, with the impact
recipes of audio/build_impacts.py: no recording, library or third-party
material. Running it again gives the same files.

    python projects/scrap-arena/trailer/build_sound.py <output folder>

It writes mix.wav (effects and the pulse composed here), mix-no-music.wav (the
master without music), pulse.wav (the music alone) and shot-1.wav to
shot-6.wav (five seconds of the mix each), 48 kHz stereo.

The times are those of docs/scrap-arena/trailer-30s-storyboard.md. CUES holds
every effect with its second: move a number there to sit a sound on the frame
where the clip shows it.

The printed checks say nothing about how it sounds: that takes a listener.
"""

import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import fftconvolve

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "audio"))
from build_impacts import RATE, armour, band, concrete, impact, torn, unit  # noqa: E402

LENGTH = 30.0
SHOT = 5.0
TARGET_LUFS_RMS = -18.0  # RMS of the parts that sound, in dBFS, before the ceiling
CEILING = 10 ** (-1.5 / 20.0)


# --- building blocks ---------------------------------------------------------

def times(seconds):
    return np.arange(int(round(seconds * RATE))) / RATE


def noise(seed, size):
    return np.random.default_rng(seed).standard_normal(size)


def fade(signal, attack=0.005, release=0.02):
    out = signal.copy()
    a, r = max(1, int(attack * RATE)), max(1, int(release * RATE))
    out[:a] *= np.linspace(0.0, 1.0, a)
    out[-r:] *= np.linspace(1.0, 0.0, r)
    return out


def sweep(t, start, end, over):
    """A sine whose pitch goes from start to end, over seconds."""
    frequency = end + (start - end) * np.exp(-t / over)
    return np.sin(2 * np.pi * np.cumsum(frequency) / RATE)


def room(signal, seconds, wet, seed, high=1400.0):
    """The signal with a tail: how far away, how big a place."""
    t = times(seconds)
    tail = band(noise(seed, t.size), 60.0, high) * np.exp(-t / (seconds / 4.0))
    tail[: int(0.02 * RATE)] = 0.0
    spread = fftconvolve(signal, tail)
    dry = np.concatenate((signal, np.zeros(spread.size - signal.size)))
    return (1.0 - wet) * unit(dry) + wet * unit(spread)


def bumps(seed, size, rate_hz):
    """A slow random curve from 0 to 1, for things that are never even."""
    rng = np.random.default_rng(seed)
    points = max(2, int(size / RATE * rate_hz) + 2)
    return np.interp(np.linspace(0, points - 1, size), np.arange(points), rng.uniform(0, 1, points))


def engine(seconds, idle, top, curve, seed):
    """A big old engine: firing pulses between idle and top hertz along curve(0..1)."""
    t = times(seconds)
    firing = idle + (top - idle) * curve(t / seconds) + 2.5 * (bumps(seed, t.size, 14) - 0.5)
    phase = 2 * np.pi * np.cumsum(firing) / RATE
    body = sum(np.sin(k * phase + k * 1.7) / k ** 0.85 for k in range(1, 14))
    # Half the firing rate: the uneven cylinders that make it a lope.
    body += 0.8 * np.sin(phase / 2.0)
    pulse = np.clip(np.sin(phase), 0.0, None) ** 4
    exhaust = band(noise(seed + 1, t.size), 90.0, 1800.0) * pulse
    out = np.tanh(2.6 * unit(unit(body) + 0.9 * unit(exhaust)))
    return fade(unit(band(out, 35.0, 4200.0)), 0.05, 0.08)


def gravel(seconds, per_second, seed):
    rng = np.random.default_rng(seed)
    out = np.zeros(int(seconds * RATE))
    for _ in range(int(seconds * per_second)):
        span = int(rng.uniform(0.004, 0.02) * RATE)
        start = rng.integers(0, out.size - span)
        low = rng.uniform(900.0, 4200.0)
        out[start:start + span] += unit(band(rng.standard_normal(span), low, low * 1.8) * np.hanning(span)) * rng.uniform(0.1, 1.0) ** 2
    return fade(unit(out), 0.1, 0.2)


def wind(seconds, seed):
    size = int(seconds * RATE)
    gusts = 0.4 + 0.6 * bumps(seed, size, 0.8)
    return fade(unit(band(noise(seed + 1, size), 180.0, 750.0) * gusts), 0.4, 0.4)


def step(seed, weight=1.0, servo=True):
    """A machine puts a foot down: the thud, the metal, the joint before it."""
    t = times(1.1)
    thud = sweep(t, 110.0 * weight, 34.0, 0.05) * np.exp(-t / 0.22)
    metal = armour(np.random.default_rng(seed), t)
    out = unit(thud + 0.35 * metal)
    if servo:
        whine_t = times(0.32)
        whine = sweep(whine_t, 240.0, 560.0, 0.12) * np.hanning(whine_t.size)
        whine += 0.4 * band(noise(seed + 1, whine_t.size), 1500.0, 3500.0) * np.hanning(whine_t.size)
        out = np.concatenate((0.16 * unit(whine), out))
    return fade(out, 0.004, 0.2)


def blade(seconds, seed):
    """The circular blade going through metal: a scream that bites and sparks."""
    rng = np.random.default_rng(seed)
    t = times(seconds)
    pitch = 2300.0 - 900.0 * (t / seconds) ** 2 + 60.0 * (bumps(seed, t.size, 30) - 0.5)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    scream = sum(np.sin(r * phase) / r for r in (1.0, 1.47, 2.09, 2.91))
    teeth = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 96.0 * t))
    grind = band(noise(seed + 1, t.size), 1800.0, 7500.0) * (0.5 + bumps(seed + 2, t.size, 45))
    out = unit(scream) * teeth + 0.9 * unit(grind)
    for _ in range(int(seconds * 90)):
        start = rng.integers(0, out.size - 200)
        out[start:start + 200] += rng.standard_normal(200) * np.exp(-np.arange(200) / 30.0) * rng.uniform(0.3, 1.4)
    env = np.minimum(t / 0.012, 1.0) * np.minimum((seconds - t) / 0.05, 1.0)
    return unit(np.tanh(2.0 * unit(out)) * env)


def clank(seed, length=0.9):
    t = times(length)
    out = armour(np.random.default_rng(seed), t) + 0.5 * sweep(t, 150.0, 70.0, 0.03) * np.exp(-t / 0.09)
    return fade(unit(out), 0.001, 0.15)


def creak(seconds, seed, high=520.0, low=140.0):
    """Metal or masonry giving under weight: it grips, slips and sags."""
    t = times(seconds)
    pitch = low + (high - low) * np.exp(-t / (seconds * 0.6)) + 40.0 * (bumps(seed, t.size, 9) - 0.5)
    phase = np.cumsum(pitch) / RATE
    saw = 2.0 * (phase % 1.0) - 1.0
    stick = (bumps(seed + 1, t.size, 22) > 0.45).astype(float)
    stick = uniform_filter1d(stick, 240)
    out = band(saw * stick, 180.0, 2600.0) + 0.3 * torn(np.random.default_rng(seed + 2), t)
    return fade(unit(out), 0.03, 0.2)


def drone(seconds, pitch, seed, doppler=0.12):
    """Rotors passing: two detuned buzzes, falling in pitch as they go by."""
    t = times(seconds)
    bend = 1.0 - doppler * np.tanh((t - seconds / 2.0) / (seconds / 6.0))
    out = np.zeros_like(t)
    for detune in (1.0, 1.013, 2.02):
        phase = np.cumsum(pitch * detune * bend) / RATE
        out += (2.0 * (phase % 1.0) - 1.0) / detune
    out *= 0.7 + 0.3 * np.sin(2 * np.pi * 31.0 * t)
    out = unit(band(out, 250.0, 3400.0)) + 0.25 * unit(band(noise(seed, t.size), 2000.0, 6000.0))
    near = np.exp(-((t - seconds / 2.0) / (seconds / 3.4)) ** 2)
    return fade(unit(out * near), 0.08, 0.12)


def energy(seconds, seed):
    """The towers: a chord of slow beats and a thin shimmer above it."""
    t = times(seconds)
    out = np.zeros_like(t)
    for f, level, beat in ((55.0, 1.0, 0.7), (82.4, 0.6, 1.1), (110.0, 0.5, 1.9), (220.6, 0.22, 3.1), (331.0, 0.12, 4.3)):
        out += level * (np.sin(2 * np.pi * f * t) + np.sin(2 * np.pi * (f + beat) * t))
    shimmer = band(noise(seed, t.size), 4200.0, 6800.0) * (0.3 + 0.7 * bumps(seed + 1, t.size, 7))
    out = unit(out) + 0.12 * unit(shimmer)
    return fade(unit(out * (0.75 + 0.25 * np.sin(2 * np.pi * 0.9 * t))), 0.5, 0.5)


def whoosh(seconds, seed):
    """Something heavy coming down through the air."""
    t = times(seconds)
    x = noise(seed, t.size)
    rise = (t / seconds) ** 2
    out = unit(band(x, 90.0, 420.0)) * (1.0 - rise) + unit(band(x, 420.0, 1700.0)) * rise
    return fade(unit(out * rise), 0.02, 0.01)


def fire(seconds, seed):
    rng = np.random.default_rng(seed)
    size = int(seconds * RATE)
    out = 0.35 * unit(band(noise(seed + 1, size), 90.0, 520.0) * (0.5 + bumps(seed + 2, size, 5)))
    for _ in range(int(seconds * 28)):
        start = rng.integers(0, size - 500)
        out[start:start + 500] += band(rng.standard_normal(500), 1200.0, 7000.0) * np.exp(-np.arange(500) / 60.0) * rng.uniform(0.1, 0.9) ** 2
    return fade(unit(out), 0.3, 0.4)


def collapse(seed, length, weight):
    """A structure comes down: the blow, the masonry, and the ground after."""
    t = times(length)
    rng = np.random.default_rng(seed)
    blow = sweep(t, 150.0 * weight, 30.0, 0.09) * np.exp(-t / (0.3 * weight))
    rubble = concrete(rng, t)
    late = concrete(np.random.default_rng(seed + 1), t)
    late = np.concatenate((np.zeros(int(0.18 * RATE)), late[: -int(0.18 * RATE)]))
    rumble = band(noise(seed + 2, t.size), 28.0, 190.0) * np.exp(-t / (length * 0.32))
    out = 0.9 * blow + unit(rubble) + 0.7 * unit(late) + 0.9 * unit(rumble)
    return fade(unit(np.tanh(2.2 * unit(out))), 0.002, 0.3)


def shot(seed, big=False):
    """Ballistic fire: the crack, the blow and the street throwing it back."""
    length = 1.0 if big else 0.45
    t = times(length)
    crack = band(noise(seed, t.size), 1200.0, 9000.0) * np.exp(-t / 0.007)
    blow = sweep(t, 190.0 if not big else 140.0, 48.0 if not big else 32.0, 0.03) * np.exp(-t / (0.06 if not big else 0.2))
    body = band(noise(seed + 1, t.size), 120.0, 1100.0) * np.exp(-t / (0.04 if not big else 0.13))
    out = np.tanh(3.0 * unit(unit(crack) * 0.8 + blow * 0.9 + unit(body) * 0.7))
    return fade(room(out, 0.7 if not big else 1.2, 0.25, seed + 2, 2600.0), 0.0005, 0.2)


def final_hit(seed):
    """The one blow the card lands on."""
    hit = impact("C-shell", "steel", seed, armour)
    t = times(1.5)
    sub = sweep(t, 90.0, 36.0, 0.1) * np.exp(-t / 0.7)
    out = np.zeros(max(hit.size, sub.size))
    out[: hit.size] += unit(hit)
    out[: sub.size] += 0.8 * sub
    return fade(unit(out)[: int(1.5 * RATE)], 0.0005, 0.25)


# --- the cue sheet -----------------------------------------------------------
# (second, gain in dB, pan from -1 left to 1 right or a (from, to) pair, sound)

def ramp(start, end):
    return lambda x: start + (end - start) * x


CUES = [
    # Shot 1: engine, gravel, a distant mechanical step.
    (0.0, -20, 0.0, lambda: wind(5.6, 11)),
    (0.0, -8, (-0.6, 0.0), lambda: engine(5.0, 34, 58, lambda x: 0.25 + 0.75 * x ** 2, 21) * np.linspace(0.2, 1.0, int(5.0 * RATE))),
    (0.6, -19, (-0.5, 0.1), lambda: gravel(4.4, 70, 31)),
    (1.3, -13, 0.55, lambda: room(step(41), 1.8, 0.65, 42, 900)),
    (3.5, -11, 0.55, lambda: room(step(43), 1.8, 0.65, 44, 900)),
    # Shot 2: a short silence, the cut, metal falling, engine away.
    (5.0, -7, (-0.5, 0.0), lambda: engine(1.6, 55, 86, ramp(0.2, 1.0), 22)),
    (5.0, -17, 0.0, lambda: gravel(1.5, 110, 32)),
    (7.1, -4, 0.0, lambda: blade(0.62, 51)),
    (7.1, -9, 0.0, lambda: clank(52)),
    (7.85, -3, 0.15, lambda: collapse(53, 1.4, 0.7) * 0.6 + np.pad(clank(54), (0, int(0.5 * RATE)))),
    (8.22, -10, 0.2, lambda: clank(55, 0.6)),
    (8.45, -15, 0.25, lambda: clank(56, 0.5)),
    (8.3, -14, -0.3, lambda: room(creak(1.3, 57, 300, 80), 0.8, 0.3, 58)),
    (8.2, -9, (0.0, 0.85), lambda: engine(1.8, 40, 80, ramp(1.0, 0.15), 23) * np.linspace(1.0, 0.08, int(1.8 * RATE))),
    # Shot 3: energy hum, drones, a column's rhythm.
    (10.0, -13, 0.0, lambda: energy(5.0, 61)),
    (10.3, -15, (-0.9, 0.6), lambda: drone(2.6, 196, 62)),
    (12.0, -18, (0.8, -0.7), lambda: drone(2.4, 247, 63)),
    (13.0, -16, (-0.4, 0.9), lambda: drone(2.0, 220, 64)),
] + [
    (10.2 + 0.6 * i, -17 + i, -0.25 if i % 2 else 0.25, lambda i=i: room(step(70 + i, 0.8, False), 1.0, 0.45, 80 + i, 800))
    for i in range(8)
] + [
    # Shot 4: the chain, one impact a step, each distinct.
    (15.0, -17, 0.0, lambda: fire(5.0, 91)),
    (15.45, -5, -0.5, lambda: collapse(92, 1.5, 0.9)),
    (16.05, -12, (-0.4, 0.1), lambda: whoosh(0.65, 93)),
    (16.7, -4, 0.1, lambda: collapse(94, 1.2, 0.6) * 0.5 + np.pad(clank(95), (0, int(0.3 * RATE)))),
    (17.2, -12, 0.35, lambda: creak(0.8, 96, 700, 180)),
    (17.95, -6, 0.35, lambda: shot(97, True) * 0.5),
    (18.15, -13, 0.45, lambda: creak(0.7, 98, 420, 90)),
    (18.8, -1, 0.3, lambda: collapse(99, 2.2, 1.3)),
    (19.0, -18, (0.9, -0.9), lambda: drone(1.2, 262, 100)),
    # Shot 5: ballistic fire, drones, barriers.
    (20.0, -18, 0.0, lambda: wind(5.0, 101)),
] + [
    (at, gain, pan, lambda k=k: shot(110 + k))
    for k, (at, gain, pan) in enumerate((
        (20.25, -8, -0.6), (20.38, -9, -0.6), (20.51, -8, -0.55), (21.3, -10, 0.6), (21.43, -11, 0.6),
        (22.55, -9, -0.3), (22.68, -10, -0.3), (22.81, -9, -0.25), (24.0, -12, 0.7), (24.13, -13, 0.7)))
] + [
    (21.9, -4, 0.25, lambda: shot(130, True)),
    (23.45, -3, -0.2, lambda: shot(131, True)),
    (20.9, -11, -0.45, lambda: clank(132)),
    (22.2, -7, 0.4, lambda: clank(133, 1.1)),
    (23.75, -8, -0.55, lambda: clank(134)),
    (20.6, -15, (-0.9, 0.8), lambda: drone(2.3, 233, 135)),
    (22.7, -17, (0.9, -0.6), lambda: drone(2.0, 294, 136)),
    # Shot 6: the garrison out of the smoke, silence, a single hit, the card.
    (25.0, -22, 0.0, lambda: wind(3.0, 140)),
    (25.15, -6, -0.1, lambda: room(step(141, 1.1), 1.0, 0.3, 142)),
    (26.1, -4, 0.1, lambda: room(step(143, 1.2), 1.0, 0.3, 144)),
    (26.95, -14, -0.35, lambda: clank(145, 0.35)),
    (27.15, -14, 0.35, lambda: clank(146, 0.35)),
    (27.35, -12, 0.0, lambda: creak(0.45, 147, 900, 500)),
    (28.5, 0, 0.0, lambda: final_hit(150)),
]

# Where nothing but what is named may sound: (from, to, what survives).
SILENCES = [(6.6, 7.1), (27.9, 28.5)]


# --- the mix -----------------------------------------------------------------

def place(mix, at, gain, pan, signal):
    start = int(round(at * RATE))
    size = min(signal.size, mix.shape[0] - start)
    if size <= 0:
        return
    where = np.linspace(pan[0], pan[1], size) if isinstance(pan, tuple) else np.full(size, pan)
    angle = (where + 1.0) * np.pi / 4.0
    level = 10 ** (gain / 20.0)
    mix[start:start + size, 0] += signal[:size] * np.cos(angle) * level
    mix[start:start + size, 1] += signal[:size] * np.sin(angle) * level


def silence(mix):
    for start, end in SILENCES:
        a, b, edge = int(start * RATE), int(end * RATE), int(0.06 * RATE)
        gate = np.ones(mix.shape[0])
        gate[a:b] = 0.0
        gate[a - edge:a] = np.linspace(1.0, 0.0, edge)
        mix *= gate[:, None]


def effects():
    mix = np.zeros((int(LENGTH * RATE), 2))
    # What starts after a silence is laid after the gate, so the gate cuts
    # only the tails that run into it.
    after = [cue for cue in CUES if any(abs(cue[0] - end) < 1e-6 for _, end in SILENCES)]
    for at, gain, pan, sound in CUES:
        if (at, gain, pan, sound) not in after:
            place(mix, at, gain, pan, sound())
    silence(mix)
    for at, gain, pan, sound in after:
        place(mix, at, gain, pan, sound())
    return mix


def pulse():
    """The music: a low note held and a drum at 100 beats a minute, composed here."""
    mix = np.zeros((int(LENGTH * RATE), 2))
    beat = 0.6
    t = times(0.5)
    drum = unit(sweep(t, 120.0, 45.0, 0.03) * np.exp(-t / 0.12) + 0.15 * band(noise(200, t.size), 200.0, 900.0) * np.exp(-t / 0.03))
    for i in range(int(27.6 / beat)):
        accent = i % 4 == 0
        # It drops away in the settings' quiet and drives in the city.
        gain = (-17 if accent else -23) + (3 if i * beat >= 15.0 else 0) - (6 if 10.0 <= i * beat < 15.0 else 0)
        place(mix, i * beat, gain, 0.0, drum)
    for start, end, root in ((0.0, 10.0, 36.7), (10.0, 20.0, 34.6), (20.0, 27.9, 36.7)):
        t = times(end - start)
        note = sum(np.sin(2 * np.pi * root * r * t) / r for r in (1.0, 2.003, 3.0, 4.01))
        place(mix, start, -24, 0.0, fade(unit(note), 1.2, 0.6))
    silence(mix)
    return mix


def limit(mix):
    """Lowers what passes the ceiling, a few milliseconds before and after it."""
    peaks = np.max(np.abs(mix), axis=1)
    gain = np.minimum(1.0, CEILING / np.maximum(peaks, 1e-9))
    span = int(0.006 * RATE)
    gain = uniform_filter1d(minimum_filter1d(gain, 2 * span + 1), span)
    return mix * gain[:, None]


def sounding_rms(mix):
    block = int(0.4 * RATE)
    blocks = mix[: mix.shape[0] // block * block].reshape(-1, block, 2)
    rms = np.sqrt(np.mean(blocks ** 2, axis=(1, 2)))
    return float(np.sqrt(np.mean(rms[rms > 10 ** (-45 / 20)] ** 2)))


def write(path, mix):
    wavfile.write(path, RATE, np.round(np.clip(mix, -1.0, 1.0) * 32767.0).astype(np.int16))


def db(value):
    return 20 * np.log10(max(value, 1e-9))


def check(name, mix):
    print(f"{name:14s} {mix.shape[0] / RATE:5.2f}s  peak {db(np.abs(mix).max()):6.2f} dBFS  "
          f"sounding {db(sounding_rms(mix)):6.2f} dBFS  "
          + "  ".join(f"silence {a}-{b}: {db(np.abs(mix[int((a + 0.01) * RATE):int((b - 0.01) * RATE)]).max()):.0f} dB"
                     for a, b in SILENCES))


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    dry, music = effects(), pulse()
    # One gain for both masters, so they differ only by the music.
    gain = 10 ** (TARGET_LUFS_RMS / 20.0) / sounding_rms(dry)
    masters = {"mix": limit((dry + music) * gain), "mix-no-music": limit(dry * gain), "pulse": limit(music * gain)}
    for name, mix in masters.items():
        write(folder / f"{name}.wav", mix)
        check(name, mix)
    for i in range(6):
        write(folder / f"shot-{i + 1}.wav", masters["mix"][int(i * SHOT * RATE):int((i + 1) * SHOT * RATE)])


if __name__ == "__main__":
    main()
