"""Makes three more versions of the tank's shot, shell blast and tracks, to
choose by listening (#347, #348): D, E and F, after the A, B and C before them.

Where each source comes from and under what licence is in
docs/scrap-arena/tank-sound-sources.md, which arrives with #455: until that is
merged, it is on its branch only.

    D  a 105 mm howitzer: its crack, its thump, and a cannon's tail in a forest
    E  a 155 mm howitzer with distant blasts behind it
    F  only CC0 recordings, so this version may be published

A shot is built in three layers, a crack, a thump and a tail in the open, and is
shorter than the 1.5 s between two. In D each layer is a recording of its own.
In E the crack and the thump are two parts of one shot of the howitzer, and in F
the crack and the tail are two parts of one cannon shot. Every shot and blast is as
loud for the ear as every other, so that no version wins by being louder.

Run from projects/scrap-arena/, ffmpeg on the path, with the folder of the
sources and the folder to write into. Both are outside every worktree, and what
is written never goes into Git:

    python audio/build_tank_def.py <folder of the sources> <folder of the versions>
"""
import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile

from build_fuses import level
from build_impacts import RATE, band, unit
from cut_library import EAR_DB, decode

SHOT_SECONDS = 1.4
BLAST_SECONDS = 2.0
TRACKS_SECONDS = 6.0
TRACKS_DB = -22.0
BLEND = 0.4
FADE = 0.3

HOWITZER = "Howitzer,M101,%s.wav"
CRACK = "C3,105 mm,Distant,Right Side,Shot,Explode,Crack,Sweetener"
HEAVY = "C3,105 mm,Medium Distant,Right Side,Shot,Firm,Heavy,EQ Version,Soft Attack"
POUND = "C1,105 mm,Distant,Right Side,Shot,Pound,Thick"


class Sources:
    """A recording by the end of its name, wherever it lies under the folder."""

    def __init__(self, root):
        self.root = root

    def __call__(self, name):
        found = [p for p in self.root.rglob("*") if p.is_file() and p.name.startswith(name)]
        if len(found) != 1:
            raise SystemExit(f"{len(found)} files for {name!r}")
        return decode(found[0].parent, {"archive": found[0].name, "path": None})


def blows(signal, gap=0.7):
    """Where, in seconds, a blow begins: a sharp rise out of something quieter."""
    hop = RATE // 200
    envelope = np.array([np.abs(signal[i:i + hop]).max() for i in range(0, len(signal) - hop, hop)])
    top, found = envelope.max(), []
    for i in range(len(envelope)):
        quiet = envelope[max(i - 40, 0):i].mean() if i else 0.0
        at = i * hop / RATE
        if envelope[i] > 0.22 * top and envelope[i] > 3 * quiet and (not found or at - found[-1] > gap):
            found.append(at)
    # A file that starts inside its blow has no quiet before it.
    return found or [np.argmax(envelope > 0.18 * top) * hop / RATE]


def struck(signal, length, number=0):
    """A stretch of a recording from the start of its blow of that number."""
    found = blows(signal)
    at = int(found[number % len(found)] * RATE)
    part = signal[max(at - int(0.004 * RATE), 0):][:int(length * RATE)].copy()
    return np.pad(part, (0, int(length * RATE) - part.size))


def later(signal, delay):
    return np.concatenate((np.zeros(int(delay * RATE)), signal))[:signal.size]


def shaped(signal, hold, decay):
    """The blow as it is, then a tail that grows darker and dies."""
    t = np.arange(signal.size) / RATE
    dark = np.clip((t - hold) / 0.5, 0, 1)
    x = signal * (1 - dark) + band(signal, None, 700.0) * dark
    return x * np.exp(-np.maximum(t - hold, 0) / decay)


def finished(x):
    """Faded at both ends, and as loud for the ear as every other take: a take
    whose crack stands far above the rest has its peak rounded off."""
    rise, fade = int(0.001 * RATE), int(FADE * RATE)
    x[:rise] *= np.linspace(0, 1, rise)
    x[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade)) ** 2
    return level(x, EAR_DB)


def shot(crack, thump, tail, tail_level=0.35):
    """A crack above, a thump below and, a moment later, the open air."""
    return finished(shaped(
        unit(band(crack, 250.0, None)) + 0.5 * unit(band(crack, 1500.0, None)) + 0.6 * unit(band(thump, None, 220.0))
        + 0.45 * unit(crack) + tail_level * unit(later(tail, 0.06)), 0.12, 0.38))


