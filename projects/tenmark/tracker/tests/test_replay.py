"""Tests for the replayer without a window."""

import contextlib
import io
import tempfile
import unittest
from pathlib import Path

import numpy as np

import replay
from tenmark_tracker.session import SessionWriter
from tests.helpers import make_frame, make_hand


class ReplayTest(unittest.TestCase):
    def test_prints_the_session_and_its_raises_without_a_window(self):
        rng = np.random.default_rng(8)
        frames = [make_frame(i) for i in range(10)] + [
            make_frame(i, [make_hand(rng)], edge=0.3 if i == 10 else 0.0) for i in range(10, 14)
        ]
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "s.jsonl"
            with SessionWriter(path, {"frame": {"width": 640, "height": 480}, "gesture_hand": "Right",
                                      "labels": {"task": "raises"}}) as writer:
                for frame in frames:
                    writer.write(frame)
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                code = replay.main([str(path), "--no-window"])
        self.assertEqual(code, 0)
        text = out.getvalue()
        self.assertIn("Session: 14 frames", text)
        self.assertIn("Raise 1: entry frame 10, landmarks in frame 10", text)
        self.assertIn("task=raises", text)
        self.assertIn("Entries with no hand found (band motion, no hand within 1 s): 0", text)

    def test_a_file_that_is_not_a_session_fails_with_a_message(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "bad.jsonl"
            path.write_text("not json\n", encoding="utf-8")
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                code = replay.main([str(path), "--no-window"])
        self.assertEqual(code, 1)
        self.assertIn("line 1", out.getvalue())


if __name__ == "__main__":
    unittest.main()
