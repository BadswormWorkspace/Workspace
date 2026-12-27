"""Tests for the stepwise search of the automatic calibration and its ranking."""

import unittest

from tenmark_tracker.camera_settings import EXPOSURE_AUTO, SETTING_RANGES
from tenmark_tracker.prompts import Verdict
from tenmark_tracker.search import Config, StepwiseSearch, Trial, describe_config, rank_key

BASELINE = {"brightness": 0.0, "contrast": 32.0, "gain": 0.0, "exposure": -6.0, "backlight": 1.0, EXPOSURE_AUTO: 1.0}


def verdict(missed=0, p95=120.0, passed=None):
    passed = (missed == 0 and p95 is not None and p95 <= 200) if passed is None else passed
    return Verdict(passed=passed, reason="passed" if passed else "failed", counted=5, missed=missed, p95_ms=p95)


def run_search(score, baseline=BASELINE):
    """Run the search to the end; score(settings) gives each config's (verdict, fps)."""
    search = StepwiseSearch(baseline, SETTING_RANGES)
    trials = []
    while (config := search.next_config(trials)) is not None:
        trials.append(Trial(config, *score(config.settings)))
        if len(trials) > 20:
            raise AssertionError("the search does not end")
    return trials


class StepwiseSearchTest(unittest.TestCase):
    def test_first_config_is_the_baseline(self):
        config = StepwiseSearch(BASELINE, SETTING_RANGES).next_config([])
        self.assertEqual(config, Config("baseline", BASELINE))

    def test_backlight_tries_the_other_value_and_keeps_the_better(self):
        trials = run_search(lambda s: (verdict(missed=0 if s["backlight"] == 0 else 3), 25.0))
        self.assertEqual(trials[1].config.settings["backlight"], 0.0)
        self.assertTrue(all(t.config.settings["backlight"] == 0.0 for t in trials[2:]))

    def test_the_better_backlight_is_kept_when_it_is_the_baseline(self):
        trials = run_search(lambda s: (verdict(missed=0 if s["backlight"] == 1 else 3), 25.0))
        self.assertTrue(all(t.config.settings["backlight"] == 1.0 for t in trials[2:]))

    def test_exposure_steps_around_the_read_value_when_the_best_is_automatic(self):
        trials = run_search(lambda s: (verdict(), 25.0))
        exposure = [(t.config.settings[EXPOSURE_AUTO], t.config.settings["exposure"]) for t in trials[2:]]
        self.assertEqual(exposure, [(0.0, -7.0), (0.0, -6.0), (0.0, -5.0)])

    def test_exposure_tries_auto_when_the_best_is_manual(self):
        manual = {**BASELINE, EXPOSURE_AUTO: 0.0}
        trials = run_search(lambda s: (verdict(), 25.0), baseline=manual)
        self.assertEqual(trials[2].config.settings[EXPOSURE_AUTO], 1.0)
        self.assertEqual([t.config.settings["exposure"] for t in trials[3:]], [-7.0, -5.0])
        self.assertEqual(len(trials), 5)  # -6 manual with the better backlight was already tried

    def test_exposure_steps_are_clipped_to_the_range(self):
        trials = run_search(lambda s: (verdict(), 25.0), baseline={**BASELINE, "exposure": -13.0})
        self.assertEqual([t.config.settings["exposure"] for t in trials[2:]], [-13.0, -12.0])

    def test_gain_only_when_the_best_so_far_fails(self):
        passing = run_search(lambda s: (verdict(), 25.0))
        self.assertFalse(any(t.config.settings["gain"] != 0 for t in passing))
        failing = run_search(lambda s: (verdict(missed=2 if s["gain"] == 0 else 0), 25.0))
        gains = [t.config.settings["gain"] for t in failing if t.config.name.startswith("gain")]
        self.assertEqual(gains, [33.0, 67.0])
        self.assertEqual(len(failing), 7)

    def test_ranking_prefers_fewer_misses_then_lower_p95_then_higher_fps(self):
        config = Config("x", BASELINE)
        trials = [
            Trial(config, verdict(missed=1, p95=90.0), 30.0),
            Trial(config, verdict(missed=0, p95=150.0), 14.0),
            Trial(config, verdict(missed=0, p95=150.0), 28.0),
            Trial(config, verdict(missed=0, p95=None, passed=False), 30.0),
        ]
        self.assertEqual(sorted(trials, key=rank_key), [trials[2], trials[1], trials[3], trials[0]])

    def test_describe_config_names_what_differs_from_the_baseline(self):
        self.assertEqual(describe_config(Config("baseline", BASELINE), BASELINE), "camera as it is")
        changed = {**BASELINE, "backlight": 0.0, EXPOSURE_AUTO: 0.0, "exposure": -7.0}
        self.assertEqual(describe_config(Config("x", changed), BASELINE), "backlight compensation off, exposure -7")
        lit = {**BASELINE, "gain": 33.0}
        self.assertEqual(describe_config(Config("x", lit), changed), "backlight compensation on, exposure automatic, gain 33")

    def test_most_configs_is_the_longest_run(self):
        for baseline in (BASELINE, {**BASELINE, EXPOSURE_AUTO: 0.0}):
            search = StepwiseSearch(baseline, SETTING_RANGES)
            failing = run_search(lambda s: (verdict(missed=1), 25.0), baseline=baseline)
            self.assertEqual(len(failing), search.most_configs)
            self.assertEqual(search.most_configs, 7)


if __name__ == "__main__":
    unittest.main()
