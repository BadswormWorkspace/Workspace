"""A simulated webcam, hand tracker and owner for end-to-end tests.

Time runs on a fake clock at 14 fps: each read is one frame. The owner sees
the prompts (through notice) and answers each "Raise your hand" with the
next action: found (the bottom band changes for three frames and the hand is
found at the bottom edge in the second), late (the same, found higher up),
missed (the band changes, no hand is found) or none. An action can also be a
function of the camera's settings, returning one of those. The hand goes
down when the prompt ends.
"""

from __future__ import annotations

import numpy as np

from tests.helpers import FakeCapture, make_hand_at

FPS = 14.0
REACTION_FRAMES = 8


class Scene:
    def __init__(self, actions, frames: int = 20000, props=None) -> None:
        self.actions = list(actions)
        self.capture = SceneCapture(self, frames, props)
        self.tracker = SceneTracker(self)
        self.reads = 0
        self.burst: set[int] = set()
        self.hand_from: int | None = None
        self.hand_y = 1.0
        self.prompting = False
        self.prompts = 0
        self._level = 0

    def clock(self) -> float:
        return self.reads / FPS

    @property
    def index(self) -> int:
        return self.reads - 1

    def notice(self, prompt: str | None) -> None:
        raising = bool(prompt) and prompt.startswith("Raise")
        if raising and not self.prompting:
            self.prompts += 1
            action = self.actions.pop(0) if self.actions else "none"
            if callable(action):
                action = action(self.capture)
            start = self.index + REACTION_FRAMES
            if action in ("found", "late", "missed"):
                self.burst |= {start, start + 1, start + 2}
            if action in ("found", "late"):
                self.hand_from = start + 1
                self.hand_y = 0.8 if action == "late" else 1.0
        if not raising:
            self.hand_from = None
        self.prompting = raising

    def picture(self) -> np.ndarray:
        image = np.zeros((48, 64, 3), dtype=np.uint8)
        image[0, 0] = self.index % 256
        image[0, 1] = (self.index // 256) % 256
        if self.index in self.burst:
            self._level = 200 - self._level
        image[-15:] = self._level
        return image

    def hands(self) -> list:
        if self.hand_from is not None and self.index >= self.hand_from:
            return [make_hand_at(self.hand_y, rng=np.random.default_rng(self.index))]
        return []


class SceneCapture(FakeCapture):
    def __init__(self, scene: Scene, frames: int, props=None) -> None:
        super().__init__(props)
        self.scene = scene
        self.frames_left = frames

    def read(self):
        if self.frames_left <= 0:
            return False, None
        self.frames_left -= 1
        self.scene.reads += 1
        return True, self.scene.picture()


class SceneTracker:
    def __init__(self, scene: Scene) -> None:
        self.scene = scene
        self.closed = False

    def detect(self, frame_bgr, timestamp_ms):
        return self.scene.hands()

    def close(self) -> None:
        self.closed = True
