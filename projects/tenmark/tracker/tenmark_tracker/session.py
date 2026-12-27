"""Recorded sessions: one JSON object per line, landmarks only, never images.

Line 1 is the session header:
    {"type": "session", "format": "tenmark-landmarks", "version": 1,
     "frame": {"width": 640, "height": 480}, ...other fields...}
Every other line is one processed camera frame:
    {"type": "frame", "index": 0, "t": 0.0, "timestamp_ms": 0,
     "proc_ms": 12.5, "edge_motion": 0.0,
     "hands": [{"handedness": "Right", "score": 0.98,
                "landmarks": [[x, y, z], ... 21], "world_landmarks": [...]}]}

t is seconds from the first frame's arrival in the program. Floats are written
in full, so a replayed session gives exactly the values the live run had.
"""

from __future__ import annotations

import json
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np

from tenmark_tracker.hands import LANDMARK_COUNT, TrackedHand

FORMAT = "tenmark-landmarks"
VERSION = 1


class SessionFormatError(ValueError):
    """A session file does not follow the format."""


@dataclass(frozen=True)
class Frame:
    """One processed camera frame."""

    index: int
    t: float
    timestamp_ms: int
    proc_ms: float
    edge_motion: float
    hands: tuple[TrackedHand, ...]


@dataclass
class Session:
    header: dict
    frames: list[Frame] = field(default_factory=list)
    truncated: bool = False

    @property
    def frame_size(self) -> tuple[int, int]:
        size = self.header["frame"]
        return int(size["width"]), int(size["height"])


def _hand_to_dict(hand: TrackedHand) -> dict:
    return {
        "handedness": hand.handedness,
        "score": float(hand.score),
        "landmarks": np.asarray(hand.landmarks, dtype=np.float32).tolist(),
        "world_landmarks": np.asarray(hand.world_landmarks, dtype=np.float32).tolist(),
    }


def frame_to_dict(frame: Frame) -> dict:
    return {
        "type": "frame",
        "index": frame.index,
        "t": frame.t,
        "timestamp_ms": frame.timestamp_ms,
        "proc_ms": frame.proc_ms,
        "edge_motion": frame.edge_motion,
        "hands": [_hand_to_dict(hand) for hand in frame.hands],
    }


def _points(value, name: str) -> np.ndarray:
    points = np.asarray(value, dtype=np.float32)
    if points.shape != (LANDMARK_COUNT, 3):
        raise ValueError(f"{name} has shape {points.shape}, expected ({LANDMARK_COUNT}, 3)")
    return points


def frame_from_dict(data: dict) -> Frame:
    if data.get("type") != "frame":
        raise ValueError(f"expected a frame, found type {data.get('type')!r}")
    hands = tuple(
        TrackedHand(
            handedness=str(hand["handedness"]),
            score=float(hand["score"]),
            landmarks=_points(hand["landmarks"], "landmarks"),
            world_landmarks=_points(hand["world_landmarks"], "world_landmarks"),
        )
        for hand in data["hands"]
    )
    return Frame(
        index=int(data["index"]),
        t=float(data["t"]),
        timestamp_ms=int(data["timestamp_ms"]),
        proc_ms=float(data["proc_ms"]),
        edge_motion=float(data["edge_motion"]),
        hands=hands,
    )


class SessionWriter:
    """Writes a session line by line; refuses to overwrite an existing file."""

    def __init__(self, path: Path | str, header: dict) -> None:
        frame = header.get("frame") or {}
        if not {"width", "height"} <= set(frame):
            raise ValueError("The session header needs frame width and height")
        self.path = Path(path)
        self.path.parent.mkdir(parents=True, exist_ok=True)
        self._file = open(self.path, "x", encoding="utf-8", newline="\n")
        self._write({"type": "session", "format": FORMAT, "version": VERSION, **header})

    def _write(self, data: dict) -> None:
        self._file.write(json.dumps(data, separators=(",", ":")) + "\n")
        self._file.flush()

    def write(self, frame: Frame) -> None:
        self._write(frame_to_dict(frame))

    def close(self) -> None:
        self._file.close()

    def __enter__(self) -> "SessionWriter":
        return self

    def __exit__(self, *exc_info: object) -> None:
        self.close()


def read_session(path: Path | str) -> Session:
    """Read a session. A cut-off last line (the recorder stopped mid-write) is
    dropped and reported in Session.truncated; any other error is refused."""
    text = Path(path).read_text(encoding="utf-8")
    lines = text.split("\n")
    complete = text.endswith("\n")
    if complete:
        lines = lines[:-1]
    if not lines or not lines[0]:
        raise SessionFormatError(f"{path}: line 1: empty file")
    try:
        header = json.loads(lines[0])
    except json.JSONDecodeError as error:
        raise SessionFormatError(f"{path}: line 1: {error}") from error
    if (header.get("type"), header.get("format"), header.get("version")) != ("session", FORMAT, VERSION):
        raise SessionFormatError(
            f"{path}: line 1: not a {FORMAT} version {VERSION} session header"
        )
    session = Session(header=header)
    try:
        session.frame_size
    except (KeyError, TypeError, ValueError) as error:
        raise SessionFormatError(f"{path}: line 1: missing frame width and height") from error
    for number, line in enumerate(lines[1:], start=2):
        last = number == len(lines)
        try:
            session.frames.append(frame_from_dict(json.loads(line)))
        except json.JSONDecodeError as error:
            if last and not complete:
                session.truncated = True
                break
            raise SessionFormatError(f"{path}: line {number}: {error}") from error
        except (KeyError, TypeError, ValueError) as error:
            raise SessionFormatError(f"{path}: line {number}: {error}") from error
    return session
