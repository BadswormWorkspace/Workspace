"""Tests for the delay from a hand entering the view to its first landmarks."""

import unittest

import numpy as np

from tenmark_tracker.raises import count_brief_detections, find_missed_entries, find_raises, summarize_raises
from tests.helpers import make_frame, make_hand

RNG = np.random.default_rng(9)
FPS = 14.0


def session_with_motion(pattern, motion_values):
    """motion_values: band motion per frame, as many as the pattern's characters."""
    return [
        make_frame(i, [make_hand(RNG)] if c == "H" else [], edge=m)
        for i, (c, m) in enumerate(zip(pattern, motion_values))
    ]


def session(pattern, motion=()):
    """pattern: one character per frame, '.' no hand, 'H' hand. motion: frame indices with edge motion."""
    return [
        make_frame(i, [make_hand(RNG)] if c == "H" else [], edge=0.3 if i in motion else 0.0)
        for i, c in enumerate(pattern)
    ]


class FindRaisesTest(unittest.TestCase):
    def test_delay_runs_from_the_first_frame_with_motion_to_landmarks_ready(self):
        frames = session("." * 20 + "..HHH", motion={20, 21, 22})
        (r,) = find_raises(frames)
        self.assertEqual((r.entry_frame, r.tracked_frame, r.frames_before), (20, 22, 2))
        self.assertAlmostEqual(r.delay_ms, 2 / FPS * 1000 + 12.5, places=6)
        self.assertTrue(r.motion_seen)

    def test_a_hand_found_in_its_first_frame_costs_only_processing(self):
        frames = session("." * 20 + "HHH", motion={20})
        (r,) = find_raises(frames)
        self.assertEqual((r.entry_frame, r.tracked_frame, r.frames_before), (20, 20, 0))
        self.assertAlmostEqual(r.delay_ms, 12.5, places=6)

    def test_a_raise_without_motion_is_flagged(self):
        (r,) = find_raises(session("." * 20 + "HHH"))
        self.assertFalse(r.motion_seen)

    def test_a_hand_already_up_when_recording_starts_is_not_a_raise(self):
        self.assertEqual(find_raises(session("HHHH" + "." * 3 + "HHH")), [])

    def test_a_short_tracking_gap_is_not_a_raise(self):
        frames = session("." * 20 + "HHH...HHH", motion={20})
        self.assertEqual([r.tracked_frame for r in find_raises(frames)], [20])

    def test_the_look_back_stops_after_one_second(self):
        frames = session("." * 40 + "HHH", motion=set(range(0, 41)))
        (r,) = find_raises(frames)
        self.assertEqual(r.frames_before, 14)

    def test_repeated_raises_are_numbered(self):
        frames = session("." * 10 + "HHH" + "." * 10 + "HHH", motion={10, 22, 23})
        self.assertEqual([(r.number, r.entry_frame) for r in find_raises(frames)], [(1, 10), (2, 22)])

    def test_a_hand_seen_in_fewer_than_three_frames_is_not_a_raise(self):
        self.assertEqual(find_raises(session("." * 20 + "HH" + "." * 20, motion={20})), [])

    def test_a_brief_false_detection_does_not_hide_the_next_raise(self):
        frames = session("." * 20 + "H" + "...HHH", motion={24})
        self.assertEqual([(r.entry_frame, r.tracked_frame) for r in find_raises(frames)], [(24, 24)])

    def test_brief_detections_are_counted(self):
        frames = session("." * 20 + "H" + "." * 5 + "HH" + "." * 10 + "HHH", motion={38})
        self.assertEqual(count_brief_detections(frames), 2)

    def test_the_entry_is_the_start_of_the_motion_burst_even_if_it_fades(self):
        # Measured on the owner's PC: motion peaks, then fades before the hand is found.
        motion = [0.0] * 20 + [0.022, 0.016, 0.009, 0.003, 0.003, 0.0, 0.0]
        (r,) = find_raises(session_with_motion("." * 23 + "HHHH", motion))
        self.assertEqual((r.entry_frame, r.tracked_frame), (20, 23))
        self.assertTrue(r.motion_seen)

    def test_sensor_noise_alone_is_not_an_entry(self):
        motion = [0.002] * 24
        (r,) = find_raises(session_with_motion("." * 21 + "HHH", motion))
        self.assertFalse(r.motion_seen)
        self.assertEqual(r.entry_frame, 21)

    def test_weak_motion_without_a_clear_peak_is_not_measured(self):
        motion = [0.0] * 18 + [0.006, 0.008, 0.007, 0.005, 0.0, 0.0]
        (r,) = find_raises(session_with_motion("." * 21 + "HHH", motion))
        self.assertFalse(r.motion_seen)

    def test_a_quiet_frame_ends_the_burst(self):
        motion = [0.0] * 15 + [0.05, 0.05, 0.0, 0.0, 0.03, 0.02, 0.0, 0.0, 0.0]
        (r,) = find_raises(session_with_motion("." * 21 + "HHH", motion))
        self.assertEqual(r.entry_frame, 19)


class SummarizeRaisesTest(unittest.TestCase):
    def test_summary_uses_only_raises_with_motion(self):
        frames = session("." * 10 + "HHH" + "." * 10 + "HHH" + "." * 10 + "HHH", motion={10, 22, 23})
        summary = summarize_raises(find_raises(frames))
        self.assertEqual((summary.raises, summary.measured, summary.found_in_first_frame), (3, 2, 1))
        self.assertAlmostEqual(summary.max_ms, 1 / FPS * 1000 + 12.5, places=6)


def burst_at_10(pattern):
    """Band motion peaking at 3% in frames 10 to 12; at 14 fps a frame is 71 ms."""
    motion = [0.0] * 10 + [0.02, 0.03, 0.01] + [0.0] * (len(pattern) - 13)
    return session_with_motion(pattern, motion)


class FindMissedEntriesTest(unittest.TestCase):
    def test_band_motion_with_no_hand_is_a_missed_entry(self):
        (m,) = find_missed_entries(burst_at_10("." * 40))
        self.assertEqual(m.entry_frame, 10)
        self.assertAlmostEqual(m.t, 10 / FPS)
        self.assertAlmostEqual(m.peak, 0.03)
        self.assertAlmostEqual(m.last_t, 12 / FPS)

    def test_a_hand_found_soon_after_the_motion_is_not_missed(self):
        self.assertEqual(find_missed_entries(burst_at_10("." * 15 + "HHH" + "." * 22)), [])

    def test_a_hand_found_more_than_a_second_later_does_not_count(self):
        # Frame 27 is 15 frames (1.07 s) after the burst's last frame.
        (m,) = find_missed_entries(burst_at_10("." * 27 + "HHH" + "." * 10))
        self.assertEqual(m.entry_frame, 10)

    def test_a_hand_leaving_the_view_is_not_a_missed_entry(self):
        # The hand was present 0.21 s before the motion: it is going out, not coming in.
        self.assertEqual(find_missed_entries(burst_at_10("." * 4 + "HHHH" + "." * 32)), [])

    def test_a_brief_detection_does_not_count_as_finding_the_hand(self):
        (m,) = find_missed_entries(burst_at_10("." * 14 + "H" + "." * 25))
        self.assertEqual(m.entry_frame, 10)

    def test_weak_motion_is_not_an_entry(self):
        motion = [0.0] * 10 + [0.006, 0.008, 0.005] + [0.0] * 27
        self.assertEqual(find_missed_entries(session_with_motion("." * 40, motion)), [])


if __name__ == "__main__":
    unittest.main()
