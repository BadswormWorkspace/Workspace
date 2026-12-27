"""Tests for the live raise watcher, which must agree with the offline analysis."""

import unittest

import numpy as np

from tenmark_tracker.live_raises import EDGE_Y, RaiseWatcher
from tenmark_tracker.raises import MISSED_WAIT_S, find_missed_entries, find_raises
from tests.helpers import make_frame, make_hand_at

BURST = {10: 0.004, 11: 0.02, 12: 0.03}


def build(pattern, motion=None, lowest_y=1.02, labels=None):
    """pattern: one character per frame, '.' no hand, 'H' hand. motion: {frame: band motion}."""
    motion = motion or {}
    labels = labels or {}
    rng = np.random.default_rng(1)
    return [
        make_frame(i, [make_hand_at(lowest_y, labels.get(i, "Right"), rng)] if c == "H" else [], edge=motion.get(i, 0.0))
        for i, c in enumerate(pattern)
    ]


def watch(frames):
    watcher = RaiseWatcher()
    return [(frame.index, event) for frame in frames for event in watcher.update(frame)]


class RaiseWatcherTest(unittest.TestCase):
    def test_a_raise_from_below_is_found_with_its_delay_and_lowest_point(self):
        frames = build("." * 13 + "H" * 18, BURST)
        events = [e for _, e in watch(frames)]
        self.assertEqual([(e.kind, e.frame) for e in events], [("found", 13)])
        self.assertAlmostEqual(events[0].delay_ms, find_raises(frames)[0].delay_ms)
        self.assertAlmostEqual(events[0].lowest_y, 1.02, places=5)
        self.assertAlmostEqual(events[0].t, 13 / 14)

    def test_a_hand_first_seen_high_is_late(self):
        events = [e for _, e in watch(build("." * 13 + "H" * 18, BURST, lowest_y=0.80))]
        self.assertEqual([e.kind for e in events], ["late"])
        self.assertLess(events[0].lowest_y, EDGE_Y)

    def test_a_hand_without_band_entry_is_no_entry(self):
        events = [e for _, e in watch(build("." * 13 + "H" * 18))]
        self.assertEqual([e.kind for e in events], ["no_entry"])

    def test_missed_entry_is_reported_only_after_the_wait(self):
        frames = build("." * 60, BURST)
        seen = watch(frames)
        self.assertEqual([(e.kind, e.frame) for _, e in seen], [("missed", 10)])
        reported_at = frames[seen[0][0]].t
        self.assertGreaterEqual(reported_at, frames[12].t + MISSED_WAIT_S)
        self.assertIsNone(seen[0][1].delay_ms)

    def test_a_hand_found_just_before_the_wait_ends_is_not_missed(self):
        # The burst ends at frame 12; the hand appears at the last frame within
        # MISSED_WAIT_S and becomes present two frames later.
        frames = build("." * 26 + "HHH" + "." * 30, BURST)
        kinds = [e.kind for _, e in watch(frames)]
        self.assertEqual(find_missed_entries(frames), [])
        self.assertNotIn("missed", kinds)

    def test_a_hand_back_too_soon_is_not_a_raise_even_later(self):
        # The hand leaves for 6 frames (0.43 s, under MIN_ABSENT_S) and comes
        # back: not a raise. Later the window cuts the first hand down to two
        # frames, which alone would not count as a present hand.
        frames = build("." * 10 + "H" * 5 + "." * 6 + "H" * 10 + "." * 80)
        self.assertEqual([r.tracked_frame for r in find_raises(frames)], [10])
        self.assertEqual([e.frame for _, e in watch(frames)], [10])

    def test_motion_just_after_a_hand_left_is_not_missed_even_later(self):
        # The band moves 2 frames after the hand left: the hand was present
        # within MIN_ABSENT_S, so it is not a missed entry. Later the window
        # cuts that hand down to two frames.
        frames = build("." * 10 + "H" * 20 + "." * 90, {31: 0.02, 32: 0.03})
        self.assertEqual(find_missed_entries(frames), [])
        self.assertNotIn("missed", [e.kind for _, e in watch(frames)])

    def test_events_are_reported_once(self):
        watcher = RaiseWatcher()
        frames = build("." * 13 + "H" * 18 + "." * 30 + "." * 60, BURST)
        events = [e for frame in frames for e in watcher.update(frame)]
        self.assertEqual(len(events), 1)

    def test_matches_offline_analysis_on_a_synthetic_session(self):
        rng = np.random.default_rng(7)
        pattern, motion, high, step = [], {}, set(), 0
        while len(pattern) < 280:
            kind = ["raise", "high", "missed", "no_entry", "brief"][step % 5]
            step += 1
            gap = int(rng.integers(12 if kind == "missed" else 4, 20))
            pattern += ["."] * gap
            start = len(pattern)
            if kind in ("raise", "high", "missed"):
                burst = [0.004, 0.02, 0.03][: int(rng.integers(1, 4))]
                for k, value in enumerate(burst):
                    motion[start - len(burst) + k] = value
            if kind in ("raise", "high", "no_entry"):
                length = int(rng.integers(3, 25))
                pattern += ["H"] * length
                if kind == "high":
                    high.update(range(start, start + length))
            elif kind == "brief":
                pattern += ["H"] * int(rng.integers(1, 3))
            else:
                pattern += ["."] * 16
        frames = [
            make_frame(i, [make_hand_at(0.8 if i in high else 1.0, "Right", rng)] if c == "H" else [], edge=motion.get(i, 0.0))
            for i, c in enumerate(pattern)
        ]
        frames += [make_frame(len(frames) + i) for i in range(40)]
        events = [e for _, e in watch(frames)]
        offline = find_raises(frames)
        self.assertEqual(sorted(e.frame for e in events if e.kind != "missed"), [r.tracked_frame for r in offline])
        self.assertEqual(
            sorted(e.frame for e in events if e.kind == "no_entry"),
            [r.tracked_frame for r in offline if not r.motion_seen],
        )
        self.assertEqual(sorted(e.frame for e in events if e.kind == "missed"), [m.entry_frame for m in find_missed_entries(frames)])
        self.assertTrue({"found", "late", "no_entry", "missed"} <= {e.kind for e in events})

    def test_entry_labelled_left_still_counts(self):
        frames = build("." * 13 + "H" * 18, BURST, labels={13: "Left", 14: "Left", 15: "Left"})
        self.assertEqual([e.kind for _, e in watch(frames)], ["found"])


if __name__ == "__main__":
    unittest.main()
