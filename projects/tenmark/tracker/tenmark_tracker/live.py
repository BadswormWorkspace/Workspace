"""Live processing of camera frames into session frames."""

from __future__ import annotations

import time

import numpy as np

from tenmark_tracker.motion import EdgeMotion
from tenmark_tracker.session import Frame


class LiveProcessor:
    """Runs the hand tracker on each new camera frame.

    arrival is the time (time.perf_counter) the frame reached the program; the
    session's t counts from the first frame. The tracker gets the unmirrored
    frame; only the preview is mirrored.
    """

    def __init__(self, tracker, clock=time.perf_counter, edge_motion: EdgeMotion | None = None) -> None:
        self._tracker = tracker
        self._clock = clock
        self._edge_motion = edge_motion or EdgeMotion()
        self._start: float | None = None
        self._last_timestamp_ms = -1
        self._index = 0

    def process(self, frame_bgr: np.ndarray, arrival: float) -> Frame:
        if self._start is None:
            self._start = arrival
        t = arrival - self._start
        # MediaPipe's video mode needs strictly increasing timestamps.
        timestamp_ms = max(int(round(t * 1000)), self._last_timestamp_ms + 1)
        self._last_timestamp_ms = timestamp_ms
        begin = self._clock()
        hands = self._tracker.detect(frame_bgr, timestamp_ms)
        proc_ms = (self._clock() - begin) * 1000
        frame = Frame(
            index=self._index,
            t=t,
            timestamp_ms=timestamp_ms,
            proc_ms=proc_ms,
            edge_motion=self._edge_motion.update(frame_bgr),
            hands=tuple(hands),
        )
        self._index += 1
        return frame
