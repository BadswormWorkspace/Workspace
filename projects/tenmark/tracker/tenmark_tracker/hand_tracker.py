"""Adapter around the MediaPipe Hand Landmarker.

This is the only module that imports MediaPipe. The rest of the tracker works
with TrackedHand values (tenmark_tracker.hands), so a MediaPipe update or
replacement touches one place.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from mediapipe.python import Image, ImageFormat
from mediapipe.tasks.python import vision
from mediapipe.tasks.python.core.base_options import BaseOptions

from tenmark_tracker.hands import LANDMARK_COUNT, TrackedHand
from tenmark_tracker.model_file import DEFAULT_MODEL_PATH, verify_model

__all__ = ["HandTracker", "LANDMARK_COUNT", "TrackedHand"]

class HandTracker:
    """Tracks up to num_hands hands in consecutive video frames."""

    def __init__(
        self,
        model_path: Path | str = DEFAULT_MODEL_PATH,
        num_hands: int = 2,
        min_detection_confidence: float = 0.5,
        min_presence_confidence: float = 0.5,
        min_tracking_confidence: float = 0.5,
    ) -> None:
        path = verify_model(model_path)
        options = vision.HandLandmarkerOptions(
            base_options=BaseOptions(model_asset_path=str(path)),
            running_mode=vision.RunningMode.VIDEO,
            num_hands=num_hands,
            min_hand_detection_confidence=min_detection_confidence,
            min_hand_presence_confidence=min_presence_confidence,
            min_tracking_confidence=min_tracking_confidence,
        )
        self._landmarker = vision.HandLandmarker.create_from_options(options)

    def detect(self, frame_bgr: np.ndarray, timestamp_ms: int) -> list[TrackedHand]:
        """Track hands in an unmirrored BGR frame (as OpenCV delivers it).

        timestamp_ms must increase from one call to the next.
        """
        rgb = np.ascontiguousarray(frame_bgr[:, :, ::-1])
        image = Image(image_format=ImageFormat.SRGB, data=rgb)
        result = self._landmarker.detect_for_video(image, timestamp_ms)
        hands = []
        for categories, points, world_points in zip(
            result.handedness, result.hand_landmarks, result.hand_world_landmarks
        ):
            best = max(categories, key=lambda category: category.score)
            hands.append(
                TrackedHand(
                    handedness=best.category_name,
                    score=float(best.score),
                    landmarks=np.array([(p.x, p.y, p.z) for p in points], dtype=np.float32),
                    world_landmarks=np.array(
                        [(p.x, p.y, p.z) for p in world_points], dtype=np.float32
                    ),
                )
            )
        return hands

    def close(self) -> None:
        self._landmarker.close()

    def __enter__(self) -> "HandTracker":
        return self

    def __exit__(self, *exc_info: object) -> None:
        self.close()
