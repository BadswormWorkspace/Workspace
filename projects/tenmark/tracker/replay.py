"""Stage 1 replayer: draws a recorded session again, without the camera.

Shows the recorded hands on a plain background, mirrored like the live view
and paced by the recorded times, then prints the same summary and raise delays
as the live view. Only landmarks are recorded, so there is no camera image.

Usage:
    .venv\\Scripts\\python replay.py SESSION.jsonl [--speed 1.0] [--no-window]

In the window, space pauses and q or Esc stops.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import cv2
import numpy as np

from tenmark_tracker.overlay import draw_hands, draw_status
from tenmark_tracker.report import describe_recording
from tenmark_tracker.session import Session, SessionFormatError, read_session

WINDOW_TITLE = "Tenmark replay (space pauses, q or Esc stops)"
BACKGROUND = 32


def describe_header(path: Path, session: Session) -> list[str]:
    header = session.header
    width, height = session.frame_size
    labels = ", ".join(f"{k}={v}" for k, v in (header.get("labels") or {}).items()) or "none"
    lines = [
        f"Replay {path.name}: recorded {header.get('created', 'unknown')}, frame {width}x{height}, "
        f"gesture hand {header.get('gesture_hand', 'unknown')}, labels {labels}"
    ]
    if session.truncated:
        lines.append("Note: the last line was cut off (the recorder stopped mid-write) and was skipped")
    return lines


def show(path: Path, session: Session, speed: float) -> None:
    width, height = session.frame_size
    gesture_hand = session.header.get("gesture_hand", "Right")
    background = np.full((height, width, 3), BACKGROUND, dtype=np.uint8)
    frames = session.frames
    try:
        for i, frame in enumerate(frames):
            canvas = background.copy()
            draw_hands(canvas, list(frame.hands), gesture_hand)
            draw_status(canvas, [
                f"replay {path.name}",
                f"frame {frame.index}  t {frame.t:.2f} s  hands {len(frame.hands)}",
                f"tracker {frame.proc_ms:.0f} ms when recorded",
            ])
            cv2.imshow(WINDOW_TITLE, canvas)
            gap_s = (frames[i + 1].t - frame.t) if i + 1 < len(frames) else 0.5
            key = cv2.waitKey(max(1, int(round(gap_s * 1000 / speed)))) & 0xFF
            if key == ord(" "):
                key = 0
                while key not in (ord(" "), ord("q"), 27):
                    key = cv2.waitKey(50) & 0xFF
                    if cv2.getWindowProperty(WINDOW_TITLE, cv2.WND_PROP_VISIBLE) < 1:
                        return
            if key in (ord("q"), 27) or cv2.getWindowProperty(WINDOW_TITLE, cv2.WND_PROP_VISIBLE) < 1:
                return
    finally:
        cv2.destroyAllWindows()


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Replay a Tenmark landmark session.")
    parser.add_argument("session", type=Path, help="a .jsonl session from live_view.py --record")
    parser.add_argument("--speed", type=float, default=1.0, help="playback speed (default 1.0)")
    parser.add_argument("--no-window", action="store_true", help="print the reports only")
    args = parser.parse_args(argv)
    if args.speed <= 0:
        parser.error("--speed must be positive")
    try:
        session = read_session(args.session)
    except (OSError, SessionFormatError) as error:
        print(f"FAILED: {error}")
        return 1
    for line in describe_header(args.session, session):
        print(line)
    if not args.no_window:
        show(args.session, session, args.speed)
    for line in describe_recording(session.frames):
        print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
