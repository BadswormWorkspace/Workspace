"""Shared test helpers: synthetic hands and frames with MediaPipe-like float32 values."""

from __future__ import annotations

import numpy as np

from tenmark_tracker.hands import TrackedHand
from tenmark_tracker.session import Frame


def make_hand(rng: np.random.Generator, handedness: str = "Right") -> TrackedHand:
    landmarks = rng.uniform(0.2, 0.8, size=(21, 3)).astype(np.float32)
    landmarks[:, 2] = rng.uniform(-0.1, 0.1, size=21).astype(np.float32)
    world = rng.uniform(-0.08, 0.08, size=(21, 3)).astype(np.float32)
    score = float(np.float32(rng.uniform(0.5, 1.0)))
    return TrackedHand(handedness=handedness, score=score, landmarks=landmarks, world_landmarks=world)


def make_frame(index: int, hands=(), t: float | None = None, edge: float = 0.0) -> Frame:
    t = index / 14.0 if t is None else t
    return Frame(
        index=index, t=t, timestamp_ms=int(round(t * 1000)), proc_ms=12.5,
        edge_motion=edge, hands=tuple(hands),
    )


def assert_same_hands(test, expected, actual) -> None:
    test.assertEqual(len(expected), len(actual))
    for a, b in zip(expected, actual):
        test.assertEqual(a.handedness, b.handedness)
        test.assertEqual(a.score, b.score)
        test.assertEqual(b.landmarks.dtype, np.float32)
        test.assertTrue(np.array_equal(a.landmarks, b.landmarks))
        test.assertTrue(np.array_equal(a.world_landmarks, b.world_landmarks))


def assert_same_frames(test, expected, actual) -> None:
    test.assertEqual(len(expected), len(actual))
    for a, b in zip(expected, actual):
        test.assertEqual(
            (a.index, a.t, a.timestamp_ms, a.proc_ms, a.edge_motion),
            (b.index, b.t, b.timestamp_ms, b.proc_ms, b.edge_motion),
        )
        assert_same_hands(test, a.hands, b.hands)


def make_hand_at(lowest_y: float, handedness: str = "Right", rng: np.random.Generator | None = None) -> TrackedHand:
    """A hand whose largest landmark y (its lowest point in the image) is lowest_y."""
    rng = np.random.default_rng(0) if rng is None else rng
    hand = make_hand(rng, handedness)
    landmarks = hand.landmarks.copy()
    landmarks[:, 1] = rng.uniform(lowest_y - 0.4, lowest_y, size=21).astype(np.float32)
    landmarks[0, 1] = np.float32(lowest_y)
    return TrackedHand(handedness=handedness, score=hand.score, landmarks=landmarks, world_landmarks=hand.world_landmarks)


class FakeCapture:
    """A webcam stand-in: settings in a dict, some refused or misread, frames on demand.

    read() gives `frames` distinct small images, then failed reads.
    """

    def __init__(self, props=None, refuse=(), misread=None, frames=0):
        from tenmark_tracker.camera_settings import SETTING_PROPS

        self.props = {prop: 0.0 for prop in SETTING_PROPS.values()}
        self.props.update(props or {})
        self.refuse = set(refuse)
        self.misread = dict(misread or {})
        self.calls = []
        self.frames_left = frames
        self.released = False

    def get(self, prop):
        return self.misread.get(prop, self.props.get(prop, -1.0))

    def set(self, prop, value):
        self.calls.append((prop, value))
        if prop in self.refuse:
            return False
        self.props[prop] = value
        return True

    def read(self):
        if self.frames_left <= 0:
            return False, None
        self.frames_left -= 1
        return True, np.full((48, 64, 3), self.frames_left % 250, dtype=np.uint8)

    def release(self):
        self.released = True


class NoHandsTracker:
    def detect(self, frame_bgr, timestamp_ms):
        return []

    def close(self):
        pass
