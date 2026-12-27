"""Probe which webcam settings OpenCV can set and restore on this camera.

It writes to the camera: run it only with the owner's agreement. Each setting
is set to a list of candidate values, read back after a few frames, then put
back to its original value. At the end exposure is made manual at its
original value, then switched back to automatic with --auto-on-value, and the
frame rate is measured before and after. Frames are read only to let the
camera settle and to time them; none is kept.

If exposure stays manual afterwards, tick Auto in the driver's window
(live_view.py --camera-settings).

    .venv\\Scripts\\python probe_camera.py
    .venv\\Scripts\\python probe_camera.py --auto-on-value 0.75
"""

from __future__ import annotations

import argparse
import sys
import time

import cv2

from tenmark_tracker.camera import BACKENDS, DEFAULT_BACKEND, CameraError, open_camera
from tenmark_tracker.camera_settings import SETTING_PROPS, TOLERANCE, probe_setting

CANDIDATES = {
    "brightness": [-64, -32, 0, 32, 64, 128, 255],
    "contrast": [0, 16, 32, 64, 95, 100, 255],
    "saturation": [0, 32, 64, 100, 128, 255],
    "gain": [0, 16, 32, 64, 100, 128, 255],
    "exposure": list(range(-13, 0)),
    "gamma": [72, 100, 150, 300, 500],
    "sharpness": [0, 2, 4, 6, 7, 100],
    "backlight": [0, 1, 2],
}
SETTLE_FRAMES = 10


def read_frames(capture, count: int) -> None:
    for _ in range(count):
        capture.read()


def frame_rate(capture, seconds: float = 3.0) -> float:
    start = time.perf_counter()
    frames = 0
    while time.perf_counter() - start < seconds:
        ok, _ = capture.read()
        frames += bool(ok)
    return frames / (time.perf_counter() - start)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Probe the webcam's settings (writes to the camera).")
    parser.add_argument("--camera", type=int, default=0)
    parser.add_argument("--backend", choices=sorted(BACKENDS), default=DEFAULT_BACKEND)
    parser.add_argument("--auto-on-value", type=float, default=1.0,
                        help="value given to CAP_PROP_AUTO_EXPOSURE to switch automatic exposure on")
    args = parser.parse_args(argv)
    try:
        capture = open_camera(args.camera, args.backend, 640, 480)
    except CameraError as error:
        print(f"FAILED: {error}")
        return 1
    try:
        read_frames(capture, 30)
        for name in SETTING_PROPS:
            result = probe_setting(capture, name, CANDIDATES[name], settle=lambda: read_frames(capture, SETTLE_FRAMES))
            accepted = [v for v, back in result.read_back.items() if abs(back - v) <= TOLERANCE]
            pairs = ", ".join(f"{v:g}->{back:g}" for v, back in result.read_back.items())
            span = f"{min(accepted):g}..{max(accepted):g}" if accepted else "none"
            print(f"{name}: original {result.original:g}; set->read {pairs}; "
                  f"accepted {len(accepted)} of {len(result.read_back)} ({span}); restored {result.restored}")
        original_exposure = capture.get(cv2.CAP_PROP_EXPOSURE)
        print(f"Exposure as found: {original_exposure:g}; frame rate {frame_rate(capture):.1f} fps")
        manual = capture.set(cv2.CAP_PROP_EXPOSURE, original_exposure)
        read_frames(capture, SETTLE_FRAMES)
        print(f"Manual exposure {original_exposure:g}: set returned {manual}; "
              f"reads {capture.get(cv2.CAP_PROP_EXPOSURE):g}; frame rate {frame_rate(capture):.1f} fps")
        auto = capture.set(cv2.CAP_PROP_AUTO_EXPOSURE, args.auto_on_value)
        read_frames(capture, SETTLE_FRAMES * 3)
        print(f"Automatic exposure with value {args.auto_on_value:g}: set returned {auto}; "
              f"exposure reads {capture.get(cv2.CAP_PROP_EXPOSURE):g}; "
              f"auto reads {capture.get(cv2.CAP_PROP_AUTO_EXPOSURE):g}; frame rate {frame_rate(capture):.1f} fps")
        print("Now check the exposure Auto box in the driver window (live_view.py --camera-settings).")
    finally:
        capture.release()
    return 0


if __name__ == "__main__":
    sys.exit(main())
