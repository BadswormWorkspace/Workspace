"""Stage 0 environment check: versions, model and webcam frame rate.

Prints the Python and library versions, verifies and loads the Hand Landmarker
model, then opens the webcam and measures its frame rate. Frames are shown in a
mirrored preview window unless --no-window is given. Frames are never saved.
Exits with code 0 when the model loads and the camera delivers frames.

Usage:
    .venv\\Scripts\\python check_env.py [--camera 0] [--backend auto|msmf|dshow]
        [--seconds 10] [--width W --height H] [--no-window]

The default backend is DirectShow (dshow); see evidence/m0-stage-0.md.
"""

from __future__ import annotations

import argparse
import platform
import sys
import time
from importlib import metadata

import cv2
import numpy as np

from tenmark_tracker.camera import BACKENDS, DEFAULT_BACKEND, is_repeat
from tenmark_tracker.hand_tracker import HandTracker
from tenmark_tracker.model_file import (
    DEFAULT_MODEL_PATH,
    MODEL_SHA256,
    ModelFileError,
    verify_model,
)
from tenmark_tracker.timing import summarize_intervals

PACKAGES = ("mediapipe", "opencv-contrib-python", "numpy")
FIRST_FRAME_TIMEOUT_S = 10.0
WINDOW_TITLE = "Tenmark check (q or Esc to close)"


def print_versions() -> None:
    print(f"Python {platform.python_version()} ({sys.executable})")
    print(f"Platform {platform.platform()} {platform.machine()}")
    for name in PACKAGES:
        print(f"{name} {metadata.version(name)}")
    print(f"cv2.__version__ {cv2.__version__}")


def check_model() -> bool:
    try:
        verify_model(DEFAULT_MODEL_PATH)
    except ModelFileError as error:
        print(f"Model: FAILED: {error}")
        return False
    start = time.perf_counter()
    with HandTracker() as tracker:
        hands = tracker.detect(np.zeros((480, 640, 3), dtype=np.uint8), timestamp_ms=0)
    elapsed_ms = (time.perf_counter() - start) * 1000
    print(f"Model: {DEFAULT_MODEL_PATH}")
    print(f"Model: SHA-256 verified ({MODEL_SHA256})")
    print(f"Model: loaded and ran once in {elapsed_ms:.0f} ms; hands in a black frame: {len(hands)}")
    return True


def _fourcc(capture: cv2.VideoCapture) -> str:
    code = int(capture.get(cv2.CAP_PROP_FOURCC))
    text = "".join(chr((code >> (8 * i)) & 0xFF) for i in range(4))
    return text if text.isprintable() and text.strip() else str(code)


def check_camera(
    index: int,
    backend: str,
    seconds: float,
    width: int | None,
    height: int | None,
    show: bool,
    open_capture=cv2.VideoCapture,
) -> bool:
    label = f"Camera {index} ({backend})"
    start = time.perf_counter()
    capture = open_capture(index, BACKENDS[backend])
    if not capture.isOpened():
        print(f"{label}: FAILED to open")
        capture.release()
        return False
    opened = time.perf_counter()
    try:
        if width:
            capture.set(cv2.CAP_PROP_FRAME_WIDTH, width)
        if height:
            capture.set(cv2.CAP_PROP_FRAME_HEIGHT, height)

        times: list[float] = []
        distinct_times: list[float] = []
        previous = None
        failures = 0
        shape = None
        stopped_by_user = False
        while True:
            ok, frame = capture.read()
            now = time.perf_counter()
            if not ok:
                failures += 1
                waited_too_long = not times and now - opened > FIRST_FRAME_TIMEOUT_S
                time_is_up = bool(times) and now - times[0] >= seconds
                if waited_too_long or time_is_up:
                    break
                continue
            times.append(now)
            if not is_repeat(previous, frame):
                distinct_times.append(now)
            previous = frame
            shape = frame.shape
            if show:
                preview = cv2.flip(frame, 1)
                if len(times) > 1:
                    fps = (len(times) - 1) / (times[-1] - times[0])
                    cv2.putText(preview, f"{fps:.1f} fps", (12, 32),
                                cv2.FONT_HERSHEY_SIMPLEX, 0.9, (0, 255, 0), 2)
                cv2.imshow(WINDOW_TITLE, preview)
                key = cv2.waitKey(1) & 0xFF
                closed = cv2.getWindowProperty(WINDOW_TITLE, cv2.WND_PROP_VISIBLE) < 1
                if key in (ord("q"), 27) or closed:
                    stopped_by_user = True
                    break
            if now - times[0] >= seconds:
                break

        print(f"{label}: backend {capture.getBackendName()}; opened in {(opened - start) * 1000:.0f} ms")
        if not times:
            print(f"{label}: FAILED: no frame within {FIRST_FRAME_TIMEOUT_S:.0f} s ({failures} failed reads)")
            return False
        print(f"{label}: first frame {(times[0] - opened) * 1000:.0f} ms after opening")
        print(
            f"{label}: frame {shape[1]}x{shape[0]}; reported "
            f"{capture.get(cv2.CAP_PROP_FRAME_WIDTH):.0f}x{capture.get(cv2.CAP_PROP_FRAME_HEIGHT):.0f} "
            f"at {capture.get(cv2.CAP_PROP_FPS):.1f} fps, FOURCC {_fourcc(capture)}"
        )
        if len(times) < 2:
            print(f"{label}: FAILED: only one frame received")
            return False
        stats = summarize_intervals(times)
        print(
            f"{label}: measured {stats.fps:.2f} fps over {stats.frames} frames in "
            f"{times[-1] - times[0]:.2f} s; interval mean {stats.mean_ms:.1f} ms, "
            f"p50 {stats.p50_ms:.1f}, p95 {stats.p95_ms:.1f}, max {stats.max_ms:.1f}"
        )
        repeats = len(times) - len(distinct_times)
        print(f"{label}: repeated frames (identical to the previous one) {repeats} of {len(times)}")
        if len(distinct_times) >= 2:
            distinct = summarize_intervals(distinct_times)
            print(
                f"{label}: distinct frames {distinct.fps:.2f} fps; interval mean "
                f"{distinct.mean_ms:.1f} ms, p50 {distinct.p50_ms:.1f}, "
                f"p95 {distinct.p95_ms:.1f}, max {distinct.max_ms:.1f}"
            )
        print(f"{label}: failed reads {failures}; window {'shown' if show else 'not shown'}"
              f"{'; closed by the user' if stopped_by_user else ''}")
        return True
    finally:
        capture.release()
        if show:
            cv2.destroyAllWindows()


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Tenmark stage 0 environment check.")
    parser.add_argument("--camera", type=int, default=0, help="camera index (default 0)")
    parser.add_argument(
        "--backend", choices=sorted(BACKENDS), default=DEFAULT_BACKEND,
        help=(
            "capture backend (default dshow: on the owner's PC it opens in about 1 s "
            "and repeats no frames; MSMF took about 11 s and repeated about half)"
        ),
    )
    parser.add_argument("--seconds", type=float, default=10.0, help="measuring time")
    parser.add_argument("--width", type=int, help="requested frame width")
    parser.add_argument("--height", type=int, help="requested frame height")
    parser.add_argument("--no-window", action="store_true", help="do not show frames")
    args = parser.parse_args(argv)

    print_versions()
    model_ok = check_model()
    camera_ok = check_camera(
        args.camera, args.backend, args.seconds, args.width, args.height, not args.no_window
    )
    ok = model_ok and camera_ok
    print("Result: OK" if ok else "Result: FAILED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
