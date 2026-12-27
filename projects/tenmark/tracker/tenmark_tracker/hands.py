"""Hand values shared by the tracker, the recorder and the replayer.

This module does not import MediaPipe, so recordings can be read and replayed
without loading it.
"""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np

LANDMARK_COUNT = 21

# Bones of the 21-point hand: wrist 0; thumb 1-4; index 5-8; middle 9-12;
# ring 13-16; little finger 17-20; plus the knuckle line across the palm.
HAND_CONNECTIONS = (
    (0, 1), (1, 2), (2, 3), (3, 4),
    (0, 5), (5, 6), (6, 7), (7, 8),
    (9, 10), (10, 11), (11, 12),
    (13, 14), (14, 15), (15, 16),
    (0, 17), (17, 18), (18, 19), (19, 20),
    (5, 9), (9, 13), (13, 17),
)


@dataclass(frozen=True)
class TrackedHand:
    """One hand in one frame.

    handedness is "Left" or "Right" for the subject's own hand, given an
    unmirrored frame. landmarks holds normalized image x, y and a relative z;
    world_landmarks holds metres around the hand's centre. Both are (21, 3)
    float32 arrays.
    """

    handedness: str
    score: float
    landmarks: np.ndarray
    world_landmarks: np.ndarray


def hand_role(handedness: str, gesture_hand: str) -> str:
    """"gesture" for the hand that holds the mouse and gestures, else "other"."""
    return "gesture" if handedness == gesture_hand else "other"
