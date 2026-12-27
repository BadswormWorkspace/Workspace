"""Tests for frame interval statistics."""

import unittest

from tenmark_tracker.timing import summarize_intervals


class SummarizeIntervalsTest(unittest.TestCase):
    def test_steady_30_fps(self):
        times = [i / 30 for i in range(31)]
        stats = summarize_intervals(times)
        self.assertEqual(stats.frames, 31)
        self.assertAlmostEqual(stats.fps, 30.0, places=6)
        self.assertAlmostEqual(stats.mean_ms, 1000 / 30, places=6)
        self.assertAlmostEqual(stats.max_ms, 1000 / 30, places=6)

    def test_one_long_gap_shows_in_max_and_lowers_fps(self):
        times = [0.0, 0.033, 0.066, 0.166]
        stats = summarize_intervals(times)
        self.assertAlmostEqual(stats.max_ms, 100.0, places=6)
        self.assertAlmostEqual(stats.fps, 3 / 0.166, places=6)
        self.assertAlmostEqual(stats.p50_ms, 33.0, places=6)

    def test_needs_two_frames(self):
        with self.assertRaises(ValueError):
            summarize_intervals([0.0])



class RollingRateTest(unittest.TestCase):
    def test_no_rate_before_two_frames(self):
        from tenmark_tracker.timing import RollingRate

        rate = RollingRate(window=5)
        self.assertIsNone(rate.add(1.0))

    def test_rate_follows_the_recent_frames_only(self):
        from tenmark_tracker.timing import RollingRate

        rate = RollingRate(window=5)
        for i in range(10):
            value = rate.add(i / 10)          # 10 fps
        self.assertAlmostEqual(value, 10.0)
        for i in range(5):
            value = rate.add(1.0 + (i + 1) / 20)  # then 20 fps
        self.assertAlmostEqual(value, 20.0)


if __name__ == "__main__":
    unittest.main()
