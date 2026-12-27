"""Tests for the MediaPipe Hand Landmarker adapter."""

import tempfile
import unittest
from pathlib import Path

import numpy as np

from tenmark_tracker.hand_tracker import HandTracker
from tenmark_tracker.model_file import ModelFileError


class HandTrackerTest(unittest.TestCase):
    def test_loads_the_model_and_finds_no_hands_in_a_black_frame(self):
        frame = np.zeros((480, 640, 3), dtype=np.uint8)
        with HandTracker() as tracker:
            hands = tracker.detect(frame, timestamp_ms=0)
        self.assertEqual(hands, [])

    def test_refuses_a_missing_model(self):
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(ModelFileError):
                HandTracker(model_path=Path(tmp) / "missing.task")


if __name__ == "__main__":
    unittest.main()
