"""Tests for the pass rule and the prompt runner that asks for raises."""

import unittest

import numpy as np

from tenmark_tracker.prompts import (
    CHECK_RAISES,
    P95_LIMIT_MS,
    PROMPT_TIMEOUT_S,
    SETTLE_S,
    PromptOutcome,
    PromptRunner,
    judge,
    replay_prompts,
)
from tests.helpers import make_frame, make_hand_at

FPS = 14.0


def outcome(kind, delay_ms=100.0, number=1, lowest_y=1.0):
    measured = kind in ("found", "late")
    return PromptOutcome(number=number, kind=kind, frame=0, delay_ms=delay_ms if measured else None,
                         lowest_y=lowest_y if measured else None)


class JudgeTest(unittest.TestCase):
    def test_five_found_fast_raises_pass(self):
        verdict = judge([outcome("found", d) for d in (90, 100, 120, 130, 140)], CHECK_RAISES)
        self.assertTrue(verdict.passed)
        self.assertEqual(verdict.counted, 5)
        self.assertEqual(verdict.missed, 0)
        self.assertEqual(verdict.reason, "passed")
        self.assertAlmostEqual(verdict.p95_ms, 138.0)

    def test_any_missed_timeout_or_late_fails(self):
        for kind in ("missed", "timeout", "late"):
            with self.subTest(kind):
                verdict = judge([outcome("found")] * 4 + [outcome(kind)], CHECK_RAISES)
                self.assertFalse(verdict.passed)
                self.assertEqual(verdict.missed, 1)
                self.assertEqual(verdict.counted, 5)

    def test_p95_over_200_fails(self):
        verdict = judge([outcome("found", d) for d in (90, 100, 110, 120, 400)], CHECK_RAISES)
        self.assertFalse(verdict.passed)
        self.assertTrue(verdict.reason.startswith("p95 344 ms"), verdict.reason)
        self.assertGreater(verdict.p95_ms, P95_LIMIT_MS)

    def test_no_entry_stall_and_voided_are_not_counted(self):
        outcomes = [outcome("found")] * 5 + [outcome("no_entry"), outcome("stall"), outcome("voided")]
        verdict = judge(outcomes, CHECK_RAISES)
        self.assertTrue(verdict.passed)
        self.assertEqual(verdict.counted, 5)

    def test_delay_not_measurable_after_twice_the_prompts(self):
        verdict = judge([outcome("no_entry")] * 10, CHECK_RAISES)
        self.assertFalse(verdict.passed)
        self.assertEqual(verdict.counted, 0)
        self.assertTrue(verdict.reason.startswith("delay not measurable"), verdict.reason)

    def test_too_few_raises_because_of_stalls_names_the_camera(self):
        verdict = judge([outcome("found")] * 2 + [outcome("stall")] * 8, CHECK_RAISES)
        self.assertFalse(verdict.passed)
        self.assertIn("camera stalled 8 times", verdict.reason)

    def test_verdict_becomes_a_verification(self):
        check = judge([outcome("found")] * 5, CHECK_RAISES).to_verification("2026-12-26T12:00:00")
        self.assertEqual((check.passed, check.counted, check.missed, check.date), (True, 5, 0, "2026-12-26T12:00:00"))


def simulate(actions, needed=CHECK_RAISES, void_prompt=None, stall_prompt=None, limit_s=300.0):
    """Feed a PromptRunner frames at 14 fps from an owner who reacts to each prompt.

    actions, one per prompt: found (band burst with a hand found at the bottom
    edge in its second frame), late (the same, found higher), missed (band burst, no hand),
    no_entry (a hand with no band burst), late_burst (a burst 3.9 s after the
    prompt, no hand) or none. The owner lowers the hand when told to.
    """
    runner = PromptRunner(needed)
    rng = np.random.default_rng(3)
    actions = list(actions)
    frames, events, states = [], [], []
    edge_at, hand = {}, None
    offset, prompts, void_at, stall_at = 0.0, 0, None, None
    i = 0
    while not runner.done and i / FPS < limit_s:
        if i == stall_at:
            offset += 1.4
        if i == void_at:
            runner.void()
        hands = [make_hand_at(hand[1], "Right", rng)] if hand and i >= hand[0] else []
        frame = make_frame(i, hands, t=i / FPS + offset, edge=edge_at.get(i, 0.0))
        frames.append(frame)
        new = runner.update(frame)
        events += new
        states.append(runner.state)
        for event in new:
            if event["type"] != "prompt":
                continue
            prompts += 1
            start = i + int(0.6 * FPS)
            action = actions.pop(0) if actions else "none"
            if action in ("found", "late", "missed"):
                edge_at.update({start: 0.004, start + 1: 0.02, start + 2: 0.03})
            if action in ("found", "late", "no_entry"):
                # As in the stage 1 recordings, the hand is found in the burst's second frame.
                hand = (start + 1, 0.8 if action == "late" else 1.0)
            if action == "late_burst":
                b = i + int(3.9 * FPS)
                edge_at.update({b: 0.004, b + 1: 0.02, b + 2: 0.03})
            if prompts == void_prompt:
                void_at = i + 5
            if prompts == stall_prompt:
                stall_at = i + 6
        if runner.state != "prompt":
            hand = None
        i += 1
    return runner, frames, events, states


