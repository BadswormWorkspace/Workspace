"""Reading, applying and probing the webcam's settings through OpenCV.

On the owner's AUKEY PC-W1 through DirectShow, OpenCV reads these settings
but cannot read whether exposure is automatic (CAP_PROP_AUTO_EXPOSURE returns
-1). That state is the pseudo-setting EXPOSURE_AUTO: 1.0 automatic, 0.0
manual. It is written but never read. Setting a fixed exposure makes the
exposure manual.
"""

from __future__ import annotations

from dataclasses import dataclass

import cv2

SETTING_PROPS = {
    "brightness": cv2.CAP_PROP_BRIGHTNESS,
    "contrast": cv2.CAP_PROP_CONTRAST,
    "saturation": cv2.CAP_PROP_SATURATION,
    "gain": cv2.CAP_PROP_GAIN,
    "exposure": cv2.CAP_PROP_EXPOSURE,
    "gamma": cv2.CAP_PROP_GAMMA,
    "sharpness": cv2.CAP_PROP_SHARPNESS,
    "backlight": cv2.CAP_PROP_BACKLIGHT,
}
EXPOSURE_AUTO = "exposure_auto"

# (min, max, step) for each setting, from the probe on the owner's AUKEY
# PC-W1 (probe_camera.py, 2026-12-26; projects/tenmark/evidence/m0-stage-1.md,
# section 9.5). Each range holds only values the camera accepted and read
# back. Where it clamped a larger value, the maximum is that clamp:
# brightness 64, contrast 64, saturation 128, gain 100, sharpness 6. The
# other ends were not looked for beyond the values tried.
SETTING_RANGES: dict[str, tuple[float, float, float]] = {
    "brightness": (-64.0, 64.0, 1.0),
    "contrast": (0.0, 64.0, 1.0),
    "saturation": (0.0, 128.0, 1.0),
    "gain": (0.0, 100.0, 1.0),
    "exposure": (-13.0, -1.0, 1.0),
    "gamma": (72.0, 500.0, 1.0),
    "sharpness": (0.0, 6.0, 1.0),
    "backlight": (0.0, 2.0, 1.0),
    EXPOSURE_AUTO: (0.0, 1.0, 1.0),
}
# Setting CAP_PROP_AUTO_EXPOSURE to 1 after a fixed exposure ticked Auto again
# in the driver window (the owner's reading, 2026-12-26).
EXPOSURE_AUTO_ON_VALUE = 1.0

TOLERANCE = 0.5


@dataclass(frozen=True)
class ProbeResult:
    name: str
    original: float
    read_back: dict[float, float]
    restored: bool


def read_settings(capture) -> dict[str, float]:
    return {name: float(capture.get(prop)) for name, prop in SETTING_PROPS.items()}


def _set(capture, name: str, value: float) -> bool:
    prop = SETTING_PROPS[name]
    return bool(capture.set(prop, value)) and abs(float(capture.get(prop)) - value) <= TOLERANCE


def apply_settings(capture, settings: dict[str, float]) -> list[str]:
    """Apply settings; return the names not applied, sorted."""
    refused = []
    auto = settings.get(EXPOSURE_AUTO)
    if auto is not None:
        if auto >= 0.5:
            if not capture.set(cv2.CAP_PROP_AUTO_EXPOSURE, EXPOSURE_AUTO_ON_VALUE):
                refused.append(EXPOSURE_AUTO)
        elif "exposure" not in settings:
            if not _set(capture, "exposure", float(capture.get(cv2.CAP_PROP_EXPOSURE))):
                refused.append(EXPOSURE_AUTO)
    for name, value in settings.items():
        if name == EXPOSURE_AUTO or (name == "exposure" and auto is not None and auto >= 0.5):
            continue
        if name not in SETTING_PROPS or not _set(capture, name, value):
            refused.append(name)
    return sorted(refused)


def probe_setting(capture, name: str, values: list[float], settle=lambda: None) -> ProbeResult:
    """Set each value, read it back, then put the original back."""
    prop = SETTING_PROPS[name]
    original = float(capture.get(prop))
    read_back = {}
    for value in values:
        capture.set(prop, value)
        settle()
        read_back[value] = float(capture.get(prop))
    capture.set(prop, original)
    settle()
    return ProbeResult(name, original, read_back, abs(float(capture.get(prop)) - original) <= TOLERANCE)


def remember_camera(capture, store) -> None:
    """Keep the camera's values in the profile store before the first change.

    Only the first call ever records them. Whether exposure is automatic
    cannot be read; it is taken as automatic, as the owner saw it in the
    driver window on 2026-12-26.
    """
    if store.original is None:
        store.remember_original({**read_settings(capture), EXPOSURE_AUTO: 1.0})
        store.save()


def restore_camera(capture, store) -> list[str]:
    """Put back the remembered values; return the names not applied."""
    if store.original is None:
        return []
    return apply_settings(capture, store.original)
