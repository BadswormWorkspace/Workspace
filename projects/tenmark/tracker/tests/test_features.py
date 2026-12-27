"""Tests for per-hand features."""

import unittest

import numpy as np

from tenmark_tracker.features import FEATURE_SIZE, hand_features
from tenmark_tracker.hands import TrackedHand
from tests.helpers import make_hand

ASPECT = 640 / 480


def moved(hand, landmarks):
    return TrackedHand(hand.handedness, hand.score, landmarks.astype(np.float32), hand.world_landmarks)


class HandFeaturesTest(unittest.TestCase):
    def setUp(self):
        self.hand = make_hand(np.random.default_rng(3))

    def test_size_and_type(self):
        features = hand_features(self.hand, ASPECT)
        self.assertEqual(features.shape, (FEATURE_SIZE,))
        self.assertEqual(features.dtype, np.float64)

    def test_moving_the_hand_in_the_image_does_not_change_its_shape_features(self):
        shifted = self.hand.landmarks + np.array([0.1, -0.05, 0.0], dtype=np.float32)
        a = hand_features(self.hand, ASPECT)[:63]
        b = hand_features(moved(self.hand, shifted), ASPECT)[:63]
        np.testing.assert_allclose(a, b, atol=1e-5)

    def test_a_hand_closer_to_the_camera_has_the_same_shape_features(self):
        wrist = self.hand.landmarks[0]
        bigger = wrist + (self.hand.landmarks - wrist) * 1.5
        a = hand_features(self.hand, ASPECT)[:63]
        b = hand_features(moved(self.hand, bigger), ASPECT)[:63]
        np.testing.assert_allclose(a, b, atol=1e-5)

    def test_x_is_measured_in_the_same_units_as_y(self):
        points = np.zeros((21, 3), dtype=np.float32)
        points[9] = (0.0, 0.3, 0.0)   # wrist to middle knuckle: 0.3 of the height
        points[8] = (0.3, 0.0, 0.0)   # 0.3 of the width = 0.4 of the height at 4:3
        features = hand_features(moved(self.hand, points), ASPECT)
        np.testing.assert_allclose(features[8 * 3], 0.3 * ASPECT / 0.3, rtol=1e-6)

    def test_world_landmarks_are_kept_as_they_are(self):
        features = hand_features(self.hand, ASPECT)
        np.testing.assert_array_equal(features[63:], self.hand.world_landmarks.astype(np.float64).ravel())

    def test_a_collapsed_hand_is_refused(self):
        flat = np.full((21, 3), 0.5, dtype=np.float32)
        with self.assertRaises(ValueError):
            hand_features(moved(self.hand, flat), ASPECT)


if __name__ == "__main__":
    unittest.main()
