"""Stage 1 live view: mirrored preview with hand skeletons, optional recording.

Shows the webcam like a mirror, with both hands' skeletons, their handedness
(the subject's own hand, worked out on the unmirrored frame) and score, the
frame rate and the tracker's time per frame. The gesture hand is green, the
other orange. With --record it writes the session's landmarks, never images,
as JSON lines under recordings/ (ignored by Git). At the end it prints a
summary and, for each raised hand, the delay from entering the view to its
first landmarks.

Before the session it checks the light profiles (calibrate.py): five
prompted raises per profile, the last used first, until one passes; the
session then runs with that profile and the camera's original values come
back at the end. --profile NAME checks only that one, --no-check applies it
(or the last used) without the check, --no-profile leaves the camera as it
is. Without a window there is no check: the last used profile is applied.

Usage:
    .venv\\Scripts\\python live_view.py [--record [PATH]] [--label KEY=VALUE ...]
        [--left-handed] [--seconds S] [--camera 0] [--backend dshow]
        [--width W --height H] [--camera-settings] [--no-window]
        [--profile NAME] [--no-check] [--no-profile]

In the window, q or Esc stops; during the check x voids a prompt.
"""

from __future__ import annotations

import argparse
import re
import sys
import time
from datetime import datetime
from importlib import metadata
from pathlib import Path

import cv2

from tenmark_tracker.camera import BACKENDS, DEFAULT_BACKEND, CameraError, open_camera
from tenmark_tracker.camera_settings import apply_settings, remember_camera, restore_camera
from tenmark_tracker.capture_loop import run
from tenmark_tracker.check import describe_verdict, make_check_window, profile_order, profile_settings, run_check
from tenmark_tracker.hand_tracker import HandTracker
from tenmark_tracker.live import LiveProcessor
from tenmark_tracker.model_file import MODEL_SHA256, TRACKER_DIR, ModelFileError
from tenmark_tracker.motion import BAND_FRACTION, PIXEL_THRESHOLD
from tenmark_tracker.overlay import draw_hands, draw_status
from tenmark_tracker.profiles import ProfileFormatError, ProfileStore
from tenmark_tracker.report import describe_recording
from tenmark_tracker.run_log import CALIBRATION_DIR
from tenmark_tracker.session import Frame, SessionWriter
from tenmark_tracker.timing import RollingRate

WINDOW_TITLE = "Tenmark live view (q or Esc to stop)"
RECORDINGS_DIR = TRACKER_DIR / "recordings"
PROFILES_PATH = TRACKER_DIR / "camera_profiles.json"
SUGGESTION = ("Make a profile for this light with calibrate.py auto <name>, "
              "or adjust one with calibrate.py manual <name>.")
clock = time.perf_counter
TRACKER_OPTIONS = {
    "num_hands": 2,
    "min_detection_confidence": 0.5,
    "min_presence_confidence": 0.5,
    "min_tracking_confidence": 0.5,
}


def make_tracker() -> HandTracker:
    return HandTracker(**TRACKER_OPTIONS)


def parse_labels(items: list[str]) -> dict[str, str]:
    labels: dict[str, str] = {}
    for item in items:
        key, sep, value = item.partition("=")
        key, value = key.strip(), value.strip()
        if not sep or not key or not value:
            raise ValueError(f"Label {item!r} is not KEY=VALUE")
        if key in labels:
            raise ValueError(f"Label {key!r} is given twice")
        labels[key] = value
    return labels


