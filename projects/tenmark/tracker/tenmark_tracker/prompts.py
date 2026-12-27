"""Prompted raises and the owner's pass rule for a light profile.

A PromptRunner asks for one raise at a time and judges each with a
RaiseWatcher. Its states, decided from frame times only so a run can be
replayed exactly from its recording:

- settling: SETTLE_S after the first frame, for the camera to settle;
- clearing: until no hand has been seen for MIN_ABSENT_S;
- prompt: "Raise your hand"; ends with an outcome;
- lower: "Lower your hand", for at least LOWER_S and until no hand is seen;
- done: after `needed` counted raises, or after 2 x needed prompts.

Outcomes: found, late (found above the bottom edge), missed (band entry, no
hand), timeout (nothing within PROMPT_TIMEOUT_S; band motion or a hand still
being decided extends it), no_entry (a hand with no band entry, so no delay),
stall (no frame for over STALL_S, the camera's fault, not the light's) and
voided (the owner pressed a key). The first four are counted; the others
repeat the prompt.

The pass rule (owner, 2026-12-26): every counted raise is found, which
excludes late, missed and timeout; and the p95 of the found raises' delays
is at most P95_LIMIT_MS.
"""

from __future__ import annotations

from dataclasses import asdict, dataclass

import numpy as np

from tenmark_tracker.live_raises import RaiseWatcher
from tenmark_tracker.profiles import Verification
from tenmark_tracker.raises import MIN_ABSENT_S, MISSED_WAIT_S, MOTION_NOISE
from tenmark_tracker.session import Frame

P95_LIMIT_MS = 200.0
CHECK_RAISES = 5
VERIFY_RAISES = 10
PROMPT_TIMEOUT_S = 4.0
SETTLE_S = 1.5
STALL_S = 1.0
LOWER_S = 1.5
# A missed entry is known a little after MISSED_WAIT_S (the frames a late
# hand needs to count as present); the timeout waits that long after the
# last band motion or hand, up to the hard limit.
PENDING_MARGIN_S = 0.5
TIMEOUT_LIMIT_S = PROMPT_TIMEOUT_S + MISSED_WAIT_S + 1.0
_EPSILON_S = 1e-9

COUNTED = ("found", "late", "missed", "timeout")
MISSES = {"late": "found too high", "missed": "not found", "timeout": "no raise seen"}


@dataclass(frozen=True)
class PromptOutcome:
    number: int
    kind: str
    frame: int
    delay_ms: float | None
    lowest_y: float | None


@dataclass(frozen=True)
class Verdict:
    passed: bool
    reason: str
    counted: int
    missed: int
    p95_ms: float | None

    def to_verification(self, date: str) -> Verification:
        return Verification(self.passed, self.reason, self.counted, self.missed, self.p95_ms, date)


def judge(outcomes: list[PromptOutcome], needed: int) -> Verdict:
    counted = [o for o in outcomes if o.kind in COUNTED]
    missed = sum(o.kind in MISSES for o in counted)
    delays = [o.delay_ms for o in counted if o.kind == "found"]
    p95 = float(np.percentile(delays, 95)) if delays else None
    if missed:
        kinds = ", ".join(f"{n} {label}" for kind, label in MISSES.items()
                          if (n := sum(o.kind == kind for o in counted)))
        reason = f"{missed} of {len(counted)} raises missed ({kinds})"
    elif len(counted) < needed:
        stalls = sum(o.kind == "stall" for o in outcomes)
        no_entry = sum(o.kind == "no_entry" for o in outcomes)
        if stalls:
            reason = f"camera stalled {stalls} times: {len(counted)} of {needed} raises counted"
        else:
            reason = (f"delay not measurable: {len(counted)} of {needed} raises counted "
                      f"({no_entry} without a band entry)")
    elif p95 > P95_LIMIT_MS:
        reason = f"p95 {p95:.0f} ms over {P95_LIMIT_MS:.0f} ms"
    else:
        reason = "passed"
    return Verdict(reason == "passed", reason, len(counted), missed, p95)


