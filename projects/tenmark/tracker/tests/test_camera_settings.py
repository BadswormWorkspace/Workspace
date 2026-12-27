"""Tests for reading, applying and probing the webcam's settings."""

import unittest

import cv2

from tenmark_tracker.camera_settings import (
    EXPOSURE_AUTO,
    EXPOSURE_AUTO_ON_VALUE,
    SETTING_PROPS,
    SETTING_RANGES,
    apply_settings,
    probe_setting,
    read_settings,
)
from tests.helpers import FakeCapture


class ReadSettingsTest(unittest.TestCase):
    def test_read_settings_returns_every_named_setting(self):
        capture = FakeCapture({cv2.CAP_PROP_CONTRAST: 32.0})
        settings = read_settings(capture)
        self.assertEqual(set(settings), set(SETTING_PROPS))
        self.assertEqual(settings["contrast"], 32.0)


class ApplySettingsTest(unittest.TestCase):
    def test_apply_reports_refused_and_misread_settings(self):
        capture = FakeCapture(refuse={cv2.CAP_PROP_GAIN}, misread={cv2.CAP_PROP_CONTRAST: 40.0})
        refused = apply_settings(capture, {"gain": 10, "contrast": 32, "brightness": 5})
        self.assertEqual(refused, ["contrast", "gain"])
        self.assertEqual(capture.props[cv2.CAP_PROP_BRIGHTNESS], 5)

    def test_an_unknown_setting_is_not_applied(self):
        self.assertEqual(apply_settings(FakeCapture(), {"hue": 3}), ["hue"])

    def test_exposure_auto_on_uses_the_probed_value(self):
        capture = FakeCapture()
        self.assertEqual(apply_settings(capture, {"exposure_auto": 1.0, "exposure": -7}), [])
        self.assertIn((cv2.CAP_PROP_AUTO_EXPOSURE, EXPOSURE_AUTO_ON_VALUE), capture.calls)
        self.assertNotIn(cv2.CAP_PROP_EXPOSURE, [prop for prop, _ in capture.calls])

    def test_manual_exposure_sets_the_exposure_value(self):
        capture = FakeCapture()
        self.assertEqual(apply_settings(capture, {"exposure_auto": 0.0, "exposure": -7}), [])
        self.assertIn((cv2.CAP_PROP_EXPOSURE, -7), capture.calls)
        self.assertNotIn(cv2.CAP_PROP_AUTO_EXPOSURE, [prop for prop, _ in capture.calls])

    def test_manual_exposure_without_a_value_keeps_the_current_one(self):
        capture = FakeCapture({cv2.CAP_PROP_EXPOSURE: -6.0})
        self.assertEqual(apply_settings(capture, {"exposure_auto": 0.0}), [])
        self.assertIn((cv2.CAP_PROP_EXPOSURE, -6.0), capture.calls)


class SettingRangesTest(unittest.TestCase):
    def test_every_setting_has_a_probed_range(self):
        self.assertEqual(set(SETTING_RANGES), set(SETTING_PROPS) | {EXPOSURE_AUTO})
        for name, (low, high, step) in SETTING_RANGES.items():
            with self.subTest(name):
                self.assertLess(low, high)
                self.assertGreater(step, 0)
        self.assertEqual(SETTING_RANGES["exposure"], (-13.0, -1.0, 1.0))
        self.assertEqual(SETTING_RANGES[EXPOSURE_AUTO], (0.0, 1.0, 1.0))


class ProbeSettingTest(unittest.TestCase):
    def test_probe_restores_the_original_value(self):
        capture = FakeCapture({cv2.CAP_PROP_BRIGHTNESS: 0.0})
        result = probe_setting(capture, "brightness", [-64, 0, 64])
        self.assertEqual(result.name, "brightness")
        self.assertEqual(result.original, 0.0)
        self.assertEqual(result.read_back, {-64: -64, 0: 0, 64: 64})
        self.assertTrue(result.restored)
        self.assertEqual(capture.props[cv2.CAP_PROP_BRIGHTNESS], 0.0)

    def test_probe_reports_a_refused_value_and_a_failed_restore(self):
        capture = FakeCapture({cv2.CAP_PROP_GAIN: 0.0}, misread={cv2.CAP_PROP_GAIN: 7.0})
        result = probe_setting(capture, "gain", [10])
        self.assertEqual(result.original, 7.0)
        self.assertEqual(result.read_back, {10: 7.0})
        self.assertTrue(result.restored)  # it reads 7 before and after

    def test_probe_waits_after_each_set(self):
        waits = []
        probe_setting(FakeCapture(), "gamma", [100, 200], settle=lambda: waits.append(1))
        self.assertEqual(len(waits), 3)  # two values and the restore


if __name__ == "__main__":
    unittest.main()


class RememberAndRestoreTest(unittest.TestCase):
    def setUp(self):
        import tempfile
        from pathlib import Path

        from tenmark_tracker.profiles import ProfileStore

        self._dir = tempfile.TemporaryDirectory()
        self.path = Path(self._dir.name) / "camera_profiles.json"
        self.store = ProfileStore(self.path).load()

    def tearDown(self):
        self._dir.cleanup()

    def test_remember_camera_keeps_the_first_values_and_assumes_auto_exposure(self):
        from tenmark_tracker.camera_settings import remember_camera
        from tenmark_tracker.profiles import ProfileStore

        capture = FakeCapture({cv2.CAP_PROP_GAIN: 3.0, cv2.CAP_PROP_EXPOSURE: -6.0})
        remember_camera(capture, self.store)
        capture.props[cv2.CAP_PROP_GAIN] = 50.0
        remember_camera(capture, self.store)
        expected = {**read_settings(FakeCapture({cv2.CAP_PROP_GAIN: 3.0, cv2.CAP_PROP_EXPOSURE: -6.0})), EXPOSURE_AUTO: 1.0}
        self.assertEqual(self.store.original, expected)
        self.assertEqual(ProfileStore(self.path).load().original, expected)

    def test_restore_camera_applies_the_original_values(self):
        from tenmark_tracker.camera_settings import remember_camera, restore_camera

        capture = FakeCapture({cv2.CAP_PROP_GAIN: 0.0})
        remember_camera(capture, self.store)
        apply_settings(capture, {"gain": 50.0, EXPOSURE_AUTO: 0.0, "exposure": -9.0})
        self.assertEqual(restore_camera(capture, self.store), [])
        self.assertEqual(capture.props[cv2.CAP_PROP_GAIN], 0.0)
        self.assertEqual(capture.calls[-len(SETTING_PROPS):][0], (cv2.CAP_PROP_AUTO_EXPOSURE, EXPOSURE_AUTO_ON_VALUE))

    def test_restore_without_remembered_values_changes_nothing(self):
        from tenmark_tracker.camera_settings import restore_camera

        capture = FakeCapture()
        self.assertEqual(restore_camera(capture, self.store), [])
        self.assertEqual(capture.calls, [])
