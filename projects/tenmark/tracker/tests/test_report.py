"""Tests for the printed session and raise reports."""

import unittest

import numpy as np

from tenmark_tracker.raises import MissedEntry, RaiseDelay, find_raises
from tenmark_tracker.report import describe_missed_entries, describe_raises, describe_recording, describe_session
from tests.helpers import make_frame, make_hand

RNG = np.random.default_rng(12)


class DescribeSessionTest(unittest.TestCase):
    def test_counts_frames_by_hands_and_reports_rate_and_processing(self):
        frames = (
            [make_frame(i) for i in range(10)]
            + [make_frame(i, [make_hand(RNG, "Right")]) for i in range(10, 15)]
            + [make_frame(i, [make_hand(RNG, "Right"), make_hand(RNG, "Left")]) for i in range(15, 20)]
        )
        text = "\n".join(describe_session(frames))
        self.assertIn("20 frames", text)
        self.assertIn("14.00 fps", text)
        self.assertIn("no hand 10 (50.0%)", text)
        self.assertIn("one hand 5 (25.0%)", text)
        self.assertIn("two hands 5 (25.0%)", text)
        self.assertIn("Right in 10 (50.0%)", text)
        self.assertIn("Left in 5 (25.0%)", text)
        self.assertIn("processing p50 12.5 ms", text)
        self.assertIn("Brief detections (a hand in fewer than 3 frames in a row): 0", text)

    def test_counts_brief_detections(self):
        frames = [make_frame(i, [make_hand(RNG)] if i == 5 else []) for i in range(10)]
        self.assertIn("Brief detections (a hand in fewer than 3 frames in a row): 1",
                      "\n".join(describe_session(frames)))

    def test_an_empty_session_says_so(self):
        self.assertEqual(describe_session([]), ["Session: no frames"])


class DescribeRaisesTest(unittest.TestCase):
    def test_lists_each_raise_and_the_summary(self):
        raises = [
            RaiseDelay(1, 20, 22, 2, 155.36, True),
            RaiseDelay(2, 40, 40, 0, 12.5, True),
            RaiseDelay(3, 60, 60, 0, 12.5, False),
        ]
        lines = describe_raises(raises)
        text = "\n".join(lines)
        self.assertIn("Raise 1: entry frame 20, landmarks in frame 22 (2 frames later): 155 ms", text)
        self.assertIn("Raise 3: no clear motion in the entry band; not measured", text)
        self.assertIn("Raises: 3, measured 2, found in their first frame 1", text)
        self.assertIn("max 155 ms", text)

    def test_no_raises(self):
        self.assertEqual(describe_raises([]), ["Raises: none (a raise needs 0.5 s without hands first)"])


class DescribeMissedEntriesTest(unittest.TestCase):
    def test_lists_the_time_of_each_missed_entry(self):
        missed = [MissedEntry(283, 10.88, 0.029), MissedEntry(364, 13.6, 0.081)]
        self.assertEqual(
            describe_missed_entries(missed),
            ["Entries with no hand found (band motion, no hand within 1 s): 2, at 10.9 s, 13.6 s"],
        )

    def test_none_missed(self):
        self.assertEqual(
            describe_missed_entries([]),
            ["Entries with no hand found (band motion, no hand within 1 s): 0"],
        )


class DescribeRecordingTest(unittest.TestCase):
    def test_gives_the_session_the_raises_and_the_missed_entries_in_order(self):
        rng = np.random.default_rng(4)
        frames = [make_frame(i, [make_hand(rng)] if i >= 20 else [], edge=0.05 if i == 19 else 0.0) for i in range(24)]
        lines = describe_recording(frames)
        self.assertEqual(lines, describe_session(frames) + describe_raises(find_raises(frames)) + describe_missed_entries([]))


if __name__ == "__main__":
    unittest.main()