def blast(blow, second, second_level, delay, hold=0.25, decay=0.6):
    return finished(shaped(unit(blow) + second_level * unit(later(second, delay)), hold, decay))


def looped(signal, start):
    """A stretch whose end blends into what came before its start."""
    begin, blend = round(start * RATE), round(BLEND * RATE)
    piece = signal[begin:begin + round(TRACKS_SECONDS * RATE)].copy()
    turn = np.linspace(0, np.pi / 2, blend)
    piece[-blend:] = piece[-blend:] * np.cos(turn) + signal[begin - blend:begin] * np.sin(turn)
    return piece


def steadiest(signal):
    """Where the recording runs most evenly, among its louder stretches: a loop
    must not come and go."""
    step = RATE // 10
    rms = np.array([np.sqrt(np.mean(signal[i:i + step] ** 2)) for i in range(0, len(signal) - step, step)])
    span = int(TRACKS_SECONDS * 10)
    starts = range(int(BLEND * 10) + 1, len(rms) - span)
    loud = [s for s in starts if rms[s:s + span].mean() >= np.percentile(rms, 60)] or list(starts)
    return min(loud, key=lambda s: rms[s:s + span].std() / rms[s:s + span].mean()) / 10


def tracks(signal):
    """The links and their clatter: the engine under them is taken out."""
    high = band(signal, 500.0, None)
    x = looped(high, steadiest(high))
    return level(x, TRACKS_DB)


def save(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    wavfile.write(path, RATE, np.round(np.clip(x, -1, 1) * 32767).astype(np.int16))
    print(f"{path.as_posix()}  {len(x) / RATE:.1f} s")


def main():
    take, out = Sources(Path(sys.argv[1])), Path(sys.argv[2])
    length = SHOT_SECONDS
    forest = take("warfare_t1b_cannon_firing_forest_distant")
    for number in range(3):
        crack = struck(take(HOWITZER % (CRACK if number != 1 else HEAVY)), length, number)
        thump = struck(take(HOWITZER % POUND), length, number)
        save(out / "d" / f"shot_{number + 1}.wav", shot(crack, thump, struck(forest, length, number * 2)))  # every other blow is an echo

    big = take("Haubits FH77 Howitzer - FIRING")
    behind = [take(f"Distant Blast {n}") for n in ("05", "17", "26")]
    for number in range(3):
        gun = struck(big, length, number)
        save(out / "e" / f"shot_{number + 1}.wav", shot(gun, gun, struck(behind[number], length), 0.4))

    cannon, boom = take("187767__"), take("853281__")
    for number in range(3):
        # The file's third blow is far weaker: the first two, and two booms.
        gun = struck(cannon, length, number % 2)
        save(out / "f" / f"shot_{number + 1}.wav", shot(gun, struck(boom, length, (number + 1) // 2), later(gun, 0.05), 0.2))

    length = BLAST_SECONDS
    outdoors = struck(take("Bluezone_BC0271_explosion_outdoors_large"), length)
    falling = struck(take("Bluezone_BC0271_debris_falling_rock_dust"), length)
    slower = np.interp(np.arange(outdoors.size) * 0.8, np.arange(outdoors.size), outdoors)
    save(out / "d" / "blast_1.wav", blast(outdoors, falling, 0.4, 0.15))
    save(out / "d" / "blast_2.wav", blast(slower, falling, 0.4, 0.2))

    far = struck(behind[0], length)
    pairs = (("Bluezone_BC0277_explosion_mortar", "explosion_large_08"),
             ("Bluezone_BC0277_explosion_urban", "explosion_large_no_tail"))
    for number, (crack, body) in enumerate(pairs, 1):
        x = unit(struck(take(crack), length)) + 0.8 * unit(struck(take(body), length))
        save(out / "e" / f"blast_{number}.wav", blast(x, far, 0.35, 0.08))

    woods, debris = take("530163__"), take("560510__")
    for number in range(2):
        save(out / "f" / f"blast_{number + 1}.wav",
             blast(struck(woods, length, number * 2), struck(debris, length, number * 2), 0.6, 0.03))

    for version, name in (("d", "Comet_Tank_t5"), ("e", "M10, Tank, t5"), ("f", "329800__")):
        save(out / version / "tracks.wav", tracks(take(name)))


if __name__ == "__main__":
    main()
