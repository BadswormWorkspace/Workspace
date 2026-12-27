"""Motion in the entry band: the bottom of the frame, where raised hands enter.

The owner's hands rest below the frame and come up into it. For each frame,
EdgeMotion returns the fraction of pixels in the bottom band that changed
clearly since the previous frame. Only this number is kept; frames are not.
"""

from __future__ import annotations

import cv2
import numpy as np

BAND_FRACTION = 0.2
WORK_SIZE = (160, 120)
PIXEL_THRESHOLD = 25


class EdgeMotion:
    def __init__(
        self,
        band_fraction: float = BAND_FRACTION,
        work_size: tuple[int, int] = WORK_SIZE,
        pixel_threshold: int = PIXEL_THRESHOLD,
    ) -> None:
        self._band_start = int(round(work_size[1] * (1 - band_fraction)))
        self._work_size = work_size
        self._pixel_threshold = pixel_threshold
        self._previous: np.ndarray | None = None

    def update(self, frame_bgr: np.ndarray) -> float:
        gray = cv2.cvtColor(frame_bgr, cv2.COLOR_BGR2GRAY)
        small = cv2.resize(gray, self._work_size, interpolation=cv2.INTER_AREA)
        band = small[self._band_start:]
        previous, self._previous = self._previous, band
        if previous is None:
            return 0.0
        changed = cv2.absdiff(band, previous) > self._pixel_threshold
        return float(np.count_nonzero(changed)) / changed.size
