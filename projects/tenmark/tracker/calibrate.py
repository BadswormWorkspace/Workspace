"""Light profiles for the webcam: list, delete, restore and the settings screen.

A light profile is a set of webcam settings for one light situation (day,
evening lamps and so on), stored in camera_profiles.json beside this script
(ignored by Git). See projects/tenmark/design/calibration.md.

Usage:
    .venv\\Scripts\\python calibrate.py list
    .venv\\Scripts\\python calibrate.py delete <profile>
    .venv\\Scripts\\python calibrate.py restore
    .venv\\Scripts\\python calibrate.py manual [<profile>]
    .venv\\Scripts\\python calibrate.py check [<profile>]
    .venv\\Scripts\\python calibrate.py auto <profile>
    .venv\\Scripts\\python calibrate.py recompute <run folder>

The settings screen (manual) shows the mirrored preview with one slider per
setting and live counts of raises seen and missed. Keys: v verifies (ten
prompted raises), x voids the current prompt, s saves the profile (verified
only if the last verification used exactly these values), d puts the
camera's original values back, q or Esc closes without saving. The check
(check) prompts five raises per profile, the last used first, and reports
which profile works in the light right now. Every command that changes the
camera puts its original values back when it ends.
Verification runs are kept under recordings/calibration/ (landmarks only).
"""

from __future__ import annotations

import argparse
import sys
import time
from dataclasses import asdict
from datetime import datetime
from pathlib import Path

import cv2

from live_view import build_header, make_tracker
from tenmark_tracker.camera import BACKENDS, DEFAULT_BACKEND, CameraError, open_camera
from tenmark_tracker.camera_settings import EXPOSURE_AUTO, SETTING_RANGES, read_settings, remember_camera, restore_camera
from tenmark_tracker.capture_loop import run
from tenmark_tracker.check import describe_verdict, make_check_window, profile_order, run_check, run_part
from tenmark_tracker.live import LiveProcessor
from tenmark_tracker.model_file import TRACKER_DIR, ModelFileError
from tenmark_tracker.profiles import Profile, ProfileFormatError, ProfileStore, valid_name
from tenmark_tracker.prompts import CHECK_RAISES, VERIFY_RAISES, Verdict, replay_prompts
from tenmark_tracker.run_log import CALIBRATION_DIR, RecordedPrompts, RunLog, read_run
from tenmark_tracker.search import StepwiseSearch, Trial, describe_config, rank_key
from tenmark_tracker.settings_screen import LiveCounts, SettingsController, SettingsWindow

PROFILES_PATH = TRACKER_DIR / "camera_profiles.json"
clock = time.perf_counter
SUGGESTION = ("Make a profile for this light with calibrate.py auto <name>, "
              "or adjust one with calibrate.py manual <name>.")


def report_change(name: str, value: float, applied: bool) -> None:
    print(f"{datetime.now():%H:%M:%S} {name} -> {value:g}{'' if applied else ' (not applied)'}")


def describe_saved(profile, changed) -> str:
    if profile.verification is not None:
        return describe_verdict(profile.verification)
    if changed:
        listed = ", ".join(f"{name} {before:g} -> {after:g}" for name, (before, after) in changed.items())
        return f"not verified: changed since the verification: {listed}"
    return "not verified"


def now_text() -> str:
    return datetime.now().astimezone().isoformat(timespec="seconds")


def part_header_for(shape, args, gesture_hand: str) -> dict:
    return {**build_header(shape, args, {}, gesture_hand), "program": "calibrate.py"}


def part_header(picture, args, gesture_hand: str) -> dict:
    return part_header_for(picture.shape, args, gesture_hand)


def command_list(args, store: ProfileStore) -> int:
    if not store.names():
        print("No light profiles yet. Make one with calibrate.py auto <name> or calibrate.py manual <name>.")
        return 0
    print(f"Light profiles in {store.path}:")
    width = max(len(name) for name in store.names())
    for name in store.names():
        profile = store.get(name)
        check = profile.verification
        result = "not verified" if check is None else describe_verdict(check)
        used = "  last used" if store.last_used == name else ""
        print(f"{name:<{width}}  {profile.source:<6}  {profile.created[:10]}  {result}{used}")
    return 0


