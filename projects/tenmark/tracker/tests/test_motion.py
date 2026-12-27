"""Tests for motion in the entry band at the bottom of the frame."""

import unittest

import numpy as np

from tenmark_tracker.motion import EdgeMotion


def frame(value=60):
    return np.full((480, 640, 3), value, dtype=np.uint8)


class EdgeMotionTest(unittest.TestCase):
    def test_the_first_frame_has_no_motion(self):
        self.assertEqual(EdgeMotion().update(frame()), 0.0)

    def test_identical_frames_have_no_motion(self):
        motion = EdgeMotion()
        motion.update(frame())
        self.assertEqual(motion.update(frame()), 0.0)

    def test_sensor_noise_is_not_motion(self):
        motion = EdgeMotion()
        motion.update(frame(60))
        noisy = frame(60) + np.random.default_rng(0).integers(0, 6, size=(480, 640, 3), dtype=np.uint8)
        self.assertEqual(motion.update(noisy), 0.0)

    def test_a_change_above_the_band_is_ignored(self):
        motion = EdgeMotion()
        motion.update(frame())
        changed = frame()
        changed[:300] = 220  # the face and shoulders move; the band is the bottom 20%
        self.assertEqual(motion.update(changed), 0.0)

    def test_a_hand_entering_half_the_band_gives_about_half(self):
        motion = EdgeMotion()
        motion.update(frame())
        changed = frame()
        changed[384:, 320:] = 220  # right half of the bottom band
        self.assertAlmostEqual(motion.update(changed), 0.5, delta=0.03)


if __name__ == "__main__":
    unittest.main()
