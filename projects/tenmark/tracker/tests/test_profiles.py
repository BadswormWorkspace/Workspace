"""Tests for the light profile store."""

import json
import tempfile
import unittest
from pathlib import Path

from tenmark_tracker.profiles import (
    Profile,
    ProfileFormatError,
    ProfileStore,
    Verification,
    valid_name,
)

VERIFIED = Verification(passed=True, reason="passed", counted=10, missed=0, p95_ms=141.0, date="2026-12-26T10:00:00+01:00")


def profile(name="day", verification=VERIFIED, source="auto"):
    return Profile(name=name, settings={"backlight": 0.0, "exposure_auto": 1.0}, source=source,
                   created="2026-12-26T10:00:00+01:00", verification=verification)


class ProfileStoreTest(unittest.TestCase):
    def setUp(self):
        self._dir = tempfile.TemporaryDirectory()
        self.path = Path(self._dir.name) / "camera_profiles.json"

    def tearDown(self):
        self._dir.cleanup()

    def test_round_trip_keeps_every_field(self):
        store = ProfileStore(self.path).load()
        store.put(profile())
        store.put(profile("night", verification=None, source="manual"))
        store.mark_used("night")
        store.remember_original({"gain": 0.0, "exposure": -6.0})
        store.save()
        again = ProfileStore(self.path).load()
        self.assertEqual(again.get("day"), profile())
        self.assertEqual(again.get("night"), profile("night", verification=None, source="manual"))
        self.assertEqual(again.names(), ["day", "night"])
        self.assertEqual(again.last_used, "night")
        self.assertEqual(again.original, {"gain": 0.0, "exposure": -6.0})

    def test_missing_file_is_an_empty_store(self):
        store = ProfileStore(self.path).load()
        self.assertEqual(store.names(), [])
        self.assertIsNone(store.original)
        self.assertIsNone(store.last_used)

    def test_original_is_remembered_once(self):
        store = ProfileStore(self.path).load()
        store.remember_original({"gain": 0})
        store.remember_original({"gain": 9})
        self.assertEqual(store.original, {"gain": 0})

    def test_bad_names_are_refused(self):
        store = ProfileStore(self.path).load()
        for name in ["Day", "a b", "", "x" * 33, "-day"]:
            with self.subTest(name=name):
                self.assertFalse(valid_name(name))
                with self.assertRaises(ValueError):
                    store.put(profile(name))
        self.assertTrue(valid_name("evening-room"))

    def test_corrupt_file_names_the_file_and_is_not_overwritten(self):
        good = {"format": "tenmark-camera-profiles", "version": 1, "original": None, "last_used": None,
                "profiles": {"day": {"settings": {}, "source": "auto", "created": "x", "verification": None}}}
        no_settings = json.loads(json.dumps(good))
        del no_settings["profiles"]["day"]["settings"]
        cases = {
            "truncated": '{"format": "tenmark-camera-pro',
            "wrong format": json.dumps({**good, "format": "something-else"}),
            "no settings": json.dumps(no_settings),
        }
        for label, text in cases.items():
            with self.subTest(label):
                self.path.write_text(text, encoding="utf-8")
                with self.assertRaises(ProfileFormatError) as caught:
                    ProfileStore(self.path).load()
                self.assertIn(str(self.path), str(caught.exception))
                self.assertEqual(self.path.read_text(encoding="utf-8"), text)

    def test_delete_unknown_profile_raises_key_error(self):
        store = ProfileStore(self.path).load()
        with self.assertRaises(KeyError):
            store.delete("day")
        with self.assertRaises(KeyError):
            store.get("day")

    def test_deleting_the_last_used_profile_clears_it(self):
        store = ProfileStore(self.path).load()
        store.put(profile())
        store.mark_used("day")
        store.delete("day")
        self.assertIsNone(store.last_used)

    def test_save_leaves_no_temporary_file(self):
        store = ProfileStore(self.path).load()
        store.put(profile())
        store.save()
        self.assertEqual(sorted(p.name for p in self.path.parent.iterdir()), ["camera_profiles.json"])


if __name__ == "__main__":
    unittest.main()
