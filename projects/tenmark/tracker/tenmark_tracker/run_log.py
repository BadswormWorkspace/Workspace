"""One folder per calibration run, so every verdict can be recomputed.

A run (a check, a verification or an automatic calibration) is a folder under
recordings/calibration/ named <date_time>_<kind>_<profile>. Each part (one
profile or one set of settings tried) is a landmarks recording,
<part>.jsonl, whose header carries the settings and the labels task, profile
and config. events.jsonl lists the runner's events, one per line, tagged
with their part. run.json says what the run was and how it ended; a run
that never closed reads as interrupted.
"""

from __future__ import annotations

import json
from dataclasses import asdict, dataclass
from datetime import datetime
from pathlib import Path

from tenmark_tracker.prompts import PromptRunner
from tenmark_tracker.session import Frame, SessionWriter, read_session

RUN_FORMAT = "tenmark-calibration-run"
RUN_VERSION = 1
CALIBRATION_DIR = Path(__file__).resolve().parent.parent / "recordings" / "calibration"


@dataclass(frozen=True)
class PartRecord:
    name: str
    settings: dict
    frames: list[Frame]
    events: list[dict]


@dataclass(frozen=True)
class RunRecord:
    kind: str
    profile: str | None
    parts: list[PartRecord]
    verdict: dict | None
    interrupted: bool


class RunLog:
    def __init__(self, root: Path | str, kind: str, profile: str | None, now: datetime) -> None:
        self.kind = kind
        self.profile = profile
        self.folder = Path(root) / f"{now:%Y-%m-%d_%H-%M-%S}_{kind}_{profile or 'none'}"
        self.folder.mkdir(parents=True, exist_ok=False)
        self._parts: list[dict] = []
        self._run = {"format": RUN_FORMAT, "version": RUN_VERSION, "kind": kind, "profile": profile,
                     "started": now.isoformat(timespec="seconds"), "parts": self._parts,
                     "verdict": None, "interrupted": True}
        self._events = open(self.folder / "events.jsonl", "a", encoding="utf-8", newline="\n")
        self._save()

    def start_part(self, name: str, settings: dict, header: dict) -> SessionWriter:
        if any(part["name"] == name for part in self._parts):
            raise ValueError(f"Part {name!r} is already in this run")
        self._parts.append({"name": name, "settings": dict(settings)})
        self._save()
        return SessionWriter(self.folder / f"{name}.jsonl", {
            **header,
            "labels": {"task": self.kind, "profile": self.profile or "none", "config": name},
            "calibration": {"part": name, "settings": dict(settings)},
        })

    def event(self, part: str, event: dict) -> None:
        self._events.write(json.dumps({"part": part, **event}, separators=(",", ":")) + "\n")
        self._events.flush()

    def close(self, verdict, interrupted: bool) -> None:
        self._run["verdict"] = None if verdict is None else asdict(verdict)
        self._run["interrupted"] = interrupted
        self._save()
        self._events.close()

    def _save(self) -> None:
        (self.folder / "run.json").write_text(json.dumps(self._run, indent=2) + "\n", encoding="utf-8")


class RecordedPrompts:
    """A PromptRunner whose frames and events are kept as one part of a run."""

    def __init__(self, log: RunLog, part: str, settings: dict, header: dict, needed: int) -> None:
        self.log = log
        self.part = part
        self.runner = PromptRunner(needed)
        self._writer = log.start_part(part, settings, header)
        self._open = True

    def update(self, frame: Frame) -> list[dict]:
        if self._open:
            self._writer.write(frame)
        events = self.runner.update(frame)
        for event in events:
            self.log.event(self.part, event)
        if self.runner.done:
            self.close()
        return events

    def void(self) -> None:
        self.runner.void()

    def close(self) -> None:
        if self._open:
            self._writer.close()
            self._open = False


def read_run(folder: Path | str) -> RunRecord:
    folder = Path(folder)
    run = json.loads((folder / "run.json").read_text(encoding="utf-8"))
    if (run.get("format"), run.get("version")) != (RUN_FORMAT, RUN_VERSION):
        raise ValueError(f"{folder}: not a {RUN_FORMAT} version {RUN_VERSION} run")
    lines = (folder / "events.jsonl").read_text(encoding="utf-8").splitlines()
    events = [json.loads(line) for line in lines if line.strip()]
    parts = []
    for part in run["parts"]:
        own = [{k: v for k, v in e.items() if k != "part"} for e in events if e.get("part") == part["name"]]
        parts.append(PartRecord(part["name"], part["settings"], read_session(folder / f"{part['name']}.jsonl").frames, own))
    return RunRecord(run["kind"], run["profile"], parts, run["verdict"], run["interrupted"])
