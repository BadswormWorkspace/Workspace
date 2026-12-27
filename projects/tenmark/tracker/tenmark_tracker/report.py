"""Plain-text reports printed at the end of a live run or a replay."""

from __future__ import annotations

from collections import Counter

import numpy as np

from tenmark_tracker.raises import (
    MIN_ABSENT_S,
    MIN_TRACKED_FRAMES,
    MISSED_WAIT_S,
    MissedEntry,
    RaiseDelay,
    count_brief_detections,
    find_missed_entries,
    find_raises,
    summarize_raises,
)
from tenmark_tracker.session import Frame
from tenmark_tracker.timing import summarize_intervals


def _share(count: int, total: int) -> str:
    return f"{count} ({100 * count / total:.1f}%)"


def describe_session(frames: list[Frame]) -> list[str]:
    if not frames:
        return ["Session: no frames"]
    total = len(frames)
    lines = [f"Session: {total} frames over {frames[-1].t - frames[0].t:.2f} s"]
    if total >= 2:
        stats = summarize_intervals([f.t for f in frames])
        lines.append(
            f"Frames: {stats.fps:.2f} fps; interval p50 {stats.p50_ms:.1f} ms, "
            f"p95 {stats.p95_ms:.1f}, max {stats.max_ms:.1f}"
        )
    proc = np.array([f.proc_ms for f in frames])
    lines.append(
        f"Tracker: processing p50 {np.percentile(proc, 50):.1f} ms, "
        f"p95 {np.percentile(proc, 95):.1f}, max {proc.max():.1f}"
    )
    counts = Counter(min(len(f.hands), 2) for f in frames)
    lines.append(
        f"Frames with no hand {_share(counts[0], total)}, one hand {_share(counts[1], total)}, "
        f"two hands {_share(counts[2], total)}"
    )
    sides = Counter(side for f in frames for side in {h.handedness for h in f.hands})
    lines.append(
        "Hands: " + ", ".join(f"{side} in {_share(sides[side], total)}" for side in ("Right", "Left"))
    )
    lines.append(
        f"Brief detections (a hand in fewer than {MIN_TRACKED_FRAMES} frames in a row): "
        f"{count_brief_detections(frames)}"
    )
    return lines


def describe_raises(raises: list[RaiseDelay]) -> list[str]:
    if not raises:
        return [f"Raises: none (a raise needs {MIN_ABSENT_S:g} s without hands first)"]
    lines = []
    for r in raises:
        if r.motion_seen:
            lines.append(
                f"Raise {r.number}: entry frame {r.entry_frame}, landmarks in frame "
                f"{r.tracked_frame} ({r.frames_before} frames later): {r.delay_ms:.0f} ms"
            )
        else:
            lines.append(f"Raise {r.number}: no clear motion in the entry band; not measured")
    s = summarize_raises(raises)
    summary = (
        f"Raises: {s.raises}, measured {s.measured}, found in their first frame "
        f"{s.found_in_first_frame}"
    )
    if s.measured:
        summary += f"; delay p50 {s.p50_ms:.0f} ms, p95 {s.p95_ms:.0f}, max {s.max_ms:.0f} ms"
    lines.append(summary)
    return lines


def describe_missed_entries(missed: list[MissedEntry]) -> list[str]:
    line = f"Entries with no hand found (band motion, no hand within {MISSED_WAIT_S:g} s): {len(missed)}"
    if missed:
        line += ", at " + ", ".join(f"{m.t:.1f} s" for m in missed)
    return [line]


def describe_recording(frames: list[Frame]) -> list[str]:
    """The full report printed after a live session or a replay."""
    return describe_session(frames) + describe_raises(find_raises(frames)) + describe_missed_entries(find_missed_entries(frames))
