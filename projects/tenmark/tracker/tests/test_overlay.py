"""Tests for drawing hands on the mirrored preview."""

import unittest

import numpy as np

from tenmark_tracker.overlay import draw_hands, draw_prompt, to_pixels
from tests.helpers import make_hand


class ToPixelsTest(unittest.TestCase):
    def test_mirrored_preview_flips_x_only(self):
        points = np.zeros((21, 3), dtype=np.float32)
        points[0] = (0.25, 0.5, 0.0)
        self.assertEqual(tuple(to_pixels(points, 640, 480, mirrored=True)[0]), (480, 240))
        self.assertEqual(tuple(to_pixels(points, 640, 480, mirrored=False)[0]), (160, 240))


class DrawHandsTest(unittest.TestCase):
    def test_the_hand_is_drawn_where_the_mirror_shows_it(self):
        hand = make_hand(np.random.default_rng(4))
        hand.landmarks[:] = (0.2, 0.5, 0.0)
        canvas = np.zeros((480, 640, 3), dtype=np.uint8)
        draw_hands(canvas, [hand], gesture_hand="Right")
        self.assertTrue(canvas[240, 512].any())       # x = (1 - 0.2) * 640
        self.assertFalse(canvas[240, 128].any())      # where an unmirrored drawing would be


class DrawPromptTest(unittest.TestCase):
    def test_draw_prompt_changes_the_centre_of_the_canvas(self):
        canvas = np.zeros((480, 640, 3), dtype=np.uint8)
        draw_prompt(canvas, "Raise your hand from below, at the side (1 of 5)")
        self.assertTrue(canvas[200:280, 100:540].any())
        self.assertFalse(canvas[:40].any())


if __name__ == "__main__":
    unittest.main()
