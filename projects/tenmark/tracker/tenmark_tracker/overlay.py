"""Drawing hand skeletons and status text on the preview.

The preview is mirrored so the owner sees it like a mirror; landmarks stay
unmirrored and only their drawing position is flipped.
"""

from __future__ import annotations

import cv2
import numpy as np

from tenmark_tracker.hands import HAND_CONNECTIONS, TrackedHand, hand_role

COLORS = {"gesture": (90, 220, 90), "other": (40, 170, 255)}  # BGR
TEXT_COLOR = (240, 240, 240)
FONT = cv2.FONT_HERSHEY_SIMPLEX


def to_pixels(landmarks: np.ndarray, width: int, height: int, mirrored: bool = True) -> np.ndarray:
    x = np.asarray(landmarks[:, 0], dtype=np.float64)
    if mirrored:
        x = 1.0 - x
    y = np.asarray(landmarks[:, 1], dtype=np.float64)
    return np.column_stack([np.rint(x * width), np.rint(y * height)]).astype(int)


def _text(canvas: np.ndarray, text: str, origin: tuple[int, int], color, scale: float = 0.6) -> None:
    cv2.putText(canvas, text, origin, FONT, scale, (0, 0, 0), 4, cv2.LINE_AA)
    cv2.putText(canvas, text, origin, FONT, scale, color, 1, cv2.LINE_AA)


def draw_hands(
    canvas: np.ndarray, hands: list[TrackedHand], gesture_hand: str = "Right", mirrored: bool = True
) -> None:
    height, width = canvas.shape[:2]
    for hand in hands:
        color = COLORS[hand_role(hand.handedness, gesture_hand)]
        points = to_pixels(hand.landmarks, width, height, mirrored)
        for a, b in HAND_CONNECTIONS:
            cv2.line(canvas, tuple(points[a]), tuple(points[b]), color, 2, cv2.LINE_AA)
        for point in points:
            cv2.circle(canvas, tuple(point), 4, color, -1, cv2.LINE_AA)
        x, y = points[0]
        label_x = int(np.clip(x - 40, 4, max(4, width - 140)))
        label_y = int(np.clip(y + 28, 20, height - 6))
        _text(canvas, f"{hand.handedness} {hand.score:.2f}", (label_x, label_y), color)


def draw_status(canvas: np.ndarray, lines: list[str]) -> None:
    for row, line in enumerate(lines):
        _text(canvas, line, (12, 28 + row * 26), TEXT_COLOR, 0.65)


def draw_prompt(canvas: np.ndarray, text: str) -> None:
    """Large instruction text on a dark band across the middle of the preview."""
    height, width = canvas.shape[:2]
    scale, thickness = 0.9, 2
    lines = [text]
    if cv2.getTextSize(text, FONT, scale, thickness)[0][0] > width - 24 and " " in text:
        words = text.split(" ")
        half = len(words) // 2
        lines = [" ".join(words[:half]), " ".join(words[half:])]
    line_height = 40
    top = height // 2 - len(lines) * line_height // 2 - 12
    bottom = height // 2 + len(lines) * line_height // 2 + 12
    band = canvas[top:bottom]
    band[:] = (band * 0.25).astype(canvas.dtype)
    for row, line in enumerate(lines):
        (line_width, _), _ = cv2.getTextSize(line, FONT, scale, thickness)
        x = max(8, (width - line_width) // 2)
        y = top + 12 + (row + 1) * line_height - 10
        cv2.putText(canvas, line, (x, y), FONT, scale, (0, 0, 0), thickness + 3, cv2.LINE_AA)
        cv2.putText(canvas, line, (x, y), FONT, scale, (255, 255, 255), thickness, cv2.LINE_AA)
