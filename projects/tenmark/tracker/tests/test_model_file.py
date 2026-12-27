"""Tests for the pinned Hand Landmarker model file."""

import hashlib
import tempfile
import unittest
from pathlib import Path

from tenmark_tracker import model_file


class VerifyModelTest(unittest.TestCase):
    def test_accepts_the_pinned_model(self):
        path = model_file.verify_model(model_file.DEFAULT_MODEL_PATH)
        self.assertEqual(path, model_file.DEFAULT_MODEL_PATH)

    def test_missing_file_names_the_path_and_the_fix(self):
        with tempfile.TemporaryDirectory() as tmp:
            missing = Path(tmp) / "hand_landmarker.task"
            with self.assertRaises(model_file.ModelFileError) as ctx:
                model_file.verify_model(missing)
        self.assertIn(str(missing), str(ctx.exception))
        self.assertIn("fetch_model.py", str(ctx.exception))

    def test_rejects_a_file_with_the_wrong_size(self):
        with tempfile.TemporaryDirectory() as tmp:
            wrong = Path(tmp) / "hand_landmarker.task"
            wrong.write_bytes(b"not a model")
            with self.assertRaises(model_file.ModelFileError) as ctx:
                model_file.verify_model(wrong)
        self.assertIn("size", str(ctx.exception))

    def test_rejects_a_file_with_the_right_size_and_other_content(self):
        with tempfile.TemporaryDirectory() as tmp:
            wrong = Path(tmp) / "hand_landmarker.task"
            wrong.write_bytes(bytes(model_file.MODEL_SIZE))
            with self.assertRaises(model_file.ModelFileError) as ctx:
                model_file.verify_model(wrong)
        self.assertIn("SHA-256", str(ctx.exception))


class DownloadModelTest(unittest.TestCase):
    def test_keeps_a_download_whose_hash_matches(self):
        content = b"stand-in model bytes"
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "source.task"
            source.write_bytes(content)
            dest = Path(tmp) / "models" / "hand_landmarker.task"
            model_file.download_model(
                source.as_uri(),
                dest,
                expected_sha256=hashlib.sha256(content).hexdigest(),
                expected_size=len(content),
            )
            self.assertEqual(dest.read_bytes(), content)

    def test_discards_a_download_whose_hash_differs(self):
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "source.task"
            source.write_bytes(b"tampered bytes")
            dest = Path(tmp) / "models" / "hand_landmarker.task"
            with self.assertRaises(model_file.ModelFileError):
                model_file.download_model(
                    source.as_uri(),
                    dest,
                    expected_sha256=hashlib.sha256(b"original bytes").hexdigest(),
                    expected_size=len(b"tampered bytes"),
                )
            self.assertFalse(dest.exists())
            self.assertEqual(list(dest.parent.glob("*")), [])


if __name__ == "__main__":
    unittest.main()