def command_delete(args, store: ProfileStore) -> int:
    try:
        store.delete(args.profile)
    except KeyError:
        print(f"No profile named {args.profile}. Profiles: {', '.join(store.names()) or 'none'}.")
        return 1
    store.save()
    print(f"Deleted profile {args.profile}.")
    return 0


def open_or_report(args):
    try:
        return open_camera(args.camera, args.backend, args.width, args.height)
    except CameraError as error:
        print(f"FAILED: {error}")
        return None


def report_restore(args, not_applied: list[str]) -> None:
    line = f"Camera {args.camera} ({args.backend}): original values put back"
    if not_applied:
        line += f"; not applied: {', '.join(not_applied)}"
    print(line)


def command_restore(args, store: ProfileStore) -> int:
    capture = open_or_report(args)
    if capture is None:
        return 1
    try:
        if store.original is None:
            print("No original values remembered: nothing to restore. "
                  "The driver window (live_view.py --camera-settings) has a Default button.")
            return 0
        report_restore(args, restore_camera(capture, store))
    finally:
        capture.release()
    return 0


def command_manual(args, store: ProfileStore) -> int:
    name = args.profile or store.last_used
    if name is None:
        print("Manual settings: give a profile name, for example calibrate.py manual evening-room.")
        return 2
    try:
        tracker = make_tracker()
    except ModelFileError as error:
        print(f"Model: FAILED: {error}")
        return 1
    capture = open_or_report(args)
    if capture is None:
        tracker.close()
        return 1
    gesture_hand = "Left" if args.left_handed else "Right"
    window = None
    verifying: dict = {}
    try:
        controller = SettingsController(capture, store, name, on_change=report_change)
        if controller.not_applied:
            print(f"Profile {name}: not applied: {', '.join(controller.not_applied)}")
        window = SettingsWindow(controller, gesture_hand)
        counts = LiveCounts()
        message = [f"profile {name}: " + ("from the saved profile" if name in store.names() else "new, from the camera")]

        def finish_verification(verdict: Verdict | None) -> None:
            part, log = verifying.pop("part"), verifying.pop("log")
            part.close()
            log.close(verdict, interrupted=verdict is None)

        def show(frame, picture) -> bool:
            counts.update(frame)
            part = verifying.get("part")
            if part is not None:
                if controller.version != verifying["version"]:
                    finish_verification(None)
                    message[0] = "verification stopped: a setting changed"
                else:
                    part.update(frame)
                    if part.runner.done:
                        verdict = part.runner.verdict()
                        finish_verification(verdict)
                        controller.record_verification(verdict, now_text())
                        message[0] = f"verification: {describe_verdict(verdict)}"
            part = verifying.get("part")
            action = window.poll(frame, picture, counts.lines() + [message[0]],
                                 part.runner.instruction if part else None)
            if action == "verify" and part is None:
                log = RunLog(args.runs, "verification", name, datetime.now())
                verifying.update(log=log, version=controller.version,
                                 part=RecordedPrompts(log, "verify", dict(controller.values),
                                                      part_header(picture, args, gesture_hand), VERIFY_RAISES))
                message[0] = f"verifying: {VERIFY_RAISES} raises (x voids a prompt)"
            elif action == "void" and part is not None:
                part.void()
            elif action == "save":
                saved = controller.save(datetime.now().astimezone())
                state = describe_saved(saved, controller.changed_since_verification())
                message[0] = f"saved {name} ({state})"
                print(f"Saved profile {name} ({state}): {saved.settings}")
            elif action == "default":
                controller.restore_original()
                window.sync()
                message[0] = "original values back"
            return action != "quit"

        run(capture, LiveProcessor(tracker), show=show, clock=clock)
    finally:
        if "part" in verifying:
            finish_verification(None)
        if window is not None:
            window.close()
        not_applied = restore_camera(capture, store)
        capture.release()
        tracker.close()
    report_restore(args, not_applied)
    return 0


