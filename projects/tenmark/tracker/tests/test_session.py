"""Tests for the JSON-lines session format."""

import json
import tempfile
import unittest
from pathlib import Path

import numpy as np

from tenmark_tracker.session import (
    FORMAT,
    VERSION,
    SessionFormatError,
    SessionWriter,
    read_session,
)
from tests.helpers import assert_same_frames, make_frame, make_hand

HEADER = {"frame": {"width": 640, "height": 480}, "labels": {"symbol": "none"}}


class SessionRoundTripTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = Path(self.tmp.name) / "session.jsonl"

    def tearDown(self):
        self.tmp.cleanup()

    def test_frames_read_back_exactly_as_written(self):
        rng = np.random.default_rng(7)
        frames = [
            make_frame(0),
            make_frame(1, [make_hand(rng, "Right")], edge=0.125),
            make_frame(2, [make_hand(rng, "Right"), make_hand(rng, "Left")], t=0.1428571),
        ]
        with SessionWriter(self.path, HEADER) as writer:
            for frame in frames:
                writer.write(frame)
        session = read_session(self.path)
        assert_same_frames(self, frames, session.frames)
        self.assertFalse(session.truncated)

    def test_header_carries_format_version_and_given_fields(self):
        with SessionWriter(self.path, HEADER):
            pass
        first = json.loads(self.path.read_text(encoding="utf-8").splitlines()[0])
        self.assertEqual((first["type"], first["format"], first["version"]), ("session", FORMAT, VERSION))
        session = read_session(self.path)
        self.assertEqual(session.header["labels"], {"symbol": "none"})
        self.assertEqual(session.frame_size, (640, 480))

    def test_refuses_to_overwrite_an_existing_session(self):
        self.path.write_text("keep me\n", encoding="utf-8")
        with self.assertRaises(FileExistsError):
            SessionWriter(self.path, HEADER)
        self.assertEqual(self.path.read_text(encoding="utf-8"), "keep me\n")

    def test_header_needs_the_frame_size(self):
        with self.assertRaises(ValueError):
            SessionWriter(self.path, {"labels": {}})

    def test_a_file_of_another_format_is_refused_at_line_1(self):
        self.path.write_text(json.dumps({"type": "session", "format": "other", "version": 1}) + "\n", encoding="utf-8")
        with self.assertRaises(SessionFormatError) as caught:
            read_session(self.path)
        self.assertIn("line 1", str(caught.exception))

    def test_a_hand_without_21_landmarks_is_refused_with_its_line(self):
        rng = np.random.default_rng(1)
        with SessionWriter(self.path, HEADER) as writer:
            writer.write(make_frame(0, [make_hand(rng)]))
        lines = self.path.read_text(encoding="utf-8").splitlines()
        broken = json.loads(lines[1])
        broken["hands"][0]["landmarks"] = broken["hands"][0]["landmarks"][:20]
        self.path.write_text(lines[0] + "\n" + json.dumps(broken) + "\n", encoding="utf-8")
        with self.assertRaises(SessionFormatError) as caught:
            read_session(self.path)
        self.assertIn("line 2", str(caught.exception))

    def test_a_cut_off_last_line_is_dropped_and_reported(self):
        rng = np.random.default_rng(2)
        frames = [make_frame(0, [make_hand(rng)]), make_frame(1, [make_hand(rng)])]
        with SessionWriter(self.path, HEADER) as writer:
            for frame in frames:
                writer.write(frame)
        text = self.path.read_text(encoding="utf-8")
        self.path.write_text(text[: len(text) - 40], encoding="utf-8")
        session = read_session(self.path)
        assert_same_frames(self, frames[:1], session.frames)
        self.assertTrue(session.truncated)


if __name__ == "__main__":
    unittest.main()
