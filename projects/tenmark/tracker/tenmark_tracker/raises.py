"""Delay from a raised hand entering the view to its first tracked landmarks.

A hand counts as present only when it is tracked for at least
MIN_TRACKED_FRAMES frames in a row; shorter detections are counted as brief
detections (often false ones) and otherwise treated as no hand. A raise is the
first frame of a present hand after at least MIN_ABSENT_S without one. Its
entry frame is the start of the burst of motion in the entry band
(tenmark_tracker.motion) that leads up to it: walking back through the
hand-free frames while the band's motion stays above MOTION_NOISE, for at most
LOOKBACK_S. The burst counts only if it peaks above MOTION_PEAK. The delay runs
from the entry frame's arrival to the end of the tracker's work on the first
frame with landmarks.

The arm or body can move the band before the hand itself appears, so the entry
can be early and the delay overstated, never understated, by the band. The
resolution is one camera frame. A raise without such a burst is listed but
left out of the summary.

A missed entry is the opposite case: a burst that peaks above MOTION_PEAK with
no present hand from MIN_ABSENT_S before it until MISSED_WAIT_S after it. The
hand came in, or something else moved the band, and the tracker found nothing.
"""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from tenmark_tracker.session import Frame

MIN_ABSENT_S = 0.5
MIN_TRACKED_FRAMES = 3
# Measured on the owner's PC: still frames give up to 0.002; a hand entering
# gives bursts of 2 to 4 frames peaking around 0.02 to 0.04 at 30 fps.
MOTION_NOISE = 0.003
MOTION_PEAK = 0.01
LOOKBACK_S = 1.0
MISSED_WAIT_S = 1.0
_EPSILON_S = 1e-9


@dataclass(frozen=True)
class RaiseDelay:
    number: int
    entry_frame: int
    tracked_frame: int
    frames_before: int
    delay_ms: float
    motion_seen: bool


@dataclass(frozen=True)
class MissedEntry:
    entry_frame: int
    t: float
    peak: float
    last_t: float | None = None  # the burst's last frame


@dataclass(frozen=True)
class RaiseSummary:
    raises: int
    measured: int
    found_in_first_frame: int
    p50_ms: float | None
    p95_ms: float | None
    max_ms: float | None


def _hand_runs(frames: list[Frame]) -> list[tuple[int, int]]:
    """(start, end) index pairs of consecutive frames with at least one hand."""
    runs, start = [], None
    for i, frame in enumerate(frames):
        if frame.hands and start is None:
            start = i
        elif not frame.hands and start is not None:
            runs.append((start, i))
            start = None
    if start is not None:
        runs.append((start, len(frames)))
    return runs


def count_brief_detections(frames: list[Frame], min_tracked_frames: int = MIN_TRACKED_FRAMES) -> int:
    return sum(1 for start, end in _hand_runs(frames) if end - start < min_tracked_frames)


def _present(frames: list[Frame], min_tracked_frames: int) -> list[bool]:
    present = [False] * len(frames)
    for start, end in _hand_runs(frames):
        if end - start >= min_tracked_frames:
            present[start:end] = [True] * (end - start)
    return present


def find_raises(
    frames: list[Frame],
    min_absent_s: float = MIN_ABSENT_S,
    motion_noise: float = MOTION_NOISE,
    motion_peak: float = MOTION_PEAK,
    lookback_s: float = LOOKBACK_S,
    min_tracked_frames: int = MIN_TRACKED_FRAMES,
) -> list[RaiseDelay]:
    present = _present(frames, min_tracked_frames)
    raises: list[RaiseDelay] = []
    absent_since: float | None = None
    for k, frame in enumerate(frames):
        if not present[k]:
            if absent_since is None:
                absent_since = frame.t
            continue
        if absent_since is not None and frame.t - absent_since >= min_absent_s - _EPSILON_S:
            entry = k
            i = k - 1
            while (
                i >= 0
                and not present[i]
                and frames[i].edge_motion > motion_noise
                and frame.t - frames[i].t <= lookback_s + _EPSILON_S
            ):
                entry = i
                i -= 1
            ready = frame.t + frame.proc_ms / 1000
            raises.append(
                RaiseDelay(
                    number=len(raises) + 1,
                    entry_frame=frames[entry].index,
                    tracked_frame=frame.index,
                    frames_before=k - entry,
                    delay_ms=(ready - frames[entry].t) * 1000,
                    motion_seen=max(f.edge_motion for f in frames[entry:k + 1]) > motion_peak,
                )
            )
        absent_since = None
    return raises


def find_missed_entries(
    frames: list[Frame],
    min_absent_s: float = MIN_ABSENT_S,
    wait_s: float = MISSED_WAIT_S,
    motion_noise: float = MOTION_NOISE,
    motion_peak: float = MOTION_PEAK,
    min_tracked_frames: int = MIN_TRACKED_FRAMES,
) -> list[MissedEntry]:
    present = _present(frames, min_tracked_frames)
    missed: list[MissedEntry] = []
    start = 0
    while start < len(frames):
        if frames[start].edge_motion <= motion_noise:
            start += 1
            continue
        end = start
        while end < len(frames) and frames[end].edge_motion > motion_noise:
            end += 1
        peak = max(f.edge_motion for f in frames[start:end])
        first_t = frames[start].t - min_absent_s - _EPSILON_S
        last_t = frames[end - 1].t + wait_s + _EPSILON_S
        hand_near = any(present[i] for i, f in enumerate(frames) if first_t <= f.t <= last_t)
        if peak > motion_peak and not hand_near:
            missed.append(
                MissedEntry(entry_frame=frames[start].index, t=frames[start].t, peak=peak, last_t=frames[end - 1].t)
            )
        start = end
    return missed


def summarize_raises(raises: list[RaiseDelay]) -> RaiseSummary:
    measured = [r for r in raises if r.motion_seen]
    delays = np.array([r.delay_ms for r in measured])
    return RaiseSummary(
        raises=len(raises),
        measured=len(measured),
        found_in_first_frame=sum(1 for r in measured if r.frames_before == 0),
        p50_ms=float(np.percentile(delays, 50)) if len(delays) else None,
        p95_ms=float(np.percentile(delays, 95)) if len(delays) else None,
        max_ms=float(delays.max()) if len(delays) else None,
    )