def command_check(args, store: ProfileStore) -> int:
    try:
        order = profile_order(store, args.profile)
    except KeyError:
        print(f"No profile named {args.profile}. Profiles: {', '.join(store.names()) or 'none'}.")
        return 2
    if not order:
        print(f"No light profiles yet. {SUGGESTION}")
        return 1
    try:
        tracker = make_tracker()
    except ModelFileError as error:
        print(f"Model: FAILED: {error}")
        return 1
    capture = open_or_report(args)
    if capture is None:
        tracker.close()
        return 1
    gesture_hand = "Left" if args.left_handed else "Right"
    try:
        remember_camera(capture, store)
        loop = lambda *a, **k: run(*a, clock=clock, **k)
        result = run_check(capture, LiveProcessor(tracker), store, order, args.runs,
                           lambda shape: part_header_for(shape, args, gesture_hand),
                           show=make_check_window(gesture_hand), loop=loop, requested=args.profile)
    finally:
        not_applied = restore_camera(capture, store)
        capture.release()
        tracker.close()
        close_windows()
    for name, verdict in result.verdicts.items():
        missing = result.not_applied.get(name)
        print(f"{name}: {describe_verdict(verdict)}" + (f"; not applied: {', '.join(missing)}" if missing else ""))
    report_restore(args, not_applied)
    if result.interrupted:
        print("Check stopped before the end.")
        return 1
    if result.profile is None:
        print(f"No profile passed in this light. {SUGGESTION}")
        return 1
    print(f"Profile {result.profile} works in this light; it is now the last used.")
    return 0


def command_recompute(args, store: ProfileStore) -> int:
    folder = args.folder if args.folder.exists() else args.runs / args.folder
    try:
        record = read_run(folder)
    except (OSError, ValueError, KeyError) as error:
        print(f"Run {folder}: FAILED: {error}")
        return 1
    print(f"Run {folder.name}: {record.kind}, profile {record.profile or 'none'}"
          + ("; stopped before the end" if record.interrupted else ""))
    different = []
    for part in record.parts:
        needed = VERIFY_RAISES if record.kind == "verification" or part.name == "verify" else CHECK_RAISES
        live = next((event["verdict"] for event in part.events if event.get("type") == "done"), None)
        if live is None:
            print(f"{part.name}: stopped before the end")
            continue
        runner = replay_prompts(part.frames, part.events, needed)
        live_text = describe_verdict(Verdict(**live))
        if not runner.done:
            different.append(part.name)
            print(f"{part.name}: the recomputed prompts do not finish (live: {live_text})")
            continue
        verdict = runner.verdict()
        if asdict(verdict) == live:
            print(f"{part.name}: {describe_verdict(verdict)} (same as live)")
        else:
            different.append(part.name)
            print(f"{part.name}: {describe_verdict(verdict)} (live: {live_text})")
    if different:
        print(f"Different from live: {', '.join(different)}.")
        return 1
    print("All recomputed verdicts match the live ones.")
    return 0


AUTO_WINDOW_TITLE = "Tenmark calibration (q or Esc to stop)"


