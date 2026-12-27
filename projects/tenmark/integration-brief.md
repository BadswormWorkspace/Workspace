# Integration brief: MediaPipe Hand Landmarker (Tenmark tracker)

Written for M0 stage 0 on 2026-12-26, following
[library integration](../../processes/library-integration.md). Raw commands
and output: [evidence/m0-stage-0.md](evidence/m0-stage-0.md).

## Source and version

- **MediaPipe 0.10.21** from PyPI, wheel
  `mediapipe-0.10.21-cp312-cp312-win_amd64.whl`; source tag `v0.10.21`
  (commit `cad7f3ab99ebf175947e40c5252c642612aae927`) in
  `google-ai-edge/mediapipe`. Released 2025-02-06.
- **Licence:** Apache-2.0, read in `mediapipe-0.10.21.dist-info/LICENSE`.
- **Why not the latest release (1.5.0, 2026-12-18):** Windows wheels from
  0.10.30 onwards contain a usage logger that sends data to
  `play.googleapis.com`. 1.5.0 opened that connection in a test run without a
  camera. The owner's rule for M0 is no external API, and the owner chose
  0.10.21 on 2026-12-26. Evidence, section 7.
- **Risk recorded:** 0.10.21 is almost two years old and receives no fixes.
  Moving to a newer release needs a new network check first.
- **Dependencies:** MediaPipe's own lock for Python 3.12 at `v0.10.21`, pinned
  with hashes in `tracker/requirements.txt`. It includes jax, jaxlib, scipy and
  sentencepiece, which MediaPipe's metadata requires and the tracker does not
  use.

## Route

No engine route in M0. A separate Python 3.12 process reads the webcam with
OpenCV and runs MediaPipe; Godot is not involved. In M1 the process sends
symbol events to Godot over UDP on localhost.

## Contract

MediaPipe calls used, all inside `tracker/tenmark_tracker/hand_tracker.py`:

```python
from mediapipe.python import Image, ImageFormat
from mediapipe.tasks.python import vision
from mediapipe.tasks.python.core.base_options import BaseOptions

options = vision.HandLandmarkerOptions(
    base_options=BaseOptions(model_asset_path=str(path)),
    running_mode=vision.RunningMode.VIDEO,
    num_hands=2,
    min_hand_detection_confidence=0.5,
    min_hand_presence_confidence=0.5,
    min_tracking_confidence=0.5,
)
landmarker = vision.HandLandmarker.create_from_options(options)
result = landmarker.detect_for_video(Image(image_format=ImageFormat.SRGB, data=rgb), timestamp_ms)
# result.handedness[i][j].category_name / .score
# result.hand_landmarks[i][k].x / .y / .z        (normalized image coordinates)
# result.hand_world_landmarks[i][k].x / .y / .z  (metres)
landmarker.close()
```

