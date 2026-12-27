"""Tests for the settings screen's logic: values, verification and saving."""

import tempfile
import unittest
from datetime import datetime
from pathlib import Path

import cv2

from tenmark_tracker.camera_settings import EXPOSURE_AUTO, remember_camera
from tenmark_tracker.profiles import Profile, ProfileStore
from tenmark_tracker.prompts import Verdict
from tenmark_tracker.settings_screen import LiveCounts, SettingsController
from tests.helpers import FakeCapture, make_frame, make_hand_at

NOW = datetime(2026, 12, 26, 13, 0, 0)
PASSED = Verdict(passed=True, reason="passed", counted=10, missed=0, p95_ms=120.0)


class SettingsControllerTest(unittest.TestCase):
    def setUp(self):
        self._dir = tempfile.TemporaryDirectory()
        self.path = Path(self._dir.name) / "camera_profiles.json"
        self.store = ProfileStore(self.path).load()
        self.capture = FakeCapture({cv2.CAP_PROP_GAIN: 0.0, cv2.CAP_PROP_EXPOSURE: -6.0, cv2.CAP_PROP_BACKLIGHT: 1.0})

    def tearDown(self):
        self._dir.cleanup()

    def controller(self, profile="night"):
        return SettingsController(self.capture, self.store, profile)

    def test_original_is_remembered_before_the_first_change(self):
        controller = self.controller()
        controller.set_value("gain", 10)
        self.assertEqual(self.store.original["gain"], 0.0)
        self.assertEqual(ProfileStore(self.path).load().original["gain"], 0.0)

    def test_a_new_profile_starts_from_the_camera_with_auto_exposure(self):
        values = self.controller().values
        self.assertEqual(values["backlight"], 1.0)
        self.assertEqual(values[EXPOSURE_AUTO], 1.0)

    def test_an_existing_profile_is_the_starting_point(self):
        self.store.put(Profile("day", {"gain": 20.0, EXPOSURE_AUTO: 1.0}, "auto", "2026-12-26T10:00:00", None))
        controller = self.controller("day")
        self.assertEqual(controller.values["gain"], 20.0)
        self.assertEqual(self.capture.props[cv2.CAP_PROP_GAIN], 20.0)

    def test_set_value_is_clamped_to_the_probed_range(self):
        controller = self.controller()
        self.assertTrue(controller.set_value("gain", 500))
        self.assertEqual(controller.values["gain"], 100.0)
        self.assertEqual(self.capture.props[cv2.CAP_PROP_GAIN], 100.0)

    def test_a_fixed_exposure_turns_auto_exposure_off(self):
        controller = self.controller()
        controller.set_value("exposure", -7)
        self.assertEqual(controller.values[EXPOSURE_AUTO], 0.0)
        self.assertEqual(self.capture.props[cv2.CAP_PROP_EXPOSURE], -7)

    def test_a_refused_setting_is_reported(self):
        self.capture.refuse.add(cv2.CAP_PROP_SHARPNESS)
        self.assertFalse(self.controller().set_value("sharpness", 3))

    def test_saving_without_verification_is_not_verified(self):
        controller = self.controller()
        controller.set_value("gain", 10)
        profile = controller.save(NOW)
        self.assertIsNone(profile.verification)
        self.assertEqual(profile.source, "manual")
        self.assertEqual(profile.created, "2026-12-26T13:00:00")
        self.assertEqual(ProfileStore(self.path).load().get("night").settings["gain"], 10.0)

    def test_verification_counts_only_for_the_same_values(self):
        controller = self.controller()
        controller.record_verification(PASSED, "2026-12-26T13:00:00")
        self.assertTrue(controller.save(NOW).verification.passed)
        controller.set_value("gain", 12)
        self.assertIsNone(controller.save(NOW).verification)

    def test_each_change_is_reported_with_the_applied_value(self):
        changes = []
        controller = SettingsController(self.capture, self.store, "night", on_change=lambda *c: changes.append(c))
        controller.set_value("gain", 500)
        controller.set_value("exposure", -7)
        self.assertEqual(changes, [("gain", 100.0, True), ("exposure", -7.0, True)])

    def test_changes_since_the_verification_are_listed(self):
        controller = self.controller()
        self.assertIsNone(controller.changed_since_verification())
        controller.record_verification(PASSED, "2026-12-26T13:00:00")
        self.assertEqual(controller.changed_since_verification(), {})
        controller.set_value("exposure", -6)
        self.assertEqual(controller.changed_since_verification(), {EXPOSURE_AUTO: (1.0, 0.0)})

    def test_restore_original_applies_the_remembered_values(self):
        controller = self.controller()
        controller.set_value("gain", 50)
        controller.set_value("exposure", -9)
        values = controller.restore_original()
        self.assertEqual(self.capture.props[cv2.CAP_PROP_GAIN], 0.0)
        self.assertEqual(values["gain"], 0.0)
        self.assertEqual(values[EXPOSURE_AUTO], 1.0)

    def test_the_original_from_an_earlier_session_is_kept(self):
        remember_camera(FakeCapture({cv2.CAP_PROP_GAIN: 7.0}), self.store)
        self.controller()
        self.assertEqual(self.store.original["gain"], 7.0)


class LiveCountsTest(unittest.TestCase):
    def test_counts_found_and_missed_raises_with_the_last_delay(self):
        counts = LiveCounts()
        burst = {10: 0.004, 11: 0.02, 12: 0.03, 50: 0.02, 51: 0.03}
        for i in range(90):
            hands = [make_hand_at(1.0)] if 11 <= i < 25 else []
            counts.update(make_frame(i, hands, edge=burst.get(i, 0.0)))
        text = " | ".join(counts.lines())
        self.assertIn("seen 1", text)
        self.assertIn("missed 1", text)
        self.assertIn("last 84 ms", text)
        self.assertIn("fps 14.0", text)


if __name__ == "__main__":
    unittest.main()