def command_auto(args, store: ProfileStore) -> int:
    name = args.profile
    if not valid_name(name):
        print(f"Profile name {name!r}: use lowercase letters, digits and hyphens, up to 32.")
        return 2
    try:
        tracker = make_tracker()
    except ModelFileError as error:
        print(f"Model: FAILED: {error}")
        return 1
    capture = open_or_report(args)
    if capture is None:
        tracker.close()
        return 1
    gesture_hand = "Left" if args.left_handed else "Right"
    log = None
    try:
        remember_camera(capture, store)
        baseline = {**read_settings(capture), EXPOSURE_AUTO: 1.0}
        search = StepwiseSearch(baseline, SETTING_RANGES)
        log = RunLog(args.runs, "calibration", name, datetime.now().astimezone())
        processor = LiveProcessor(tracker)
        show = make_check_window(gesture_hand, title=AUTO_WINDOW_TITLE)
        header = lambda shape: part_header_for(shape, args, gesture_hand)
        loop = lambda *a, **k: run(*a, clock=clock, **k)
        trials: list[Trial] = []
        while (config := search.next_config(trials)) is not None:
            title = f"Calibration {len(trials) + 1}/{search.most_configs}: {describe_config(config, baseline)}"
            print(title)
            part = run_part(capture, processor, log, config.name, config.settings, CHECK_RAISES, header,
                            show, loop, title)
            if part.stopped:
                return stopped(log)
            trials.append(Trial(config, part.verdict, part.fps or 0.0))
            print(f"  {describe_verdict(part.verdict)}; {part.fps or 0:.1f} fps"
                  + (f"; not applied: {', '.join(part.not_applied)}" if part.not_applied else ""))
        best = min(trials, key=rank_key)
        described = describe_config(best.config, baseline)
        if not best.verdict.passed:
            log.close(None, interrupted=False)
            print(f"No configuration passed in this light. Closest: {described} "
                  f"({describe_verdict(best.verdict)}): {best.config.settings}")
            print(LIGHT_ADVICE.format(name=name))
            return 1
        title = f"Verification ({VERIFY_RAISES} raises): {described}"
        print(title)
        part = run_part(capture, processor, log, "verify", best.config.settings, VERIFY_RAISES, header,
                        show, loop, title)
        if part.stopped:
            return stopped(log)
        log.close(part.verdict, interrupted=False)
        print(f"Verification: {describe_verdict(part.verdict)}")
        if not part.verdict.passed:
            print(f"Not saved. The settings that came closest: {best.config.settings}")
            print(LIGHT_ADVICE.format(name=name))
            return 1
        now = datetime.now().astimezone()
        verification = part.verdict.to_verification(now.isoformat(timespec="seconds"))
        store.put(Profile(name, dict(best.config.settings), "auto", now.isoformat(timespec="seconds"), verification))
        store.save()
        print(f"Saved profile {name} ({describe_verdict(verification)}): {best.config.settings}")
        return 0
    finally:
        not_applied = restore_camera(capture, store)
        capture.release()
        tracker.close()
        close_windows()
        report_restore(args, not_applied)


LIGHT_ADVICE = ("Change the light (curtain, lamp) and run it again, "
                "or adjust the settings by hand with calibrate.py manual {name}.")


def stopped(log: RunLog) -> int:
    log.close(None, interrupted=True)
    print("Calibration stopped: no profile written.")
    return 1


def close_windows() -> None:
    cv2.destroyAllWindows()


def build_parser() -> argparse.ArgumentParser:
    common = argparse.ArgumentParser(add_help=False)
    common.add_argument("--profiles", type=Path, default=PROFILES_PATH, help="profiles file")
    common.add_argument("--runs", type=Path, default=CALIBRATION_DIR, help="folder for check and verification runs")
    common.add_argument("--camera", type=int, default=0, help="camera index (default 0)")
    common.add_argument("--backend", choices=sorted(BACKENDS), default=DEFAULT_BACKEND, help="capture backend")
    common.add_argument("--width", type=int, help="requested frame width")
    common.add_argument("--height", type=int, help="requested frame height")
    common.add_argument("--left-handed", action="store_true", help="the left hand gestures")
    parser = argparse.ArgumentParser(description="Tenmark light profiles for the webcam.")
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("list", parents=[common], help="list the profiles")
    delete = commands.add_parser("delete", parents=[common], help="delete a profile")
    delete.add_argument("profile")
    commands.add_parser("restore", parents=[common], help="put the camera's original values back")
    manual = commands.add_parser("manual", parents=[common], help="the settings screen")
    manual.add_argument("profile", nargs="?")
    check = commands.add_parser("check", parents=[common], help="check profiles in the light right now")
    check.add_argument("profile", nargs="?")
    auto = commands.add_parser("auto", parents=[common], help="find settings for the light right now")
    auto.add_argument("profile")
    recompute = commands.add_parser("recompute", parents=[common], help="recompute a recorded run's verdicts")
    recompute.add_argument("folder", type=Path, help="a run folder, or its name under recordings/calibration")
    return parser


COMMANDS = {"list": command_list, "delete": command_delete, "restore": command_restore,
            "manual": command_manual, "check": command_check, "auto": command_auto,
            "recompute": command_recompute}


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    try:
        store = ProfileStore(args.profiles).load()
    except ProfileFormatError as error:
        print(f"Profiles: FAILED: {error}")
        return 1
    return COMMANDS[args.command](args, store)


if __name__ == "__main__":
    sys.exit(main())
