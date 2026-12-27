"""Statistics over frame arrival times."""

from __future__ import annotations

from collections import deque
from dataclasses import dataclass
from typing import Sequence

import numpy as np


@dataclass(frozen=True)
class IntervalStats:
    frames: int
    fps: float
    mean_ms: float
    p50_ms: float
    p95_ms: float
    max_ms: float


def summarize_intervals(times_s: Sequence[float]) -> IntervalStats:
    """Summarize the gaps between consecutive arrival times, given in seconds."""
    if len(times_s) < 2:
        raise ValueError("At least two frame times are needed.")
    times = np.asarray(times_s, dtype=np.float64)
    gaps_ms = np.diff(times) * 1000.0
    return IntervalStats(
        frames=len(times),
        fps=(len(times) - 1) / (times[-1] - times[0]),
        mean_ms=float(gaps_ms.mean()),
        p50_ms=float(np.percentile(gaps_ms, 50)),
        p95_ms=float(np.percentile(gaps_ms, 95)),
        max_ms=float(gaps_ms.max()),
    )


class RollingRate:
    """Frame rate over the last `window` arrival times, for the live label."""

    def __init__(self, window: int = 15) -> None:
        self._times: deque[float] = deque(maxlen=window)

    def add(self, t: float) -> float | None:
        self._times.append(t)
        if len(self._times) < 2 or self._times[-1] <= self._times[0]:
            return None
        return (len(self._times) - 1) / (self._times[-1] - self._times[0])
