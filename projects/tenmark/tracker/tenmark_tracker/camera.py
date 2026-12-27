"""Opening the webcam with a chosen capture backend."""

from __future__ import annotations

import cv2
import numpy as np

# On the owner's PC DirectShow opens in about 1 s and repeats no frames; Media
# Foundation took about 11 s and repeated about half (evidence/m0-stage-0.md).
BACKENDS = {"auto": cv2.CAP_ANY, "msmf": cv2.CAP_MSMF, "dshow": cv2.CAP_DSHOW}
DEFAULT_BACKEND = "dshow"


class CameraError(RuntimeError):
    """The camera could not be opened."""


def open_camera(
    index: int,
    backend: str = DEFAULT_BACKEND,
    width: int | None = None,
    height: int | None = None,
    open_capture=cv2.VideoCapture,
):
    """Open camera index with backend; raise CameraError if it does not open."""
    capture = open_capture(index, BACKENDS[backend])
    if not capture.isOpened():
        capture.release()
        raise CameraError(f"Camera {index} ({backend}) did not open")
    if width:
        capture.set(cv2.CAP_PROP_FRAME_WIDTH, width)
    if height:
        capture.set(cv2.CAP_PROP_FRAME_HEIGHT, height)
    return capture


def is_repeat(previous: np.ndarray | None, frame: np.ndarray) -> bool:
    """True when frame is pixel-for-pixel the same as the previous frame."""
    return previous is not None and np.array_equal(previous, frame)
