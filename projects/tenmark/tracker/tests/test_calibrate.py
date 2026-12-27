"""Tests for calibrate.py: profile commands and the settings screen, with fakes."""

import contextlib
import io
import json
import tempfile
import unittest
from dataclasses import asdict
from pathlib import Path
from unittest import mock

import cv2

import calibrate
from tenmark_tracker.camera_settings import EXPOSURE_AUTO, remember_camera
from tenmark_tracker.profiles import Profile, ProfileStore, Verification
from tenmark_tracker.check import describe_verdict
from tenmark_tracker.prompts import CHECK_RAISES, VERIFY_RAISES, replay_prompts
from tenmark_tracker.run_log import read_run
from tests.helpers import FakeCapture
from tests.scene import Scene

VERIFIED = Verification(passed=True, reason="passed", counted=10, missed=0, p95_ms=141.0, date="2026-12-26T10:00:00")


class FakeWindow:
    """Stands in for SettingsWindow; answers each poll from a script and shows prompts to a scene."""

    instances = []

    def __init__(self, controller, gesture_hand="Right", script=(), scene=None):
        self.controller = controller
        self.script = list(script)
        self.scene = scene
        self.lines_seen = []
        self.closed = False
        FakeWindow.instances.append(self)

    def poll(self, frame, picture, lines, prompt):
        self.lines_seen.append(lines)
        if self.scene is not None:
            self.scene.notice(prompt)
        if not self.script:
            return "quit"
        step = self.script[0]
        if callable(step):
            action = step(lines)
            if action is not None:
                self.script.pop(0)
            return action
        return self.script.pop(0)

    def sync(self):
        pass

    def close(self):
        self.closed = True


def window_with(script, scene=None):
    return lambda controller, gesture_hand="Right": FakeWindow(controller, gesture_hand, script, scene)


