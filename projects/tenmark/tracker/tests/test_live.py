"""Tests for live processing, including the stage 1 check: replay equals live."""

import tempfile
import unittest
from pathlib import Path

import numpy as np

from tenmark_tracker.features import hand_features
from tenmark_tracker.live import LiveProcessor
from tenmark_tracker.session import SessionWriter, read_session
from tests.helpers import assert_same_frames, make_hand


class _ScriptedTracker:
    """Returns prepared hands in order and remembers what it was given."""

    def __init__(self, script):
        self.script = list(script)
        self.calls = []

    def detect(self, frame_bgr, timestamp_ms):
        self.calls.append((frame_bgr.copy(), timestamp_ms))
        return list(self.script[len(self.calls) - 1])


class _Clock:
    def __init__(self, step_s):
        self.now, self.step_s = 0.0, step_s

    def __call__(self):
        self.now += self.step_s
        return self.now


def camera_frames(count):
    rng = np.random.default_rng(11)
    return [rng.integers(0, 256, size=(48, 64, 3), dtype=np.uint8) for _ in range(count)]


class LiveProcessorTest(unittest.TestCase):
    def test_the_tracker_gets_the_unmirrored_frame_unchanged(self):
        frames = camera_frames(2)
        tracker = _ScriptedTracker([[], []])
        processor = LiveProcessor(tracker)
        for arrival, image in zip((10.0, 10.07), frames):
            processor.process(image, arrival)
        for (given, _), original in zip(tracker.calls, frames):
            self.assertTrue(np.array_equal(given, original))

    def test_time_starts_at_the_first_frame_and_timestamps_always_increase(self):
        tracker = _ScriptedTracker([[], [], []])
        processor = LiveProcessor(tracker)
        results = [processor.process(image, arrival)
                   for image, arrival in zip(camera_frames(3), (5.0, 5.0002, 5.0704))]
        self.assertEqual([r.t for r in results][0], 0.0)
        self.assertEqual([r.index for r in results], [0, 1, 2])
        stamps = [call[1] for call in tracker.calls]
        self.assertEqual(stamps, [0, 1, 70])

    def test_processing_time_is_the_tracker_call(self):
        processor = LiveProcessor(_ScriptedTracker([[]]), clock=_Clock(0.0125))
        result = processor.process(camera_frames(1)[0], 1.0)
        self.assertAlmostEqual(result.proc_ms, 12.5, places=6)

    def test_replaying_a_recorded_session_gives_the_same_features_as_live(self):
        rng = np.random.default_rng(5)
        script = [[], [make_hand(rng, "Right")], [make_hand(rng, "Right"), make_hand(rng, "Left")],
                  [make_hand(rng, "Left")], []]
        processor = LiveProcessor(_ScriptedTracker(script))
        arrivals = [100.0 + i * 0.0702 for i in range(len(script))]
        live = [processor.process(image, arrival) for image, arrival in zip(camera_frames(len(script)), arrivals)]
        aspect = 64 / 48
        live_features = [[hand_features(hand, aspect) for hand in frame.hands] for frame in live]

        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "session.jsonl"
            with SessionWriter(path, {"frame": {"width": 64, "height": 48}}) as writer:
                for frame in live:
                    writer.write(frame)
            session = read_session(path)

        assert_same_frames(self, live, session.frames)
        width, height = session.frame_size
        replay_features = [[hand_features(hand, width / height) for hand in frame.hands]
                           for frame in session.frames]
        self.assertEqual(len(live_features), len(replay_features))
        for a, b in zip(live_features, replay_features):
            self.assertEqual(len(a), len(b))
            for x, y in zip(a, b):
                self.assertTrue(np.array_equal(x, y))


if __name__ == "__main__":
    unittest.main()
