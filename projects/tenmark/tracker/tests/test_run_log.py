"""Tests for the calibration run folders: recordings per part plus events."""

import tempfile
import unittest
from dataclasses import asdict
from datetime import datetime
from pathlib import Path

import numpy as np

from tenmark_tracker.prompts import Verdict
from tenmark_tracker.run_log import RecordedPrompts, RunLog, read_run
from tenmark_tracker.session import read_session
from tests.helpers import assert_same_frames, make_frame, make_hand_at

NOW = datetime(2026, 12, 26, 10, 0, 0)
HEADER = {"frame": {"width": 640, "height": 480}, "camera": {"index": 0}}


class RunLogTest(unittest.TestCase):
    def setUp(self):
        self._dir = tempfile.TemporaryDirectory()
        self.root = Path(self._dir.name)

    def tearDown(self):
        self._dir.cleanup()

    def test_parts_and_events_round_trip(self):
        log = RunLog(self.root, "check", "day", NOW)
        self.assertEqual(log.folder.name, "2026-12-26_10-00-00_check_day")
        frames = [make_frame(i, [make_hand_at(1.0, rng=np.random.default_rng(i))] if i % 2 else []) for i in range(4)]
        writer = log.start_part("day", {"gain": 0.0, "exposure_auto": 1.0}, HEADER)
        for frame in frames:
            writer.write(frame)
        log.event("day", {"type": "prompt", "frame": 1, "number": 1})
        verdict = Verdict(passed=True, reason="passed", counted=5, missed=0, p95_ms=120.0)
        log.close(verdict, interrupted=False)

        record = read_run(log.folder)
        (part,) = record.parts
        self.assertEqual(part.name, "day")
        self.assertEqual(part.settings, {"gain": 0.0, "exposure_auto": 1.0})
        assert_same_frames(self, frames, part.frames)
        self.assertEqual(part.events, [{"type": "prompt", "frame": 1, "number": 1}])
        self.assertEqual(record.verdict, asdict(verdict))
        self.assertFalse(record.interrupted)

    def test_part_recordings_carry_labels_and_settings(self):
        log = RunLog(self.root, "auto", "evening-room", NOW)
        log.start_part("exposure-7", {"exposure": -7.0}, HEADER).close()
        header = read_session(log.folder / "exposure-7.jsonl").header
        self.assertEqual(header["labels"], {"task": "auto", "profile": "evening-room", "config": "exposure-7"})
        self.assertEqual(header["calibration"], {"part": "exposure-7", "settings": {"exposure": -7.0}})
        self.assertEqual(header["camera"], {"index": 0})

    def test_an_interrupted_run_is_marked(self):
        log = RunLog(self.root, "verification", "day", NOW)
        log.start_part("verify", {}, HEADER).close()
        log.close(None, interrupted=True)
        record = read_run(log.folder)
        self.assertTrue(record.interrupted)
        self.assertIsNone(record.verdict)

    def test_a_run_that_never_closed_reads_as_interrupted(self):
        log = RunLog(self.root, "check", None, NOW)
        self.assertEqual(log.folder.name, "2026-12-26_10-00-00_check_none")
        log.start_part("day", {}, HEADER).close()
        self.assertTrue(read_run(log.folder).interrupted)

    def test_recorded_prompts_write_frames_and_events(self):
        log = RunLog(self.root, "verification", "day", NOW)
        part = RecordedPrompts(log, "verify", {"gain": 0.0}, HEADER, needed=5)
        frames = [make_frame(i) for i in range(int(3 * 14))]
        events = [e for frame in frames for e in part.update(frame)]
        part.close()
        log.close(None, interrupted=True)
        self.assertEqual(events[0]["type"], "prompt")
        (record,) = read_run(log.folder).parts
        assert_same_frames(self, frames, record.frames)
        self.assertEqual(record.events, events)
        self.assertEqual(part.runner.state, "prompt")

    def test_a_part_name_is_used_once(self):
        log = RunLog(self.root, "check", "day", NOW)
        log.start_part("day", {}, HEADER).close()
        with self.assertRaises(ValueError):
            log.start_part("day", {}, HEADER)


if __name__ == "__main__":
    unittest.main()
