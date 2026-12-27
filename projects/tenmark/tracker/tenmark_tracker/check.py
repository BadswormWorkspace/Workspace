"""The check at start: does a light profile work in the light right now?

Each profile tried gets CHECK_RAISES prompted raises under the owner's pass
rule (tenmark_tracker.prompts). A named profile is the only one tried.
Otherwise the profile used last comes first, then the others, the most
recently verified first and the unverified last. The first that passes is
used and marked as used. Each profile is applied over the camera's original
values, so a setting it does not name is never left over from the profile
tried before. Every check is one run folder (tenmark_tracker.run_log), one
part per profile, so its verdicts can be recomputed.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from datetime import datetime

import cv2

from tenmark_tracker.camera_settings import apply_settings
from tenmark_tracker.capture_loop import run
from tenmark_tracker.overlay import draw_hands, draw_prompt, draw_status
from tenmark_tracker.profiles import ProfileStore
from tenmark_tracker.prompts import CHECK_RAISES, Verdict
from tenmark_tracker.run_log import RecordedPrompts, RunLog

CHECK_WINDOW_TITLE = "Tenmark check (q or Esc to stop)"


@dataclass(frozen=True)
class PartResult:
    verdict: Verdict | None
    fps: float | None
    not_applied: list[str]
    stopped: bool


@dataclass
class CheckResult:
    profile: str | None
    verdicts: dict[str, Verdict] = field(default_factory=dict)
    not_applied: dict[str, list[str]] = field(default_factory=dict)
    interrupted: bool = False


def describe_verdict(verdict) -> str:
    """One line for a Verdict or a stored Verification."""
    if verdict.passed:
        return f"passed (p95 {verdict.p95_ms:.0f} ms, {verdict.counted} raises)"
    return f"failed: {verdict.reason}"


def profile_order(store: ProfileStore, requested: str | None) -> list[str]:
    if requested is not None:
        store.get(requested)
        return [requested]
    rest = [name for name in store.names() if name != store.last_used]
    verified = sorted((n for n in rest if store.get(n).verification), key=lambda n: store.get(n).verification.date,
                      reverse=True)
    unverified = [n for n in rest if not store.get(n).verification]
    first = [store.last_used] if store.last_used in store.names() else []
    return first + verified + unverified


def profile_settings(store: ProfileStore, name: str) -> dict[str, float]:
    """A profile's settings over the camera's original values."""
    return {**(store.original or {}), **store.get(name).settings}


def run_part(capture, processor, log: RunLog, part: str, settings: dict, needed: int, header, show=None,
             loop=run, title: str = "") -> PartResult:
    """Apply settings, then prompt `needed` raises and judge them as one part of a run.

    header(shape) gives the recording header for the frame size; show(frame,
    picture, prompt, lines) draws and returns False when the owner stops, or
    "void" when the owner voids the current prompt.
    """
    not_applied = apply_settings(capture, settings)
    state: dict = {}

    def on_frame(frame, picture) -> None:
        if "recorded" not in state:
            state["recorded"] = RecordedPrompts(log, part, settings, header(picture.shape), needed)
            state["first_t"] = frame.t
        state["recorded"].update(frame)
        state["frames"] = state.get("frames", 0) + 1
        state["last_t"] = frame.t

    def draw(frame, picture) -> bool:
        runner = state["recorded"].runner
        outcomes = runner.outcomes
        found = sum(o.kind == "found" for o in outcomes)
        missed = sum(o.kind in ("late", "missed", "timeout") for o in outcomes)
        lines = [title, f"found {found}  missed {missed}  (raises needed {needed})", "x voids a prompt  q stops"]
        answer = show(frame, picture, runner.instruction, lines)
        if answer == "void":
            state["recorded"].void()
            return True
        return bool(answer)

    result = loop(capture, processor, on_frame=on_frame, show=draw if show else None,
                  until=lambda: "recorded" in state and state["recorded"].runner.done)
    recorded = state.get("recorded")
    span = state.get("last_t", 0.0) - state.get("first_t", 0.0)
    fps = (state["frames"] - 1) / span if recorded and span > 0 else None
    if recorded is None or not recorded.runner.done or result.stopped_by_user:
        if recorded is not None:
            recorded.close()
        return PartResult(None, fps, not_applied, True)
    return PartResult(recorded.runner.verdict(), fps, not_applied, False)


def run_check(capture, processor, store: ProfileStore, order: list[str], log_root, header, show=None,
              loop=run, now=datetime.now, requested: str | None = None) -> CheckResult:
    log = RunLog(log_root, "check", requested, now())
    result = CheckResult(None)
    for number, name in enumerate(order, start=1):
        part = run_part(capture, processor, log, name, profile_settings(store, name), CHECK_RAISES, header,
                        show, loop, title=f"Check {number}/{len(order)}: profile {name}")
        result.not_applied[name] = part.not_applied
        if part.stopped:
            log.close(None, interrupted=True)
            result.interrupted = True
            return result
        result.verdicts[name] = part.verdict
        if part.verdict.passed:
            store.mark_used(name)
            store.save()
            log.close(part.verdict, interrupted=False)
            result.profile = name
            return result
    log.close(None, interrupted=False)
    return result


def make_check_window(gesture_hand: str = "Right", title: str = CHECK_WINDOW_TITLE):
    """A preview window that shows the prompt in large type; returns show(frame, picture, prompt, lines)."""

    def show(frame, picture, prompt, lines) -> bool:
        preview = cv2.flip(picture, 1)
        draw_hands(preview, list(frame.hands), gesture_hand)
        draw_status(preview, lines)
        if prompt:
            draw_prompt(preview, prompt)
        cv2.imshow(title, preview)
        key = cv2.waitKey(1) & 0xFF
        if key in (ord("q"), 27):
            return False
        if key == ord("x"):
            return "void"
        return cv2.getWindowProperty(title, cv2.WND_PROP_VISIBLE) >= 1

    return show
