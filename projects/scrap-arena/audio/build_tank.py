"""Makes the tank's shot and shell blast (#347) in three versions, to choose by playing.

The owner's points (direction.md, 2027-01-01): the shot is in the open, dry
and heavy, with a short tail that fades into the distance and does not pile up;
the blast sounds of the same weapon and is immediate. A shot is shorter than
the heavy cannon's 1.5 s between two.

    A  a real tank's shots as recorded; a library's explosion
    B  the same shots with more body; library explosions behind the first
       crack of a real shot, and their debris
    C  one gun of the libraries, Stormwave's Light Naval Cannon Blast

The real shots are a Leopard 2's 120 mm gun, from a public domain video of the
U.S. Army. A first A, computed from sines and noise, and a first B, cut from
artillery recordings with their tails darkened, were rejected by the owner on
2027-01-01: neither sounded real. Every take is as loud for the ear as the
others, so that no version wins by being louder.

The owner chose B's shot, then asked for an adjustment and chose, by listening
on 2027-01-02, more body: the low end raised further, with its harmonics, which
small speakers can play. Its three takes are as loud for the ear as each other;
the second was about 2.7 dB under the first.

The shots alone need only the video, and no library:

    python audio/build_tank.py --shots <folder of the video> audio

Run from projects/scrap-arena/, ffmpeg on the path, with the folder of the
libraries and the folder that holds the video as dvids_525613.* (README.md):

    python audio/build_tank.py <folder of the libraries> <folder of the video> game/data/audio

Then open the project in Godot once to import the files.
"""
import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly

from build_impacts import RATE, band, loudest, unit
from cut_library import EAR_DB, PEAK, decode

# C's lengths, and those of the takes of A and B, in seconds.
SHOT_SECONDS = 1.3
BLAST_SECONDS = 1.6
RECORDED_SHOT_SECONDS = 1.4
RECORDED_BLAST_SECONDS = 2.0
# Above this a take's peaks are rounded, so that it is as loud as asked.
KNEE = 0.6
# The video, and about where in it each shot is, in seconds.
VIDEO = "dvids_525613"
SHOTS_AT = (85.21, 91.61, 100.64)
EXPLOSIONS = "Audiohero - Game Audio Collection/explosionzone.zip"
EXPLOSION = "Explosions Zone/%s.wav"
# Two explosions that are loudest at once, and one with its debris.
BOOMS = ("ExplosionHugeFast SDT025201", "ExplosionHugeClos SDT025501", "ExplosionDebris HI024301")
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


def limited(x):
    """The peaks above KNEE bent towards PEAK, not cut off."""
    over = np.abs(x) > KNEE
    y = x.copy()
    y[over] = np.sign(x[over]) * (KNEE + (PEAK - KNEE) * np.tanh((np.abs(x[over]) - KNEE) / (PEAK - KNEE)))
    return y


def body(take):
    """More low end, and its harmonics."""
    x = unit(take)
    harmonics = band(np.tanh(6.0 * band(x, 40.0, 140.0)), 120.0, 420.0)
    return x + 1.8 * band(x, 40.0, 180.0) + 0.7 * harmonics


def full(x):
    """Faded as finished() does, and as loud for the ear as asked even where
    the peaks alone would not let it be."""
    x = x.copy()
    rise = int(0.001 * RATE)
    x[:rise] *= np.linspace(0, 1, rise)
    fade = int(FADE * RATE)
    x[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade)) ** 2
    low, high = 0.01, 40.0
    for _ in range(40):
        gain = (low + high) / 2
        if loudest(limited(x * gain)) < 10 ** (EAR_DB / 20):
            low = gain
        else:
            high = gain
    return limited(x * low)


def recorded_shots(videos):
    """The real shots as the video has them, one take each."""
    source = next(videos.glob(VIDEO + ".*"))
    video = decode(videos, {"archive": source.name, "path": None})
    return [struck(video, RECORDED_SHOT_SECONDS, at - 0.1, 1.7) for at in SHOTS_AT]


def save_shots(shots, audio):
    for number, take in enumerate(shots, 1):
        save(audio / "tank/a" / f"shot_{number}.wav", finished(take.copy()))
        save(audio / "tank/b" / f"shot_{number}.wav", full(body(take)))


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


def struck(signal, length, at=0.0, among=None):
    """A stretch of a recording from where its blow begins, looked for from at
    and over among seconds (to the end when None)."""
    part = signal[int(at * RATE):][:None if among is None else int(among * RATE)]
    onset = int(at * RATE) + int(np.argmax(np.abs(part) > 0.18 * np.abs(part).max()))
    x = signal[max(onset - int(0.003 * RATE), 0):][:int(length * RATE)].copy()
    return np.pad(x, (0, int(length * RATE) - x.size))


def explosion(signal, shot, blown):
    """A library's explosion with the first crack of a real shot in front of it
    and, a moment later, the debris of another."""
    crack = shot[:blown.size]
    crack = np.pad(crack, (0, blown.size - crack.size)) * np.exp(-seconds(RECORDED_BLAST_SECONDS) / 0.06)
    late = np.concatenate((np.zeros(int(0.12 * RATE)), signal))[:blown.size]
    return unit(blown) + 0.8 * unit(band(crack, 700.0, None)) + 0.35 * unit(band(late, 500.0, None))


def save(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    wavfile.write(path, RATE, np.round(x * 32767).astype(np.int16))
    print(f"{path.as_posix()}  {len(x) / RATE:.1f} s")


def main():
    if sys.argv[1] == "--shots":
        save_shots(recorded_shots(Path(sys.argv[2])), Path(sys.argv[3]))
        return
    libraries, videos, audio = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
    shots = recorded_shots(videos)
    save_shots(shots, audio)

    # Cut from libraries that may not be published: into library/, which Git ignores.
    boom = lambda name: decode(libraries, {"archive": EXPLOSIONS, "path": EXPLOSION % name})[:int(8 * RATE)]
    fast, close, falling = (struck(boom(name), RECORDED_BLAST_SECONDS) for name in BOOMS)
    # Played 5/4 slower, the same explosion makes A's second take.
    slower = struck(resample_poly(boom(BOOMS[0]), 5, 4), RECORDED_BLAST_SECONDS)
    for number, take in enumerate((fast, slower), 1):
        save(audio / "library" / f"tank_a_blast_{number}.wav", finished(take.copy()))
    for number, take in enumerate((fast, close), 1):
        save(audio / "library" / f"tank_b_blast_{number}.wav", finished(explosion(falling, shots[0], take)))

    gun = lambda n: decode(libraries, {"archive": ARCHIVE, "path": STORMWAVE % n})
    for number, take in enumerate(SHOT_TAKES, 1):
        save(audio / "library" / f"tank_c_shot_{number}.wav", finished(dried(gun(take), SHOT_SECONDS, 0.10, 0.30)))
    for number, take in enumerate(BLAST_TAKES, 1):
        save(audio / "library" / f"tank_c_blast_{number}.wav", slowed(gun(take), 377 + number))


if __name__ == "__main__":
    main()
