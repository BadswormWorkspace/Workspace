"""The pinned MediaPipe Hand Landmarker model: source, size, SHA-256 and download."""

from __future__ import annotations

import hashlib
import os
import urllib.request
from pathlib import Path

MODEL_FILENAME = "hand_landmarker.task"
# Link given by the official Hand Landmarker guide, pinned to a repository commit.
MODEL_URL = (
    "https://huggingface.co/litert-community/MediaPipe-HandLandmarker-Full/resolve/"
    "74806d5014cdd5bd6ce94a80a0e4e93ae4cf2f9b/hand_landmarker.task"
)
# Google's versioned bucket path; it serves the same bytes.
MODEL_MIRROR_URL = (
    "https://storage.googleapis.com/mediapipe-models/hand_landmarker/"
    "hand_landmarker/float16/1/hand_landmarker.task"
)
MODEL_SIZE = 7_819_105
MODEL_SHA256 = "fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1"

TRACKER_DIR = Path(__file__).resolve().parent.parent
DEFAULT_MODEL_PATH = TRACKER_DIR / "models" / MODEL_FILENAME

_CHUNK = 1 << 20


class ModelFileError(Exception):
    """The model file is missing or is not the pinned file."""


def sha256_of(path: Path) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(_CHUNK), b""):
            digest.update(chunk)
    return digest.hexdigest()


def verify_model(
    path: Path | str = DEFAULT_MODEL_PATH,
    expected_sha256: str = MODEL_SHA256,
    expected_size: int = MODEL_SIZE,
) -> Path:
    """Return the path if it holds the pinned model; raise ModelFileError otherwise."""
    path = Path(path)
    if not path.is_file():
        raise ModelFileError(
            f"Model file not found: {path}. Run fetch_model.py to download it."
        )
    size = path.stat().st_size
    if size != expected_size:
        raise ModelFileError(
            f"Model file {path} has size {size} bytes; expected {expected_size}."
        )
    digest = sha256_of(path)
    if digest != expected_sha256:
        raise ModelFileError(
            f"Model file {path} has SHA-256 {digest}; expected {expected_sha256}."
        )
    return path


def download_model(
    url: str,
    dest: Path | str,
    expected_sha256: str = MODEL_SHA256,
    expected_size: int = MODEL_SIZE,
) -> Path:
    """Download url to dest, keeping the file only if its size and SHA-256 match."""
    dest = Path(dest)
    dest.parent.mkdir(parents=True, exist_ok=True)
    partial = dest.with_name(dest.name + ".part")
    try:
        with urllib.request.urlopen(url, timeout=60) as response, open(partial, "wb") as out:
            for chunk in iter(lambda: response.read(_CHUNK), b""):
                out.write(chunk)
        verify_model(partial, expected_sha256, expected_size)
        os.replace(partial, dest)
    finally:
        if partial.exists():
            partial.unlink()
    return dest
