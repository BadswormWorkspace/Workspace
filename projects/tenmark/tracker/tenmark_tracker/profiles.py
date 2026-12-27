"""Named light profiles: webcam settings for one light situation each.

All profiles live in one JSON file (camera_profiles.json beside the tracker,
ignored by Git). The file also keeps the camera's original values from
before the first change, so every program can put them back, and the
profile used last.
"""

from __future__ import annotations

import json
import os
import re
from dataclasses import asdict, dataclass
from pathlib import Path

FORMAT = "tenmark-camera-profiles"
VERSION = 1
_NAME = re.compile(r"^[a-z0-9][a-z0-9-]{0,31}$")


class ProfileFormatError(ValueError):
    """The profiles file cannot be read."""


@dataclass(frozen=True)
class Verification:
    passed: bool
    reason: str
    counted: int
    missed: int
    p95_ms: float | None
    date: str


@dataclass(frozen=True)
class Profile:
    name: str
    settings: dict[str, float]
    source: str
    created: str
    verification: Verification | None


def valid_name(name: str) -> bool:
    return bool(_NAME.match(name))


class ProfileStore:
    def __init__(self, path: Path | str) -> None:
        self.path = Path(path)
        self._profiles: dict[str, Profile] = {}
        self.original: dict[str, float] | None = None
        self.last_used: str | None = None

    def load(self) -> "ProfileStore":
        if not self.path.exists():
            return self
        try:
            data = json.loads(self.path.read_text(encoding="utf-8"))
            if data.get("format") != FORMAT or data.get("version") != VERSION:
                raise ValueError(f"not a {FORMAT} file, version {VERSION}")
            profiles = {}
            for name, item in data["profiles"].items():
                check = item.get("verification")
                profiles[name] = Profile(
                    name=name,
                    settings={k: float(v) for k, v in item["settings"].items()},
                    source=item["source"],
                    created=item["created"],
                    verification=Verification(**check) if check else None,
                )
        except (ValueError, KeyError, TypeError, AttributeError) as error:
            raise ProfileFormatError(f"{self.path}: {error!r}") from error
        self._profiles = profiles
        self.original = data.get("original")
        self.last_used = data.get("last_used")
        return self

    def save(self) -> None:
        data = {
            "format": FORMAT,
            "version": VERSION,
            "original": self.original,
            "last_used": self.last_used,
            "profiles": {
                name: {k: v for k, v in asdict(p).items() if k != "name"} for name, p in self._profiles.items()
            },
        }
        temporary = self.path.with_name(self.path.name + ".tmp")
        temporary.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
        os.replace(temporary, self.path)

    def names(self) -> list[str]:
        return sorted(self._profiles)

    def get(self, name: str) -> Profile:
        return self._profiles[name]

    def put(self, profile: Profile) -> None:
        if not valid_name(profile.name):
            raise ValueError(f"Profile name {profile.name!r}: use lowercase letters, digits and hyphens, up to 32")
        self._profiles[profile.name] = profile

    def delete(self, name: str) -> None:
        del self._profiles[name]
        if self.last_used == name:
            self.last_used = None

    def mark_used(self, name: str) -> None:
        self.get(name)
        self.last_used = name

    def remember_original(self, settings: dict[str, float]) -> None:
        if self.original is None:
            self.original = dict(settings)