def _slug(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def default_recording_path(now: datetime, labels: dict[str, str], directory: Path = RECORDINGS_DIR) -> Path:
    parts = [now.strftime("%Y-%m-%d_%H-%M-%S")] + [_slug(v) for v in labels.values() if _slug(v)]
    return directory / ("_".join(parts) + ".jsonl")


def build_header(shape, args: argparse.Namespace, labels: dict[str, str], gesture_hand: str) -> dict:
    return {
        "created": datetime.now().astimezone().isoformat(timespec="seconds"),
        "program": "live_view.py",
        "frame": {"width": int(shape[1]), "height": int(shape[0])},
        "camera": {"index": args.camera, "backend": args.backend,
                   "requested_width": args.width, "requested_height": args.height},
        "tracker": {"mediapipe": metadata.version("mediapipe"), "model_sha256": MODEL_SHA256,
                    **TRACKER_OPTIONS},
        "handedness": "the subject's own hand, from unmirrored frames",
        "gesture_hand": gesture_hand,
        "entry_band": {"bottom_fraction": BAND_FRACTION, "pixel_threshold": PIXEL_THRESHOLD},
        "labels": labels,
    }


def make_window(gesture_hand: str, recording_status):
    rate = RollingRate()
    legend = f"green: {gesture_hand.lower()} hand (gesture)  orange: other"

    def show(frame: Frame, picture) -> bool:
        fps = rate.add(frame.t)
        preview = cv2.flip(picture, 1)
        draw_hands(preview, list(frame.hands), gesture_hand)
        speed = f"{fps:.1f} fps  " if fps else ""
        draw_status(preview, [
            f"{speed}tracker {frame.proc_ms:.0f} ms  hands {len(frame.hands)}",
            recording_status(frame),
            legend,
        ])
        cv2.imshow(WINDOW_TITLE, preview)
        key = cv2.waitKey(1) & 0xFF
        if key in (ord("q"), 27):
            return False
        return cv2.getWindowProperty(WINDOW_TITLE, cv2.WND_PROP_VISIBLE) >= 1

    return show


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Tenmark stage 1 live view and recorder.")
    parser.add_argument("--record", nargs="?", const="auto", metavar="PATH",
                        help="record landmarks; without PATH, a timestamped file in recordings/")
    parser.add_argument("--label", action="append", default=[], metavar="KEY=VALUE",
                        help="session label stored in the recording, e.g. task=raises (repeatable)")
    parser.add_argument("--left-handed", action="store_true",
                        help="the left hand gestures (default: the right, the mouse hand)")
    parser.add_argument("--seconds", type=float, help="stop after this many seconds")
    parser.add_argument("--camera", type=int, default=0, help="camera index (default 0)")
    parser.add_argument("--backend", choices=sorted(BACKENDS), default=DEFAULT_BACKEND,
                        help="capture backend (default dshow; see evidence/m0-stage-0.md)")
    parser.add_argument("--width", type=int, help="requested frame width")
    parser.add_argument("--height", type=int, help="requested frame height")
    parser.add_argument("--camera-settings", action="store_true",
                        help="open the camera driver's settings dialog at the start")
    parser.add_argument("--no-window", action="store_true", help="no preview (needs --seconds)")
    parser.add_argument("--profile", help="check (or with --no-check apply) only this light profile")
    parser.add_argument("--no-check", action="store_true", help="apply the profile without the check")
    parser.add_argument("--no-profile", action="store_true", help="leave the camera's settings as they are")
    parser.add_argument("--profiles", type=Path, default=PROFILES_PATH, help=argparse.SUPPRESS)
    parser.add_argument("--runs", type=Path, default=CALIBRATION_DIR, help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    if args.no_window and args.seconds is None:
        parser.error("--no-window needs --seconds")
    try:
        labels = parse_labels(args.label)
    except ValueError as error:
        parser.error(str(error))
    gesture_hand = "Left" if args.left_handed else "Right"
    record_path = None
    if args.record is not None:
        record_path = (default_recording_path(datetime.now(), labels)
                       if args.record == "auto" else Path(args.record))
        if record_path.exists():
            parser.error(f"{record_path} already exists")
    store = None
    if not args.no_profile:
        try:
            store = ProfileStore(args.profiles).load()
        except ProfileFormatError as error:
            print(f"Profiles: FAILED: {error}")
            return 1
        if args.profile is not None and args.profile not in store.names():
            parser.error(f"no profile named {args.profile}; profiles: {', '.join(store.names()) or 'none'}")

    try:
        tracker = make_tracker()
    except ModelFileError as error:
        print(f"Model: FAILED: {error}")
        return 1
    try:
        capture = open_camera(args.camera, args.backend, args.width, args.height)
    except CameraError as error:
        tracker.close()
        print(f"FAILED: {error}")
        return 1
    if args.camera_settings:
        capture.set(cv2.CAP_PROP_SETTINGS, 1)

    camera_state = {"profile": None, "settings": None, "not_applied": []}
    changed_camera = False
    try:
        if store is not None and store.names():
            remember_camera(capture, store)
            changed_camera = True
            if args.no_check or args.no_window:
                name = args.profile or store.last_used
                if name is None:
                    print("No profile used yet: the camera runs as it is.")
                else:
                    settings = profile_settings(store, name)
                    camera_state.update(profile=name, settings=settings, not_applied=apply_settings(capture, settings))
                    reason = " (no window)" if args.no_window and not args.no_check else ""
                    print(f"Profile {name} applied without a check{reason}.")
            else:
                def header_for(shape):
                    return {**build_header(shape, args, {}, gesture_hand), "program": "live_view.py check"}

                def loop(*a, **k):
                    return run(*a, clock=clock, **k)

                result = run_check(capture, LiveProcessor(tracker), store, profile_order(store, args.profile),
                                   args.runs, header_for, show=make_check_window(gesture_hand), loop=loop,
                                   requested=args.profile)
                cv2.destroyAllWindows()
                for name, verdict in result.verdicts.items():
                    print(f"Check: {name}: {describe_verdict(verdict)}")
                if result.profile is None:
                    print("Check stopped before the end." if result.interrupted
                          else f"No profile passed in this light. {SUGGESTION}")
                    return 1
                name = result.profile
                camera_state.update(profile=name, settings=profile_settings(store, name),
                                    not_applied=result.not_applied[name])
                tracker.close()
                tracker = make_tracker()  # MediaPipe's video mode needs timestamps from 0 for the new session
        elif store is not None:
            print(f"No light profiles yet: the camera runs as it is. {SUGGESTION}")
        if camera_state["profile"] is not None:
            print(f"Camera settings: profile {camera_state['profile']}: {camera_state['settings']}")
            if camera_state["not_applied"]:
                print(f"Not applied: {', '.join(camera_state['not_applied'])}")
        return session(args, capture, tracker, labels, gesture_hand, record_path, camera_state)
    finally:
        if changed_camera:
            restore_camera(capture, store)
        capture.release()
        tracker.close()


def session(args, capture, tracker, labels, gesture_hand, record_path, camera_state) -> int:
    writer = None

    def on_frame(frame: Frame, picture) -> None:
        nonlocal writer
        if record_path is None:
            return
        if writer is None:
            header = build_header(picture.shape, args, labels, gesture_hand)
            header["camera"].update(camera_state)
            writer = SessionWriter(record_path, header)
        writer.write(frame)

    def recording_status(frame: Frame) -> str:
        if record_path is None:
            return "not recording"
        return f"REC {int(frame.t) // 60:02d}:{int(frame.t) % 60:02d}  {record_path.name}"

    show = None if args.no_window else make_window(gesture_hand, recording_status)
    try:
        result = run(capture, LiveProcessor(tracker), seconds=args.seconds, on_frame=on_frame, show=show, clock=clock)
    finally:
        if writer is not None:
            writer.close()
        if show is not None:
            cv2.destroyAllWindows()

    print(f"Camera {args.camera} ({args.backend}): repeated frames skipped {result.repeats}; "
          f"failed reads {result.failed_reads}{'; stopped by the user' if result.stopped_by_user else ''}")
    for line in describe_recording(result.frames):
        print(line)
    if writer is not None:
        print(f"Recorded: {record_path} ({len(result.frames)} frames, landmarks only)")
    ok = len(result.frames) >= 2
    print("Result: OK" if ok else "Result: FAILED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
