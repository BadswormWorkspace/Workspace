"""Tests for the live view's options (no window)."""

import contextlib
import io
import tempfile
import unittest
from datetime import datetime
from pathlib import Path
from unittest import mock

import cv2

import live_view
from tenmark_tracker.camera_settings import remember_camera
from tenmark_tracker.profiles import Profile, ProfileStore
from tenmark_tracker.session import read_session
from tests.helpers import FakeCapture, NoHandsTracker
from tests.scene import Scene


class OptionsTest(unittest.TestCase):
    def test_labels_are_key_value_pairs(self):
        self.assertEqual(live_view.parse_labels(["symbol=none", "light=lamp on"]),
                         {"symbol": "none", "light": "lamp on"})

    def test_a_label_without_value_or_given_twice_is_refused(self):
        with self.assertRaises(ValueError):
            live_view.parse_labels(["symbol"])
        with self.assertRaises(ValueError):
            live_view.parse_labels(["symbol=a", "symbol=b"])

    def test_default_recording_name_has_the_time_and_labels(self):
        path = live_view.default_recording_path(
            datetime(2026, 12, 26, 8, 5, 9), {"task": "raises", "light": "Lamp On"}, Path("rec")
        )
        self.assertEqual(path, Path("rec") / "2026-12-26_08-05-09_raises_lamp-on.jsonl")


def found_with_backlight_off(capture):
    return "found" if capture.props[cv2.CAP_PROP_BACKLIGHT] == 0 else "none"


class ProfilesTest(unittest.TestCase):
    def setUp(self):
        self._dir = tempfile.TemporaryDirectory()
        self.root = Path(self._dir.name)
        self.profiles = self.root / "camera_profiles.json"
        self.record = self.root / "session.jsonl"

    def tearDown(self):
        self._dir.cleanup()

    def make_store(self, last_used="day"):
        store = ProfileStore(self.profiles).load()
        remember_camera(FakeCapture({cv2.CAP_PROP_BACKLIGHT: 1.0}), store)
        store.put(Profile("day", {"backlight": 0.0}, "auto", "2026-12-26T10:00:00", None))
        store.put(Profile("night", {"gain": 30.0}, "manual", "2026-12-26T21:00:00", None))
        if last_used:
            store.mark_used(last_used)
        store.save()

    def main(self, capture, tracker, *args, clock=None, check_show=None):
        out = io.StringIO()
        patches = [
            mock.patch.object(live_view, "open_camera", return_value=capture),
            mock.patch.object(live_view, "make_tracker", return_value=tracker),
            mock.patch.object(live_view, "make_window", lambda *a: (lambda frame, picture: True)),
        ]
        if clock is not None:
            patches.append(mock.patch.object(live_view, "clock", clock))
        if check_show is not None:
            patches.append(mock.patch.object(live_view, "make_check_window", lambda *a: check_show))
        with contextlib.ExitStack() as stack, contextlib.redirect_stdout(out):
            for patch in patches:
                stack.enter_context(patch)
            code = live_view.main([*args, "--profiles", str(self.profiles), "--runs", str(self.root / "runs")])
        return code, out.getvalue()

    def test_no_profile_leaves_the_camera_alone(self):
        self.make_store()
        capture = FakeCapture(frames=20)
        code, out = self.main(capture, NoHandsTracker(), "--no-profile", "--no-window", "--seconds", "0.2")
        self.assertEqual(code, 0, out)
        self.assertEqual(capture.calls, [])

    def test_without_a_window_the_last_used_profile_is_applied_unchecked_and_undone(self):
        self.make_store()
        capture = FakeCapture({cv2.CAP_PROP_BACKLIGHT: 1.0}, frames=20)
        code, out = self.main(capture, NoHandsTracker(), "--no-window", "--seconds", "0.2", "--record", str(self.record))
        self.assertEqual(code, 0, out)
        self.assertIn("Profile day applied without a check", out)
        camera = read_session(self.record).header["camera"]
        self.assertEqual(camera["profile"], "day")
        self.assertEqual(camera["settings"]["backlight"], 0.0)
        self.assertEqual(camera["not_applied"], [])
        self.assertEqual(capture.props[cv2.CAP_PROP_BACKLIGHT], 1.0)

    def test_a_named_profile_without_check_is_applied(self):
        self.make_store()
        capture = FakeCapture(frames=20)
        code, out = self.main(capture, NoHandsTracker(), "--profile", "night", "--no-check", "--no-window",
                              "--seconds", "0.2", "--record", str(self.record))
        self.assertEqual(code, 0, out)
        self.assertEqual(read_session(self.record).header["camera"]["profile"], "night")
        self.assertEqual(capture.props[cv2.CAP_PROP_GAIN], 0.0)

    def test_an_unknown_profile_is_refused_before_the_camera_opens(self):
        self.make_store()
        capture = FakeCapture(frames=20)
        with self.assertRaises(SystemExit):
            with contextlib.redirect_stderr(io.StringIO()):
                self.main(capture, NoHandsTracker(), "--profile", "evening", "--seconds", "0.2")
        self.assertEqual(capture.calls, [])

    def test_the_check_picks_a_profile_before_the_session(self):
        self.make_store(last_used="night")
        scene = Scene([found_with_backlight_off] * 40)
        show = lambda frame, picture, prompt, lines: scene.notice(prompt) or True
        code, out = self.main(scene.capture, scene.tracker, "--seconds", "1", "--record", str(self.record),
                              clock=scene.clock, check_show=show)
        self.assertEqual(code, 0, out)
        self.assertIn("night: failed", out)
        self.assertIn("day: passed", out)
        session = read_session(self.record)
        self.assertEqual(session.header["camera"]["profile"], "day")
        self.assertAlmostEqual(session.frames[0].t, 0.0)
        self.assertEqual(scene.capture.props[cv2.CAP_PROP_BACKLIGHT], 1.0)

    def test_when_no_profile_passes_the_session_does_not_start(self):
        self.make_store()
        scene = Scene(["missed"] * 40)
        show = lambda frame, picture, prompt, lines: scene.notice(prompt) or True
        code, out = self.main(scene.capture, scene.tracker, "--seconds", "1", "--record", str(self.record),
                              clock=scene.clock, check_show=show)
        self.assertEqual(code, 1)
        self.assertIn("calibrate.py auto", out)
        self.assertFalse(self.record.exists())
        self.assertEqual(scene.capture.props[cv2.CAP_PROP_BACKLIGHT], 1.0)


if __name__ == "__main__":
    unittest.main()