class CalibrateCase(unittest.TestCase):
    def setUp(self):
        self._dir = tempfile.TemporaryDirectory()
        self.root = Path(self._dir.name)
        self.profiles = self.root / "camera_profiles.json"
        self.runs = self.root / "runs"
        FakeWindow.instances = []

    def tearDown(self):
        self._dir.cleanup()

    def main(self, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = calibrate.main([*args, "--profiles", str(self.profiles), "--runs", str(self.runs)])
        return code, out.getvalue()

    def store_with_profiles(self):
        store = ProfileStore(self.profiles).load()
        remember_camera(FakeCapture({cv2.CAP_PROP_GAIN: 0.0, cv2.CAP_PROP_BACKLIGHT: 1.0}), store)
        store.put(Profile("day", {"backlight": 0.0, EXPOSURE_AUTO: 1.0}, "auto", "2026-12-26T10:00:00+01:00", VERIFIED))
        store.put(Profile("night", {"gain": 30.0, EXPOSURE_AUTO: 1.0}, "manual", "2026-12-26T21:00:00+01:00", None))
        store.mark_used("day")
        store.save()
        return store


class CalibrateTest(CalibrateCase):
    def test_list_prints_name_source_date_and_result(self):
        self.store_with_profiles()
        code, out = self.main("list")
        self.assertEqual(code, 0)
        day = next(line for line in out.splitlines() if line.startswith("day"))
        night = next(line for line in out.splitlines() if line.startswith("night"))
        for text in ("auto", "2026-12-26", "passed", "p95 141 ms", "last used"):
            self.assertIn(text, day)
        for text in ("manual", "2026-12-26", "not verified"):
            self.assertIn(text, night)

    def test_list_without_profiles_says_how_to_make_one(self):
        code, out = self.main("list")
        self.assertEqual(code, 0)
        self.assertIn("No light profiles yet", out)
        self.assertIn("calibrate.py auto", out)

    def test_delete_and_unknown_profile_messages(self):
        self.store_with_profiles()
        code, out = self.main("delete", "night")
        self.assertEqual((code, out.strip()), (0, "Deleted profile night."))
        self.assertEqual(ProfileStore(self.profiles).load().names(), ["day"])
        code, out = self.main("delete", "night")
        self.assertEqual(code, 1)
        self.assertIn("No profile named night", out)

    def test_a_corrupt_profiles_file_is_reported_and_kept(self):
        self.profiles.write_text("{not json", encoding="utf-8")
        code, out = self.main("list")
        self.assertEqual(code, 1)
        self.assertIn(str(self.profiles), out)
        self.assertEqual(self.profiles.read_text(encoding="utf-8"), "{not json")

    def test_restore_applies_the_original_values(self):
        self.store_with_profiles()
        capture = FakeCapture({cv2.CAP_PROP_GAIN: 50.0})
        with mock.patch.object(calibrate, "open_camera", return_value=capture):
            code, out = self.main("restore")
        self.assertEqual(code, 0)
        self.assertEqual(capture.props[cv2.CAP_PROP_GAIN], 0.0)
        self.assertTrue(capture.released)
        self.assertIn("original values put back", out)

    def test_restore_without_remembered_values_says_so(self):
        capture = FakeCapture()
        with mock.patch.object(calibrate, "open_camera", return_value=capture):
            code, out = self.main("restore")
        self.assertEqual(code, 0)
        self.assertEqual(capture.calls, [])
        self.assertIn("No original values remembered", out)

    def screen(self, script, scene=None, name="night"):
        scene = scene or Scene([])
        with mock.patch.object(calibrate, "open_camera", return_value=scene.capture), \
                mock.patch.object(calibrate, "make_tracker", return_value=scene.tracker), \
                mock.patch.object(calibrate, "SettingsWindow", window_with(script, scene)), \
                mock.patch.object(calibrate, "clock", scene.clock):
            code, out = self.main("manual", name)
        return code, out, scene

    def test_quitting_the_screen_restores_the_camera_and_writes_nothing(self):
        self.store_with_profiles()
        before = self.profiles.read_bytes()
        code, out, scene = self.screen(["quit"])
        self.assertEqual(code, 0)
        self.assertEqual(self.profiles.read_bytes(), before)
        self.assertEqual(scene.capture.props[cv2.CAP_PROP_GAIN], 0.0)  # night's gain 30 undone
        self.assertTrue(scene.capture.released)
        self.assertTrue(scene.tracker.closed)
        self.assertTrue(FakeWindow.instances[0].closed)

    def test_saving_on_the_screen_writes_an_unverified_manual_profile(self):
        self.store_with_profiles()
        code, out, scene = self.screen([None, "save", "quit"], name="lamp")
        self.assertEqual(code, 0)
        profile = ProfileStore(self.profiles).load().get("lamp")
        self.assertEqual(profile.source, "manual")
        self.assertIsNone(profile.verification)
        self.assertIn("Saved profile lamp (not verified)", out)

    def test_a_verification_on_the_screen_is_saved_and_can_be_recomputed(self):
        self.store_with_profiles()
        scene = Scene(["found"] * VERIFY_RAISES)
        finished = lambda lines: "save" if any("verification:" in line for line in lines) else None
        code, out, _ = self.screen(["verify", finished, "quit"], scene=scene, name="lamp")
        self.assertEqual(code, 0, out)
        profile = ProfileStore(self.profiles).load().get("lamp")
        self.assertTrue(profile.verification.passed, profile.verification)
        self.assertEqual(profile.verification.counted, VERIFY_RAISES)
        (folder,) = self.runs.iterdir()
        record = read_run(folder)
        self.assertFalse(record.interrupted)
        self.assertTrue(record.verdict["passed"])
        (part,) = record.parts
        self.assertEqual(part.settings, profile.settings)
        self.assertTrue(replay_prompts(part.frames, part.events, VERIFY_RAISES).verdict().passed)

    def test_saving_after_changing_a_verified_value_says_what_changed(self):
        self.store_with_profiles()
        scene = Scene(["found"] * VERIFY_RAISES)
        finished = lambda lines: "save" if any("verification:" in line for line in lines) else None

        def touch_exposure(lines):
            FakeWindow.instances[0].controller.set_value("exposure", -6)
            return "save"

        code, out, _ = self.screen(["verify", finished, touch_exposure, "quit"], scene=scene, name="lamp")
        self.assertEqual(code, 0, out)
        self.assertIn("exposure -> -6", out)
        saved = [line for line in out.splitlines() if line.startswith("Saved profile lamp")]
        self.assertTrue(saved[0].startswith("Saved profile lamp (passed"), saved)
        self.assertTrue(saved[1].startswith("Saved profile lamp (not verified: changed since the verification:"), saved)
        self.assertIn("exposure_auto 1 -> 0", saved[1])

    def test_manual_needs_a_name_when_no_profile_was_used(self):
        code, out = self.main("manual")
        self.assertEqual(code, 2)
        self.assertIn("give a profile name", out)


if __name__ == "__main__":
    unittest.main()


def found_with_backlight_off(capture):
    return "found" if capture.props[cv2.CAP_PROP_BACKLIGHT] == 0 else "none"


class CheckCommandTest(CalibrateCase):
    def check(self, scene, *args):
        def window(gesture_hand="Right"):
            def show(frame, picture, prompt, lines):
                scene.notice(prompt)
                return True
            return show

        with mock.patch.object(calibrate, "open_camera", return_value=scene.capture), \
                mock.patch.object(calibrate, "make_tracker", return_value=scene.tracker), \
                mock.patch.object(calibrate, "make_check_window", window), \
                mock.patch.object(calibrate, "clock", scene.clock):
            return self.main("check", *args)

    def test_check_reports_the_passing_profile_and_puts_the_camera_back(self):
        self.store_with_profiles()
        scene = Scene([found_with_backlight_off] * 40)
        code, out = self.check(scene)
        self.assertEqual(code, 0, out)
        self.assertIn("day: passed", out)
        self.assertIn("Profile day works in this light", out)
        self.assertEqual(scene.capture.props[cv2.CAP_PROP_BACKLIGHT], 1.0)
        self.assertTrue(scene.capture.released)

    def test_check_with_no_passing_profile_suggests_auto_or_manual(self):
        self.store_with_profiles()
        code, out = self.check(Scene(["missed"] * 40))
        self.assertEqual(code, 1)
        self.assertIn("day: failed", out)
        self.assertIn("night: failed", out)
        self.assertIn("calibrate.py auto", out)
        self.assertIn("calibrate.py manual", out)

    def test_check_of_an_unknown_profile_says_so(self):
        self.store_with_profiles()
        code, out = self.check(Scene([]), "evening")
        self.assertEqual(code, 2)
        self.assertIn("No profile named evening", out)


CAMERA = {cv2.CAP_PROP_BACKLIGHT: 1.0, cv2.CAP_PROP_EXPOSURE: -6.0}


class AutoCommandTest(CalibrateCase):
    def auto(self, scene, *args, stop_at=None):
        def window(gesture_hand="Right", title=None):
            def show(frame, picture, prompt, lines):
                if stop_at is not None and frame.index >= stop_at:
                    return False
                scene.notice(prompt)
                return True
            return show

        with mock.patch.object(calibrate, "open_camera", return_value=scene.capture), \
                mock.patch.object(calibrate, "make_tracker", return_value=scene.tracker), \
                mock.patch.object(calibrate, "make_check_window", window), \
                mock.patch.object(calibrate, "clock", scene.clock):
            return self.main("auto", *args)

    def test_auto_finds_the_setting_that_works_and_saves_it_verified(self):
        scene = Scene([found_with_backlight_off] * 80, props=CAMERA)
        code, out = self.auto(scene, "day")
        self.assertEqual(code, 0, out)
        self.assertIn("Calibration 1/7: camera as it is", out)
        self.assertIn("Calibration 2/7: backlight compensation off", out)
        profile = ProfileStore(self.profiles).load().get("day")
        self.assertEqual(profile.source, "auto")
        self.assertEqual(profile.settings["backlight"], 0.0)
        self.assertTrue(profile.verification.passed)
        self.assertEqual(profile.verification.counted, VERIFY_RAISES)
        self.assertIn("Saved profile day (passed", out)
        self.assertEqual(scene.capture.props[cv2.CAP_PROP_BACKLIGHT], 1.0)
        record = read_run(next(self.runs.iterdir()))
        self.assertEqual(record.parts[0].name, "baseline")
        self.assertEqual(record.parts[-1].name, "verify")
        self.assertTrue(record.verdict["passed"])
        self.assertFalse(record.interrupted)

    def test_every_part_of_an_auto_run_can_be_recomputed(self):
        scene = Scene([found_with_backlight_off] * 80, props=CAMERA)
        code, out = self.auto(scene, "day")
        self.assertEqual(code, 0, out)
        record = read_run(next(self.runs.iterdir()))
        live = [line.strip() for line in out.splitlines() if line.startswith("  ")]
        for part, line in zip(record.parts[:-1], live):
            recomputed = replay_prompts(part.frames, part.events, CHECK_RAISES).verdict()
            self.assertTrue(line.startswith(describe_verdict(recomputed)), (part.name, line))
        verify = replay_prompts(record.parts[-1].frames, record.parts[-1].events, VERIFY_RAISES).verdict()
        self.assertEqual(asdict(verify), record.verdict)
        self.assertGreater(record.parts[1].frames[0].t, 1.0)

    def test_auto_saves_nothing_when_no_configuration_passes(self):
        scene = Scene(["missed"] * 80, props=CAMERA)
        code, out = self.auto(scene, "evening-room")
        self.assertEqual(code, 1)
        self.assertNotIn("evening-room", ProfileStore(self.profiles).load().names())
        self.assertRegex(out, r"Calibration 6/7: .*gain 33\n")
        (closest,) = [line for line in out.splitlines() if line.startswith("No configuration passed")]
        self.assertIn("Closest:", closest)
        self.assertIn("'exposure_auto':", closest)
        self.assertIn("curtain, lamp", out)
        self.assertEqual(scene.capture.props[cv2.CAP_PROP_GAIN], 0.0)
        self.assertNotIn("verify", [p.name for p in read_run(next(self.runs.iterdir())).parts])

    def test_a_failed_verification_saves_nothing(self):
        actions = ["found"] * 5 * 5 + ["late"] * 10
        scene = Scene(actions, props=CAMERA)
        code, out = self.auto(scene, "day")
        self.assertEqual(code, 1, out)
        self.assertIn("Verification: failed: 10 of 10 raises missed", out)
        self.assertEqual(ProfileStore(self.profiles).load().names(), [])

    def test_interrupted_auto_writes_no_profile_and_restores(self):
        scene = Scene([found_with_backlight_off] * 80, props=CAMERA)
        code, out = self.auto(scene, "day", stop_at=200)
        self.assertEqual(code, 1)
        self.assertIn("Calibration stopped: no profile written", out)
        self.assertEqual(ProfileStore(self.profiles).load().names(), [])
        self.assertEqual(scene.capture.props[cv2.CAP_PROP_BACKLIGHT], 1.0)
        self.assertTrue(read_run(next(self.runs.iterdir())).interrupted)

    def test_auto_refuses_a_bad_name_before_the_camera_opens(self):
        scene = Scene([])
        code, out = self.auto(scene, "Day Light")
        self.assertEqual(code, 2)
        self.assertIn("lowercase letters, digits and hyphens", out)
        self.assertEqual(scene.capture.calls, [])


class RecomputeCommandTest(CalibrateCase):
    auto = AutoCommandTest.auto

    def test_recompute_reports_each_part_matching_the_live_verdict(self):
        scene = Scene([found_with_backlight_off] * 80, props=CAMERA)
        self.auto(scene, "day")
        folder = next(self.runs.iterdir())
        code, out = self.main("recompute", str(folder))
        self.assertEqual(code, 0, out)
        self.assertIn("baseline: failed: 5 of 5 raises missed (5 no raise seen) (same as live)", out)
        self.assertIn("verify: passed (p95 72 ms, 10 raises) (same as live)", out)
        self.assertIn("All recomputed verdicts match the live ones.", out)

    def test_recompute_flags_a_verdict_that_differs(self):
        scene = Scene(["found"] * 80, props=CAMERA)
        self.auto(scene, "day")
        folder = next(self.runs.iterdir())
        events = folder / "events.jsonl"
        records = [json.loads(line) for line in events.read_text(encoding="utf-8").splitlines()]
        for record in records:
            if record["part"] == "verify" and record["type"] == "done":
                record["verdict"]["p95_ms"] = 199.0
        events.write_text("".join(json.dumps(record) + "\n" for record in records), encoding="utf-8")
        code, out = self.main("recompute", str(folder))
        self.assertEqual(code, 1, out)
        self.assertIn("verify: passed (p95 72 ms, 10 raises) (live: passed (p95 199 ms, 10 raises))", out)

    def test_recompute_reports_a_stopped_part(self):
        scene = Scene([found_with_backlight_off] * 80, props=CAMERA)
        self.auto(scene, "day", stop_at=200)
        code, out = self.main("recompute", str(next(self.runs.iterdir())))
        self.assertEqual(code, 0, out)
        self.assertIn("stopped before the end", out)
