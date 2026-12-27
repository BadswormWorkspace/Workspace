# Tenmark tracker

The Python process that reads the webcam, tracks hands with MediaPipe and,
from M0 stage 3 onwards, recognizes Tenmark's symbols. It stores hand
coordinates only, never camera images. Plan: the **M0 plan** tab of the
Workspace card (`workspace/2026-12-25_ninjutsu-game-ee349b0e/m0-plan.md`).
Library choices and licences: [integration brief](../integration-brief.md).

## Setup (Windows, Python 3.12)

Run in this folder. Nothing is installed outside `.venv/`.

```powershell
py -3.12 -m venv .venv
.venv\Scripts\python -m pip install --require-hashes --only-binary=:all: --no-cache-dir -r requirements.txt
.venv\Scripts\python -m pip check
.venv\Scripts\python fetch_model.py
```

`requirements.txt` pins MediaPipe 0.10.21 on purpose; newer Windows releases
send usage data to Google. Read the integration brief before changing it.

## Commands

```powershell
# Tests (no camera needed)
.venv\Scripts\python -m unittest discover -s tests -t .

# Environment check: versions, model, webcam frame rate (q or Esc closes the window)
.venv\Scripts\python check_env.py --seconds 30
.venv\Scripts\python check_env.py --no-window --seconds 10
```

`check_env.py` uses DirectShow by default (`--backend dshow`). On the owner's
PC, Media Foundation (`--backend msmf`) took about 11 s to open and repeated
about half of the frames.

### Live view, recorder and replayer (stage 1)

```powershell
# Mirrored preview with both hands' skeletons; q or Esc stops
.venv\Scripts\python live_view.py

# Record landmarks to recordings/<date>_<time>_<labels>.jsonl
.venv\Scripts\python live_view.py --record --label task=raises --seconds 120

# Left-handed owner: the left hand gestures (drawn green)
.venv\Scripts\python live_view.py --left-handed

# Open the camera driver's settings dialog at the start
.venv\Scripts\python live_view.py --camera-settings

# Draw a recording again without the camera; space pauses
.venv\Scripts\python replay.py recordings\<file>.jsonl
.venv\Scripts\python replay.py recordings\<file>.jsonl --no-window
```

Both print a summary at the end: frame rate, tracker time per frame, frames
with no, one or two hands, brief detections, each raise with its delay, and
the entries with no hand found.

- **Handedness** is the subject's own hand, worked out on the unmirrored frame;
  only the preview is mirrored. The gesture hand (the mouse hand) is green, the
  other orange.
- **Raise delay**: a hand counts once it is tracked for 3 frames in a row. A
  raise follows at least 0.5 s without a hand. Its entry is the start of the
  burst of motion in the bottom fifth of the image that leads up to it (above
  0.3% of the band changed, peaking above 1%), looking back at most 1 s; the
  delay runs from that frame's arrival to the end of the tracker's work on the
  first frame with landmarks. Arm movement can make the entry early, so the
  delay can be overstated, not understated. See `tenmark_tracker/raises.py`.
- **Entries with no hand found**: a burst of motion in the bottom band, peaking
  above 1%, with no tracked hand from 0.5 s before it to 1 s after it. Usually
  a raise the tracker missed; something else moving in the band also counts.
- **Recordings also hold one motion number per frame**: the share of the bottom
  band that changed since the previous frame. It is not an image and the image
  cannot be rebuilt from it.
- **Recordings** are JSON lines: a session header, then one line per frame
  with its time, the tracker's time, the bottom-band motion and, per hand, 21
  landmarks, 21 world landmarks, handedness and score. Floats are written in
  full, so a replay gives exactly the live values. Format:
  `tenmark_tracker/session.py`.

### Light profiles and calibration (stage 1)

A light profile is a set of webcam values that works in one light (daylight,
evening lamps…). Profiles live in `camera_profiles.json`, next to this file:
they are personal to this PC and camera and ignored by Git.

