"""Per-hand features: the values the recognizers will read.

The first 63 values are the 21 image landmarks with the wrist at the origin,
x and z in units of the frame height (so a circle stays round), divided by the
wrist-to-middle-knuckle length: they describe the hand's shape wherever it is
and however close. The last 63 are the world landmarks in metres, unchanged.
"""

from __future__ import annotations

import numpy as np

from tenmark_tracker.hands import LANDMARK_COUNT, TrackedHand

FEATURE_SIZE = LANDMARK_COUNT * 3 * 2
WRIST, MIDDLE_KNUCKLE = 0, 9


def hand_features(hand: TrackedHand, aspect: float) -> np.ndarray:
    """Features for one hand; aspect is the frame's width divided by its height."""
    points = np.asarray(hand.landmarks, dtype=np.float64).copy()
    points[:, 0] *= aspect
    points[:, 2] *= aspect
    points -= points[WRIST]
    size = float(np.linalg.norm(points[MIDDLE_KNUCKLE]))
    if size < 1e-6:
        raise ValueError("The hand's wrist and middle knuckle coincide")
    world = np.asarray(hand.world_landmarks, dtype=np.float64)
    return np.concatenate([(points / size).ravel(), world.ravel()])
