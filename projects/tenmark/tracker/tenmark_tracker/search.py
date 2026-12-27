"""The stepwise search of the automatic calibration (design/calibration.md).

The steps, each starting from the best configuration of the steps before:

1. the camera's current settings (the baseline);
2. backlight compensation off, then on, whichever the baseline is not;
3. exposure: automatic, then fixed values around the current one
   (exposure_steps), clipped to the camera's range;
4. gain at fractions of its range (gain_fractions), only if the best
   configuration so far does not pass the rule.

A configuration already tried is not tried again. The search is a function of
the trials so far, so the same light gives the same sequence. It computes no
image statistic: only the raises measured under each configuration decide.
"""

from __future__ import annotations

import math
from dataclasses import dataclass

from tenmark_tracker.camera_settings import EXPOSURE_AUTO
from tenmark_tracker.prompts import Verdict

BACKLIGHT_VALUES = (0.0, 1.0)


@dataclass(frozen=True)
class Config:
    name: str
    settings: dict[str, float]


@dataclass(frozen=True)
class Trial:
    config: Config
    verdict: Verdict
    fps: float


def rank_key(trial: Trial) -> tuple:
    """Fewer missed raises first, then a passing verdict, then lower p95, then higher frame rate.

    A passing verdict ranks above a failing one with as many misses: it only
    matters for a camera that stalled, whose p95 can look good.
    """
    verdict = trial.verdict
    p95 = verdict.p95_ms if verdict.p95_ms is not None else math.inf
    return (verdict.missed, 0 if verdict.passed else 1, p95, -trial.fps)


def is_auto(settings: dict[str, float]) -> bool:
    return settings.get(EXPOSURE_AUTO, 1.0) >= 0.5


def describe_config(config: Config, baseline: dict[str, float]) -> str:
    """The settings that differ from the baseline, in words, for the progress lines."""
    settings = config.settings
    parts = []
    if settings.get("backlight") != baseline.get("backlight"):
        value = settings["backlight"]
        parts.append("backlight compensation " + {0.0: "off", 1.0: "on"}.get(value, f"{value:g}"))
    if is_auto(settings) != is_auto(baseline) or (not is_auto(settings)
                                                  and settings.get("exposure") != baseline.get("exposure")):
        parts.append("exposure automatic" if is_auto(settings) else f"exposure {settings['exposure']:g}")
    for name, value in settings.items():
        if name not in ("backlight", "exposure", EXPOSURE_AUTO) and value != baseline.get(name):
            parts.append(f"{name} {value:g}")
    return ", ".join(parts) or "camera as it is"


class StepwiseSearch:
    def __init__(self, baseline: dict[str, float], ranges: dict, exposure_steps=(-1, 0, 1),
                 gain_fractions=(1 / 3, 2 / 3)) -> None:
        self.baseline = dict(baseline)
        self.ranges = ranges
        self.exposure_steps = tuple(exposure_steps)
        self.gain_fractions = tuple(gain_fractions)
        backlight = [v for v in BACKLIGHT_VALUES if v != self.baseline.get("backlight")]
        # From a fixed best, the step 0 is the best itself and automatic is new;
        # from an automatic best, every step is new.
        exposure = len(self.exposure_steps) + (0 if 0 in self.exposure_steps else 1)
        self.most_configs = 1 + len(backlight) + exposure + len(self.gain_fractions)

    def next_config(self, trials: list[Trial]) -> Config | None:
        measured = {_key(t.config.settings): t for t in trials}
        walked: list[Trial] = []
        for step in (self._baseline_step, self._backlight_step, self._exposure_step, self._gain_step):
            best = min(walked, key=rank_key) if walked else None
            configs = step(best)
            if configs is None:
                return None
            for config in configs:
                key = _key(config.settings)
                if any(_key(t.config.settings) == key for t in walked):
                    continue
                if key not in measured:
                    return config
                walked.append(measured[key])
        return None

    def _baseline_step(self, best):
        return [Config("baseline", dict(self.baseline))]

    def _backlight_step(self, best):
        names = {0.0: "backlight-off", 1.0: "backlight-on"}
        return [Config(names[v], {**best.config.settings, "backlight": v})
                for v in BACKLIGHT_VALUES if v != best.config.settings.get("backlight")]

    def _exposure_step(self, best):
        settings = best.config.settings
        configs = [] if is_auto(settings) else [Config("exposure-auto", {**settings, EXPOSURE_AUTO: 1.0})]
        low, high, step = self.ranges["exposure"]
        for offset in self.exposure_steps:
            value = min(max(settings["exposure"] + offset * step, low), high)
            configs.append(Config(f"exposure{value:+g}", {**settings, EXPOSURE_AUTO: 0.0, "exposure": value}))
        return configs

    def _gain_step(self, best):
        if best.verdict.passed:
            return None
        low, high, step = self.ranges["gain"]
        configs = []
        for fraction in self.gain_fractions:
            value = low + round(fraction * (high - low) / step) * step
            configs.append(Config(f"gain{value:g}", {**best.config.settings, "gain": value}))
        return configs


def _key(settings: dict[str, float]) -> tuple:
    """Settings as a comparable key; with automatic exposure the fixed value does not matter."""
    items = {name: value for name, value in settings.items() if not (name == "exposure" and is_auto(settings))}
    return tuple(sorted(items.items()))