```powershell
# Find settings for the light right now and save them as a verified profile
.venv\Scripts\python calibrate.py auto day

# Settings screen: a slider per webcam value, live raise counts;
# v verifies, x voids a prompt, s saves, d puts the original values back, q quits
.venv\Scripts\python calibrate.py manual evening-room

# Which profile works in the light right now? (five raises per profile)
.venv\Scripts\python calibrate.py check
.venv\Scripts\python calibrate.py check day

# List, delete, put the camera back after a crash, recompute a recorded run
.venv\Scripts\python calibrate.py list
.venv\Scripts\python calibrate.py delete day
.venv\Scripts\python calibrate.py restore
.venv\Scripts\python calibrate.py recompute <run folder name>
```

- **Prompts.** Check, calibration and verification show one instruction at a
  time: raise the gesture hand from below, at your side, then lower it out of
  view. If you did not raise when asked, `x` voids that prompt; `q` or Esc
  stops the run.
- **Pass rule** (the owner's): every prompted raise is found (none missed, none
  timed out); at the first frame with landmarks the lowest landmark is at
  y ≥ 0.95, so the hand was found while it crossed the bottom edge; and the
  p95 of the delays is at most 200 ms. A check uses five raises, a
  verification ten. A raise that came in from the side has no delay and is
  asked again; after twice the raises needed the run ends as "delay not
  measurable". See `tenmark_tracker/prompts.py`.
- **Automatic calibration** tries, each step from the best so far: the camera
  as it is; backlight compensation off or on; automatic exposure and fixed
  values one step around the current one; gain at a third and two thirds of
  its range, only if nothing passed yet. Configurations rank by missed
  raises, then p95, then frame rate. The best is verified with ten raises and
  saved only if the verification passes; otherwise the program names the
  configuration that came closest. See `tenmark_tracker/search.py`.
- **The camera is put back.** Every program that changes the webcam
  restores the values it found the first time (`original` in the profiles
  file) when it ends. Whether exposure is automatic cannot be read on the
  AUKEY PC-W1, so the original is taken as automatic.
- **Run folders.** Each check, calibration and verification writes
  `recordings/calibration/<date>_<time>_<kind>_<profile>/`: one landmark
  session per part (labels `task`, `profile`, `config`, settings in the
  header), `events.jsonl` with the prompts and their outcomes, and `run.json`.
  `calibrate.py recompute` replays the prompts from them and compares each
  verdict with the live one. No images are stored.

`live_view.py` runs the check before its session and records with the
profile that passed; the session header's `camera` holds the profile, its
settings and any not applied. With no profile passing it stops and suggests
`calibrate.py auto` or `manual`. Options: `--profile NAME` checks only that
one, `--no-check` applies it (or the last used) without a check,
`--no-profile` leaves the camera as it is. With `--no-window` there is no
check and the last used profile is applied.

## Layout

| Path | Contents |
|---|---|
| `tenmark_tracker/` | Package: `hand_tracker.py` (the only module that imports MediaPipe); `hands.py`, `session.py`, `features.py`, `live.py`, `capture_loop.py`, `motion.py`, `raises.py`, `live_raises.py`, `prompts.py`, `overlay.py`, `report.py`, `camera.py`, `camera_settings.py`, `profiles.py`, `run_log.py`, `check.py`, `search.py`, `settings_screen.py`, `model_file.py`, `timing.py` |
| `live_view.py`, `replay.py`, `calibrate.py` | Stage 1 programs |
| `probe_camera.py` | Finds which webcam settings OpenCV can set and restore (writes to the camera) |
| `tests/` | `unittest` tests |
| `models/` | `hand_landmarker.task`, downloaded and verified; ignored by Git |
| `recordings/` | Landmark sessions and `calibration/` run folders; ignored by Git except `recordings/fixtures/` |
| `camera_profiles.json` | Light profiles and the camera's original values; ignored by Git |
