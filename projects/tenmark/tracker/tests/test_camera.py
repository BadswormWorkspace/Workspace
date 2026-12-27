"""Tests for camera opening and repeated-frame detection."""

import unittest

import numpy as np

from tenmark_tracker.camera import BACKENDS, DEFAULT_BACKEND, CameraError, is_repeat, open_camera


class _FakeCapture:
    def __init__(self, index, api, opened=True):
        self.index, self.api, self.opened = index, api, opened
        self.settings = {}
        self.released = False

    def isOpened(self):
        return self.opened

    def set(self, prop, value):
        self.settings[prop] = value
        return True

    def release(self):
        self.released = True


class OpenCameraTest(unittest.TestCase):
    def test_default_backend_is_directshow(self):
        self.assertEqual(DEFAULT_BACKEND, "dshow")
        self.assertIn(DEFAULT_BACKEND, BACKENDS)

    def test_a_camera_that_does_not_open_is_released_and_reported(self):
        made = []

        def factory(index, api):
            made.append(_FakeCapture(index, api, opened=False))
            return made[-1]

        with self.assertRaises(CameraError) as caught:
            open_camera(3, "dshow", open_capture=factory)
        self.assertIn("Camera 3", str(caught.exception))
        self.assertTrue(made[0].released)

    def test_requested_size_is_passed_to_the_camera(self):
        import cv2

        capture = open_camera(0, "dshow", width=320, height=240, open_capture=_FakeCapture)
        self.assertEqual(capture.api, cv2.CAP_DSHOW)
        self.assertEqual(capture.settings[cv2.CAP_PROP_FRAME_WIDTH], 320)
        self.assertEqual(capture.settings[cv2.CAP_PROP_FRAME_HEIGHT], 240)


class IsRepeatTest(unittest.TestCase):
    def test_an_identical_frame_is_a_repeat(self):
        frame = np.full((4, 4, 3), 7, dtype=np.uint8)
        self.assertTrue(is_repeat(frame, frame.copy()))

    def test_one_changed_pixel_is_a_new_frame(self):
        frame = np.full((4, 4, 3), 7, dtype=np.uint8)
        changed = frame.copy()
        changed[2, 1, 0] = 8
        self.assertFalse(is_repeat(frame, changed))

    def test_the_first_frame_is_never_a_repeat(self):
        self.assertFalse(is_repeat(None, np.zeros((4, 4, 3), dtype=np.uint8)))


if __name__ == "__main__":
    unittest.main()