def deduped(states):
    return [s for k, s in enumerate(states) if k == 0 or s != states[k - 1]]


class PromptRunnerTest(unittest.TestCase):
    def test_waits_to_settle_then_prompts(self):
        runner, frames, events, _ = simulate(["none"], limit_s=3.0)
        prompt = next(e for e in events if e["type"] == "prompt")
        self.assertGreaterEqual(frames[prompt["frame"]].t, SETTLE_S)
        self.assertEqual(prompt["number"], 1)
        self.assertTrue(runner.instruction.startswith("Raise your hand"), runner.instruction)

    def test_found_raise_then_lower_then_next_prompt(self):
        runner, _, _, states = simulate(["found", "found"], limit_s=12.0)
        sequence = deduped(states)
        start = sequence.index("prompt")
        self.assertEqual(sequence[start:start + 4], ["prompt", "lower", "clearing", "prompt"])
        self.assertEqual(runner.outcomes[0].kind, "found")
        self.assertAlmostEqual(runner.outcomes[0].lowest_y, 1.0, places=5)

    def test_no_reaction_within_4_s_is_a_timeout(self):
        runner, frames, events, _ = simulate(["none"], limit_s=10.0)
        prompt = next(e for e in events if e["type"] == "prompt")
        result = next(e for e in events if e["type"] == "outcome")
        self.assertEqual(result["kind"], "timeout")
        waited = frames[result["frame"]].t - frames[prompt["frame"]].t
        self.assertGreaterEqual(waited, PROMPT_TIMEOUT_S)
        self.assertLess(waited, PROMPT_TIMEOUT_S + 0.2)

    def test_a_burst_in_progress_delays_the_timeout(self):
        runner, _, _, _ = simulate(["late_burst"], limit_s=12.0)
        self.assertEqual(runner.outcomes[0].kind, "missed")

    def test_void_cancels_the_current_prompt(self):
        runner, _, _, _ = simulate(["found", "found", "found"], void_prompt=2, limit_s=25.0)
        kinds = [o.kind for o in runner.outcomes]
        self.assertEqual(kinds[:3], ["found", "voided", "found"])
        self.assertEqual([o.number for o in runner.outcomes[:3]], [1, 2, 2])

    def test_camera_stall_ends_the_prompt_as_stall(self):
        runner, _, _, _ = simulate(["found", "found", "found"], stall_prompt=2, limit_s=25.0)
        kinds = [o.kind for o in runner.outcomes]
        self.assertEqual(kinds[:3], ["found", "stall", "found"])
        self.assertEqual([o.number for o in runner.outcomes[:3]], [1, 2, 2])

    def test_runner_is_done_after_the_needed_counted_raises(self):
        runner, _, events, states = simulate(["found"] * 6)
        self.assertTrue(runner.done)
        self.assertEqual(states[-1], "done")
        self.assertEqual(len(runner.outcomes), 5)
        self.assertTrue(runner.verdict().passed)
        self.assertEqual(events[-1]["type"], "done")
        self.assertTrue(events[-1]["verdict"]["passed"])

    def test_runner_stops_after_twice_the_prompts(self):
        runner, _, _, _ = simulate(["no_entry"] * 20)
        self.assertTrue(runner.done)
        self.assertEqual(len(runner.outcomes), 10)
        self.assertTrue(runner.verdict().reason.startswith("delay not measurable"))

    def test_replay_gives_the_same_outcomes_as_live(self):
        runner, frames, events, _ = simulate(["found", "found", "missed", "late", "found", "found", "found"],
                                             void_prompt=2)
        self.assertIn("voided", [o.kind for o in runner.outcomes])
        again = replay_prompts(frames, events, CHECK_RAISES)
        self.assertEqual(again.outcomes, runner.outcomes)
        self.assertEqual(again.verdict(), runner.verdict())


if __name__ == "__main__":
    unittest.main()
