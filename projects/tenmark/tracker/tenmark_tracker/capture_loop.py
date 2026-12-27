"""The capture loop shared by the live view and the calibration program."""

from __future__ import annotations

import time
from dataclasses import dataclass, field

from tenmark_tracker.camera import is_repeat
from tenmark_tracker.live import LiveProcessor
from tenmark_tracker.session import Frame

FIRST_FRAME_TIMEOUT_S = 10.0


@dataclass
class RunResult:
    frames: list[Frame] = field(default_factory=list)
    repeats: int = 0
    failed_reads: int = 0
    stopped_by_user: bool = False


def run(
    capture,
    processor: LiveProcessor,
    seconds: float | None = None,
    on_frame=None,
    show=None,
    first_frame_timeout_s: float = FIRST_FRAME_TIMEOUT_S,
    clock=time.perf_counter,
    until=None,
) -> RunResult:
    """Read, track and hand on frames until the time limit or the user stops.

    on_frame(frame, picture) receives each new frame (to record it); show(frame,
    picture) draws it and returns False when the user stops; until() is asked
    after each frame and stops the loop when it returns True. Repeated frames
    are skipped. The time limit counts from the first frame.
    """
    result = RunResult()
    start = clock()
    first_arrival = None
    previous = None
    while True:
        ok, picture = capture.read()
        now = clock()
        if not ok:
            result.failed_reads += 1
        elif is_repeat(previous, picture):
            result.repeats += 1
        else:
            previous = picture
            if first_arrival is None:
                first_arrival = now
            frame = processor.process(picture, now)
            result.frames.append(frame)
            if on_frame is not None:
                on_frame(frame, picture)
            if show is not None and not show(frame, picture):
                result.stopped_by_user = True
                break
            if until is not None and until():
                break
        if first_arrival is None:
            if now - start > first_frame_timeout_s:
                break
        elif seconds is not None and now - first_arrival >= seconds:
            break
    return result