The rest of the tracker calls only the adapter:
`HandTracker(model_path, num_hands, ...)`,
`HandTracker.detect(frame_bgr, timestamp_ms) -> list[TrackedHand]` and
`close()`. `TrackedHand` holds `handedness` ("Left" or "Right" for the
subject's own hand in an unmirrored frame), `score`, and two `(21, 3)` arrays.
Timestamps must increase from call to call.

## Model

| Field | Value |
|---|---|
| File | `hand_landmarker.task` (float16, full), 7,819,105 bytes |
| SHA-256 | `fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1` |
| URL | `https://huggingface.co/litert-community/MediaPipe-HandLandmarker-Full/resolve/74806d5014cdd5bd6ce94a80a0e4e93ae4cf2f9b/hand_landmarker.task` (the official guide's link, pinned to a commit) |
| Mirror | `https://storage.googleapis.com/mediapipe-models/hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task` (same bytes) |
| Licence | Apache-2.0: "Licensed under Apache License, Version 2.0" on page 2 of the model card PDF, *Model Card Hand Tracking (Lite_Full) with Fairness Oct 2021* (SHA-256 `43127ff8a92e22717f0d8c30dab3efef4641a29cbf50b15ae3de001be94ab76b`) |
| Stored | `tracker/models/`, ignored by Git; `tracker/fetch_model.py` downloads it and keeps it only if size and SHA-256 match |

The model card lists low light and motion blur among untested conditions
(page 3). Both matter in the owner's room.

## Other licences read

| Component | Version | Licence, as read | Note |
|---|---|---|---|
| opencv-contrib-python | 4.10.0.84 | Packaging scripts MIT (`LICENSE.txt`); OpenCV binaries Apache-2.0; bundled FFmpeg LGPL-2.1; libvpx BSD-3-Clause (`LICENSE-3RD-PARTY.txt`) | Installed only because MediaPipe requires it |
| NumPy | 1.26.4 | BSD-3-Clause; bundled OpenBLAS BSD-3-Clause, LAPACK BSD-3-Clause-Attribution, GCC runtime GPL-3.0 with the GCC Runtime Library Exception (`LICENSE.txt`) | |
| jax, jaxlib, sentencepiece, ml-dtypes, absl-py, flatbuffers | lock | Apache-2.0 (package metadata) | Required by MediaPipe; unused |
| scipy, protobuf, contourpy, cycler, kiwisolver, pycparser | lock | BSD (package metadata) | |
| attrs, opt-einsum, cffi, fonttools, pyparsing, six, sounddevice | lock | MIT (package metadata) | |
| matplotlib | 3.9.2 | Matplotlib licence (PSF-based, package metadata) | |
| pillow | 10.4.0 | HPND (package metadata) | |
| packaging, python-dateutil | lock | Apache-2.0 or BSD, dual (package metadata) | |

## $Q recognizer (for stage 4)

- Source: `https://depts.washington.edu/acelab/proj/dollar/qdollar.js`,
  read on 2026-12-26 (SHA-256
  `7ac7b71c7bccfab928d2096162e5b702ef00f35a1b47c85bf2e5f945fdf107c5`), linked
  from the $Q project page.
- Licence: "New BSD License" (BSD-3-Clause). Copyright (c) 2018-2019, Nathan
  Magrofuoco, Jacob O. Wobbrock, Radu-Daniel Vatavu, and Lisa Anthony.
- Duties for the Python port: keep the copyright notice, the three conditions
  and the disclaimer in the port's source header; do not use the universities'
  or contributors' names to endorse the game. The header asks that the
  MobileHCI '18 paper be cited. The repository's third-party notices gain a $Q
  entry when the port is added.

## Distribution

Nothing third-party is committed. The virtual environment and the model stay
out of Git, and the game is for the owner's PC only. If Tenmark were ever
distributed with these binaries, the Apache-2.0 notice duties and the LGPL-2.1
terms of FFmpeg in the OpenCV wheel would apply.

## Acceptance

- **Given** the owner's PC (Windows 11, Python 3.12.10, webcam AUKEY PC-W1),
  the virtual environment installed from `requirements.txt` and the verified
  model,
- **when** `.venv\Scripts\python -m unittest discover -s tests -t .` and
  `.venv\Scripts\python check_env.py` run in `projects/tenmark/tracker/`,
- **then** every test passes, and the check prints the versions, verifies and
  loads the model, receives camera frames and exits with code 0.
- **And** the tracker opens no network connection while MediaPipe runs.

**Failure cases:** a missing model raises `ModelFileError`, naming the path and
`fetch_model.py`; a wrong size or SHA-256 is refused, and a bad download is
deleted; a camera index that does not exist makes the check print
`FAILED to open` and exit 1.

**Human check:** the owner runs `check_env.py` with its window for 30 seconds,
in the room's usual light. It passes if the mirrored preview shows the owner's
image and moves like a mirror, the frame rate label appears, and the script
exits with code 0.
