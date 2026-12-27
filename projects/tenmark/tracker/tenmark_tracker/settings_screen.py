"""The manual settings screen: sliders for each webcam setting, live counts.

SettingsController holds the values and talks to the camera and the profile
store; it has no window, so it is tested on its own. LiveCounts turns the
live raises into the screen's status lines. SettingsWindow is the OpenCV
window: the mirrored preview with one trackbar per setting.
"""

from __future__ import annotations

from collections import deque
from datetime import datetime

import cv2
import numpy as np

from tenmark_tracker.camera_settings import (
    EXPOSURE_AUTO,
    SETTING_RANGES,
    apply_settings,
    read_settings,
    remember_camera,
    restore_camera,
)
from tenmark_tracker.live_raises import RaiseWatcher
from tenmark_tracker.overlay import draw_hands, draw_prompt, draw_status
from tenmark_tracker.profiles import Profile, ProfileStore
from tenmark_tracker.prompts import Verdict
from tenmark_tracker.session import Frame
from tenmark_tracker.timing import RollingRate

WINDOW_TITLE = "Tenmark settings"
KEYS = {ord("v"): "verify", ord("x"): "void", ord("s"): "save", ord("d"): "default", ord("q"): "quit", 27: "quit"}
HELP = "v verify  x void a prompt  s save  d original values  q quit"


class SettingsController:
    def __init__(self, capture, store: ProfileStore, profile: str, ranges=SETTING_RANGES,
                 apply=apply_settings, read=read_settings, on_change=None) -> None:
        self.capture = capture
        self._on_change = on_change
        self.store = store
        self.profile = profile
        self.ranges = ranges
        self._apply = apply
        self.version = 0
        self._verified = None
        remember_camera(capture, store)
        start = {**read(capture), EXPOSURE_AUTO: 1.0}
        self.not_applied: list[str] = []
        if profile in store.names():
            settings = store.get(profile).settings
            self.not_applied = apply(capture, settings)
            start.update(settings)
        self.values = {name: float(start[name]) for name in ranges if name in start}

    def set_value(self, name: str, value: float) -> bool:
        low, high, step = self.ranges[name]
        value = float(min(max(low + round((value - low) / step) * step, low), high))
        change = {name: value}
        if name == "exposure":
            change = {EXPOSURE_AUTO: 0.0, "exposure": value}
        elif name == EXPOSURE_AUTO and value < 0.5:
            change = {EXPOSURE_AUTO: 0.0, "exposure": self.values["exposure"]}
        refused = self._apply(self.capture, change)
        for key, applied in change.items():
            if key not in refused:
                self.values[key] = applied
        self.version += 1
        if self._on_change is not None:
            self._on_change(name, value, not refused)
        return not refused

    def changed_since_verification(self) -> dict[str, tuple[float, float]] | None:
        """Values that differ from the last verification's, as (verified, now); None without one."""
        if self._verified is None:
            return None
        verified = self._verified[0]
        return {name: (verified.get(name), value) for name, value in self.values.items() if verified.get(name) != value}

    def restore_original(self) -> dict:
        restore_camera(self.capture, self.store)
        self.values = {name: float(self.store.original.get(name, value)) for name, value in self.values.items()}
        self.version += 1
        return dict(self.values)

    def record_verification(self, verdict: Verdict, date: str) -> None:
        self._verified = (dict(self.values), verdict.to_verification(date))

    def save(self, now: datetime) -> Profile:
        verified = self._verified[1] if self._verified and self._verified[0] == self.values else None
        profile = Profile(self.profile, dict(self.values), "manual", now.isoformat(timespec="seconds"), verified)
        self.store.put(profile)
        self.store.save()
        return profile


class LiveCounts:
    """Raises seen and missed since the screen opened, the last delays and the frame rate."""

    def __init__(self) -> None:
        self._watcher = RaiseWatcher()
        self._rate = RollingRate()
        self._delays: deque[float] = deque(maxlen=10)
        self.fps: float | None = None
        self.seen = self.missed = self.high = 0

    def update(self, frame: Frame) -> None:
        self.fps = self._rate.add(frame.t) or self.fps
        for event in self._watcher.update(frame):
            if event.kind == "missed":
                self.missed += 1
                continue
            self.seen += 1
            if event.kind == "late":
                self.high += 1
            elif event.kind == "found":
                self._delays.append(event.delay_ms)

    def lines(self) -> list[str]:
        fps = f"fps {self.fps:.1f}" if self.fps else "fps -"
        first = f"{fps}  raises: seen {self.seen}  missed {self.missed}  found high {self.high}"
        if not self._delays:
            return [first, "delay: none measured yet"]
        p95 = float(np.percentile(list(self._delays), 95))
        return [first, f"delay: last {self._delays[-1]:.0f} ms  p95 of last {len(self._delays)} {p95:.0f} ms"]


class SettingsWindow:
    """The preview with one trackbar per setting; poll() returns the key's action."""

    def __init__(self, controller: SettingsController, gesture_hand: str = "Right") -> None:
        self.controller = controller
        self.gesture_hand = gesture_hand
        self._positions: dict[str, int] = {}
        cv2.namedWindow(WINDOW_TITLE, cv2.WINDOW_AUTOSIZE)
        for name, (low, high, step) in controller.ranges.items():
            if name not in controller.values:
                continue
            count = int(round((high - low) / step))
            cv2.createTrackbar(name, WINDOW_TITLE, self._position(name), count, lambda _position: None)
        self.sync()

    def _position(self, name: str) -> int:
        low, _, step = self.controller.ranges[name]
        return int(round((self.controller.values[name] - low) / step))

    def sync(self) -> None:
        for name in self.controller.values:
            position = self._position(name)
            cv2.setTrackbarPos(name, WINDOW_TITLE, position)
            self._positions[name] = position

    def poll(self, frame: Frame, picture, lines: list[str], prompt: str | None) -> str | None:
        for name in list(self._positions):
            position = cv2.getTrackbarPos(name, WINDOW_TITLE)
            if position != self._positions[name]:
                low, _, step = self.controller.ranges[name]
                self.controller.set_value(name, low + position * step)
                self.sync()
        preview = cv2.flip(picture, 1)
        draw_hands(preview, list(frame.hands), self.gesture_hand)
        draw_status(preview, lines + [HELP])
        if prompt:
            draw_prompt(preview, prompt)
        cv2.imshow(WINDOW_TITLE, preview)
        action = KEYS.get(cv2.waitKey(1) & 0xFF)
        if action is None and cv2.getWindowProperty(WINDOW_TITLE, cv2.WND_PROP_VISIBLE) < 1:
            return "quit"
        return action

    def close(self) -> None:
        cv2.destroyWindow(WINDOW_TITLE)
