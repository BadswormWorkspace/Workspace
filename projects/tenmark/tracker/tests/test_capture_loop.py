"""Tests for the capture loop shared by the live view and calibration."""

import time
import unittest

import numpy as np

from tenmark_tracker.capture_loop import run
from tenmark_tracker.live import LiveProcessor


class _NoHands:
    def detect(self, frame_bgr, timestamp_ms):
        return []


class _Camera:
    """Plays a list of frames; None means a failed read. After the list, reads fail."""

    def __init__(self, frames):
        self.frames = list(frames)

    def read(self):
        time.sleep(0.002)
        if not self.frames:
            return False, None
        frame = self.frames.pop(0)
        return (frame is not None), frame


def image(value):
    return np.full((48, 64, 3), value, dtype=np.uint8)


class RunTest(unittest.TestCase):
    def test_repeated_frames_are_skipped_and_the_rest_reach_the_recorder(self):
        recorded = []
        result = run(
            _Camera([image(1), image(1), image(2), None, image(3)]),
            LiveProcessor(_NoHands()),
            seconds=0.3,
            on_frame=lambda frame, picture: recorded.append(frame.index),
        )
        self.assertEqual([f.index for f in result.frames], [0, 1, 2])
        self.assertEqual(recorded, [0, 1, 2])
        self.assertEqual(result.repeats, 1)
        self.assertGreaterEqual(result.failed_reads, 1)

    def test_stops_at_the_time_limit_when_the_camera_stops_delivering(self):
        start = time.perf_counter()
        result = run(_Camera([image(1)]), LiveProcessor(_NoHands()), seconds=0.2)
        self.assertLess(time.perf_counter() - start, 2.0)
        self.assertEqual(len(result.frames), 1)

    def test_gives_up_when_no_frame_arrives(self):
        result = run(_Camera([]), LiveProcessor(_NoHands()), seconds=5, first_frame_timeout_s=0.1)
        self.assertEqual(result.frames, [])

    def test_until_stops_after_the_frame_that_satisfies_it(self):
        seen = []
        result = run(
            _Camera([image(v) for v in range(1, 9)]),
            LiveProcessor(_NoHands()),
            seconds=5,
            on_frame=lambda frame, picture: seen.append(frame.index),
            until=lambda: len(seen) >= 3,
        )
        self.assertEqual([f.index for f in result.frames], [0, 1, 2])
        self.assertFalse(result.stopped_by_user)


if __name__ == "__main__":
    unittest.main()
