"""Tests for the check at start: which profiles are tried, in what order, and the result."""

import tempfile
import unittest
from datetime import datetime
from pathlib import Path

import cv2

from tenmark_tracker.camera_settings import EXPOSURE_AUTO, remember_camera
from tenmark_tracker.check import profile_order, run_check
from tenmark_tracker.live import LiveProcessor
from tenmark_tracker.profiles import Profile, ProfileStore, Verification
from tenmark_tracker.run_log import read_run
from tests.helpers import FakeCapture
from tests.scene import Scene


def verified(date):
    return Verification(passed=True, reason="passed", counted=5, missed=0, p95_ms=120.0, date=date)


def header(shape):
    return {"frame": {"width": int(shape[1]), "height": int(shape[0])}}


def found_with_backlight_off(capture):
    return "found" if capture.props[cv2.CAP_PROP_BACKLIGHT] == 0 else "none"


class ProfileOrderTest(unittest.TestCase):
    def setUp(self):
        self._dir = tempfile.TemporaryDirectory()
        self.store = ProfileStore(Path(self._dir.name) / "camera_profiles.json").load()
        for name, check in [("a", verified("2026-12-26T10:00:00")), ("b", verified("2026-12-26T12:00:00")),
                            ("c", None), ("d", verified("2026-12-26T09:00:00"))]:
            self.store.put(Profile(name, {}, "auto", "2026-12-26T08:00:00", check))

    def tearDown(self):
        self._dir.cleanup()

    def test_named_profile_is_the_only_one_tried(self):
        self.assertEqual(profile_order(self.store, "c"), ["c"])
        with self.assertRaises(KeyError):
            profile_order(self.store, "night")

    def test_order_is_last_used_then_newest_verified_then_unverified(self):
        self.store.mark_used("d")
        self.assertEqual(profile_order(self.store, None), ["d", "b", "a", "c"])

    def test_without_a_last_used_profile_the_newest_verified_comes_first(self):
        self.assertEqual(profile_order(self.store, None), ["b", "a", "d", "c"])


class RunCheckTest(unittest.TestCase):
    def setUp(self):
        self._dir = tempfile.TemporaryDirectory()
        self.root = Path(self._dir.name)
        self.path = self.root / "camera_profiles.json"
        self.store = ProfileStore(self.path).load()

    def tearDown(self):
        self._dir.cleanup()

    def prepare(self, scene, profiles):
        remember_camera(FakeCapture({cv2.CAP_PROP_BACKLIGHT: 1.0}), self.store)
        for name, settings in profiles.items():
            self.store.put(Profile(name, settings, "manual", "2026-12-26T08:00:00", None))
        self.store.save()

    def check(self, scene, order, show=None):
        def notice(frame, picture, prompt, lines):
            scene.notice(prompt)
            return True

        processor = LiveProcessor(scene.tracker)
        from tenmark_tracker.capture_loop import run

        loop = lambda *args, **kwargs: run(*args, clock=scene.clock, **kwargs)
        return run_check(scene.capture, processor, self.store, order, self.root / "runs", header,
                         show=show or notice, loop=loop, now=lambda: datetime(2026, 12, 26, 15, 0, 0))

    def test_first_passing_profile_wins_and_is_marked_used(self):
        scene = Scene([found_with_backlight_off] * 40)
        self.prepare(scene, {"night": {"gain": 30.0}, "day": {"backlight": 0.0}})
        result = self.check(scene, ["night", "day"])
        self.assertEqual(result.profile, "day")
        self.assertFalse(result.verdicts["night"].passed)
        self.assertIn("no raise seen", result.verdicts["night"].reason)
        self.assertTrue(result.verdicts["day"].passed)
        self.assertEqual(ProfileStore(self.path).load().last_used, "day")
        self.assertEqual(scene.capture.props[cv2.CAP_PROP_BACKLIGHT], 0.0)
        record = read_run(next((self.root / "runs").iterdir()))
        self.assertEqual([p.name for p in record.parts], ["night", "day"])
        self.assertTrue(record.verdict["passed"])

    def test_each_profile_starts_from_the_original_values(self):
        scene = Scene([found_with_backlight_off] * 40)
        self.prepare(scene, {"night": {"gain": 30.0}, "day": {"backlight": 0.0}})
        self.check(scene, ["night", "day"])
        self.assertEqual(scene.capture.props[cv2.CAP_PROP_GAIN], 0.0)

    def test_none_passing_returns_no_profile_and_all_verdicts(self):
        scene = Scene(["missed"] * 40)
        self.prepare(scene, {"night": {"gain": 30.0}, "day": {"backlight": 0.0}})
        result = self.check(scene, ["night", "day"])
        self.assertIsNone(result.profile)
        self.assertEqual(sorted(result.verdicts), ["day", "night"])
        self.assertFalse(any(v.passed for v in result.verdicts.values()))
        self.assertIsNone(ProfileStore(self.path).load().last_used)

    def test_refused_setting_is_reported_and_the_check_still_runs(self):
        scene = Scene([found_with_backlight_off] * 40)
        scene.capture.refuse.add(cv2.CAP_PROP_SHARPNESS)
        self.prepare(scene, {"day": {"backlight": 0.0, "sharpness": 3.0}})
        result = self.check(scene, ["day"])
        self.assertEqual(result.not_applied, {"day": ["sharpness"]})
        self.assertTrue(result.verdicts["day"].passed)

    def test_a_void_key_cancels_the_current_prompt(self):
        scene = Scene([found_with_backlight_off] * 40)
        self.prepare(scene, {"day": {"backlight": 0.0}})
        voided = []

        def show(frame, picture, prompt, lines):
            scene.notice(prompt)
            if prompt and prompt.startswith("Raise") and not voided:
                voided.append(frame.index)
                return "void"
            return True

        result = self.check(scene, ["day"], show=show)
        self.assertTrue(result.verdicts["day"].passed)
        (part,) = read_run(next((self.root / "runs").iterdir())).parts
        kinds = [e["kind"] for e in part.events if e["type"] == "outcome"]
        self.assertEqual(kinds[0], "voided")
        self.assertEqual(kinds.count("found"), 5)

    def test_quitting_the_check_marks_the_run_interrupted(self):
        scene = Scene([found_with_backlight_off] * 40)
        self.prepare(scene, {"day": {"backlight": 0.0, EXPOSURE_AUTO: 1.0}})
        result = self.check(scene, ["day"], show=lambda frame, picture, prompt, lines: frame.index < 30)
        self.assertTrue(result.interrupted)
        self.assertIsNone(result.profile)
        self.assertIsNone(ProfileStore(self.path).load().last_used)
        self.assertTrue(read_run(next((self.root / "runs").iterdir())).interrupted)


if __name__ == "__main__":
    unittest.main()