class PromptRunner:
    def __init__(self, needed: int, timeout_s: float = PROMPT_TIMEOUT_S, settle_s: float = SETTLE_S,
                 stall_s: float = STALL_S) -> None:
        self.needed = needed
        self.timeout_s = timeout_s
        self.settle_s = settle_s
        self.stall_s = stall_s
        self.state = "settling"
        self.outcomes: list[PromptOutcome] = []
        self._watcher = RaiseWatcher()
        self._start_t: float | None = None
        self._previous_t: float | None = None
        self._last_hand_t: float | None = None
        self._since_t = 0.0
        self._prompt_frame = -1
        self._prompt_t = 0.0
        self._activity_t: float | None = None
        self._void = False

    @property
    def done(self) -> bool:
        return self.state == "done"

    @property
    def counted(self) -> int:
        return sum(o.kind in COUNTED for o in self.outcomes)

    @property
    def number(self) -> int:
        return self.counted + 1

    @property
    def instruction(self) -> str:
        if self.state == "prompt":
            return f"Raise your hand from below, at your side ({self.number}/{self.needed})"
        if self.state == "lower":
            return "Lower your hand, out of view"
        if self.state == "done":
            return "Done"
        return "Keep your hands down, out of view"

    def verdict(self) -> Verdict:
        return judge(self.outcomes, self.needed)

    def void(self) -> None:
        """Void the current prompt at the next update (the owner pressed a key)."""
        self._void = True

    def update(self, frame: Frame) -> list[dict]:
        raise_events = self._watcher.update(frame)
        gap = None if self._previous_t is None else frame.t - self._previous_t
        self._previous_t = frame.t
        if self._start_t is None:
            self._start_t = self._since_t = frame.t
        if frame.hands:
            self._last_hand_t = frame.t
        void, self._void = self._void, False
        events: list[dict] = []
        if self.state == "settling":
            if frame.t - self._start_t >= self.settle_s - _EPSILON_S:
                self._enter("clearing", frame)
        elif self.state == "clearing":
            quiet_since = self._start_t if self._last_hand_t is None else self._last_hand_t
            if not frame.hands and frame.t - quiet_since >= MIN_ABSENT_S - _EPSILON_S:
                self._enter("prompt", frame)
                self._prompt_frame, self._prompt_t, self._activity_t = frame.index, frame.t, None
                events.append({"type": "prompt", "frame": frame.index, "number": self.number})
        elif self.state == "prompt":
            result = self._judge_prompt(frame, raise_events, gap, void)
            if result is not None:
                events += self._finish(frame, result)
        elif self.state == "lower":
            if frame.t - self._since_t >= LOWER_S - _EPSILON_S and not frame.hands:
                self._enter("clearing", frame)
        return events

    def _judge_prompt(self, frame, raise_events, gap, void) -> PromptOutcome | None:
        if void:
            return PromptOutcome(self.number, "voided", frame.index, None, None)
        if gap is not None and gap > self.stall_s:
            return PromptOutcome(self.number, "stall", frame.index, None, None)
        mine = [e for e in raise_events if e.frame > self._prompt_frame]
        if mine:
            first = min(mine, key=lambda e: e.frame)
            return PromptOutcome(self.number, first.kind, first.frame, first.delay_ms, first.lowest_y)
        if frame.hands or frame.edge_motion > MOTION_NOISE:
            self._activity_t = frame.t
        elapsed = frame.t - self._prompt_t
        quiet = self._activity_t is None or frame.t - self._activity_t > MISSED_WAIT_S + PENDING_MARGIN_S
        if elapsed >= self.timeout_s - _EPSILON_S and (quiet or elapsed >= TIMEOUT_LIMIT_S - _EPSILON_S):
            return PromptOutcome(self.number, "timeout", frame.index, None, None)
        return None

    def _finish(self, frame: Frame, result: PromptOutcome) -> list[dict]:
        self.outcomes.append(result)
        fields = asdict(result)
        fields["event_frame"] = fields.pop("frame")
        events = [{"type": "outcome", "frame": frame.index, **fields}]
        if self.counted >= self.needed or len(self.outcomes) >= 2 * self.needed:
            self._enter("done", frame)
            events.append({"type": "done", "frame": frame.index, "verdict": asdict(self.verdict())})
        else:
            self._enter("lower", frame)
        return events

    def _enter(self, state: str, frame: Frame) -> None:
        self.state = state
        self._since_t = frame.t


def replay_prompts(frames: list[Frame], events: list[dict], needed: int) -> PromptRunner:
    """Run a PromptRunner again over a recorded part, applying the recorded voids."""
    voids = {e["frame"] for e in events if e.get("type") == "outcome" and e.get("kind") == "voided"}
    runner = PromptRunner(needed)
    for frame in frames:
        if runner.done:
            break
        if frame.index in voids:
            runner.void()
        runner.update(frame)
    return runner
