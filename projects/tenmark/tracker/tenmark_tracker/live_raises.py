"""Raises judged live, frame by frame, the same way as the offline analysis.

RaiseWatcher keeps the last WINDOW_S of frames and runs find_raises and
find_missed_entries (tenmark_tracker.raises) over them on every update, then
reports each raise or missed entry once. Handedness is ignored: in stage 1
the first frames of a raise were sometimes labelled with the other hand.

A raise is "found" when it has a band entry and the lowest landmark of its
first frame with landmarks is at y >= EDGE_Y (the hand was found while
crossing the bottom edge), "late" when that point is higher, and "no_entry"
when the band saw no entry, so its delay cannot be measured. Each event is judged once, on the update where it becomes known, while the
window still holds everything it depends on; judged later, a window that cuts
a hand down to fewer than MIN_TRACKED_FRAMES frames would turn it into no
hand. A raise is known on the frame that makes its hand present
(MIN_TRACKED_FRAMES - 1 frames after its first frame with landmarks). A
missed entry is known once MISSED_WAIT_S has passed after its burst, plus the
frames a hand found at the end of the wait needs to count as present. So the
live result equals the offline one, for bursts up to about 2 s long; a longer
burst is cut by the window and reported with a later entry frame.
"""

from __future__ import annotations

from collections import deque
from dataclasses import dataclass

from tenmark_tracker.raises import (
    MIN_TRACKED_FRAMES,
    MISSED_WAIT_S,
    find_missed_entries,
    find_raises,
)
from tenmark_tracker.session import Frame

EDGE_Y = 0.95
WINDOW_S = 4.0
_EPSILON_S = 1e-9


@dataclass(frozen=True)
class RaiseEvent:
    kind: str
    frame: int
    t: float
    delay_ms: float | None
    lowest_y: float | None


def lowest_point(frame: Frame) -> float | None:
    if not frame.hands:
        return None
    return max(float(hand.landmarks[:, 1].max()) for hand in frame.hands)


class RaiseWatcher:
    def __init__(self) -> None:
        self._frames: deque[Frame] = deque()
        self._raises: set[int] = set()
        self._missed: set[float] = set()

    def update(self, frame: Frame) -> list[RaiseEvent]:
        self._frames.append(frame)
        while frame.t - self._frames[0].t > WINDOW_S:
            self._frames.popleft()
        frames = list(self._frames)
        by_index = {f.index: f for f in frames}
        events = []
        just_present = frames[-MIN_TRACKED_FRAMES].index if len(frames) >= MIN_TRACKED_FRAMES else None
        for found in find_raises(frames):
            if found.tracked_frame != just_present or found.tracked_frame in self._raises:
                continue
            self._raises.add(found.tracked_frame)
            tracked = by_index[found.tracked_frame]
            lowest = lowest_point(tracked)
            if not found.motion_seen:
                kind = "no_entry"
            elif lowest >= EDGE_Y:
                kind = "found"
            else:
                kind = "late"
            events.append(RaiseEvent(kind, tracked.index, tracked.t, found.delay_ms, lowest))
        for missed in find_missed_entries(frames):
            if missed.last_t in self._missed or not self._just_settled(frames, missed.last_t + MISSED_WAIT_S):
                continue
            self._missed.add(missed.last_t)
            events.append(RaiseEvent("missed", missed.entry_frame, missed.t, None, None))
        return events

    @staticmethod
    def _just_settled(frames: list[Frame], limit_t: float) -> bool:
        """True on the update where every frame up to limit_t became known to have a present hand or not."""
        after = sum(1 for f in frames if f.t > limit_t + _EPSILON_S)
        return after == MIN_TRACKED_FRAMES - 1
