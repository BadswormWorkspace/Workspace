# M0 plan: recognition prototype

**Outcome:** a Python program on the owner's PC that recognizes Tenmark's
candidate seals, runes, two-hand seal and deflect gesture from the webcam,
records and replays sessions, and measures accuracy and delay. The symbol set
for M1 is then chosen on evidence. It answers one question: can the owner's
webcam and room recognize the symbols reliably and fast enough?

**Status:** planned on 2026-12-26; the owner confirmed the pass rules the same
day. Stage 0 is done and accepted by the owner. Stage 1 is built; its agent
checks pass; light profiles and calibration were added to it on
2026-12-26 and are not built yet. The owner approved
stage 2's candidate list and the deflect form. Stages 3 to 6 are not
started.

| Stage | Agent checks | Live | Owner |
|---|---|---|---|
| 0 | Passed | Passed | Accepted, 2026-12-26 |
| 1 | Passed, 2026-12-26 | In progress | Pending |
| 2 | List proposed, 2026-12-26 | Not started | List approved, 2026-12-26 |
| 3–6 | Not started | Not started | Not started |

**Exists:** the game sheet (`projects/tenmark/README.md`), the hand-tracking
research in the **Hand tracking** tab, and the stage 0 environment in
`projects/tenmark/tracker/`: Python 3.12.10 in a virtual environment,
MediaPipe 0.10.21, the verified Hand Landmarker model, an adapter, tests and an
environment check. Godot 4.8 is installed but not used in M0.
**Setup (owner, 2026-12-26):** the webcam sits on top of the monitor. The hand
that normally holds the mouse gestures: the right by default, with a
left-handed option that swaps the roles.
**Webcam (measured in stages 0 and 1):** AUKEY PC-W1, 640×480, declared up to
30 fps. It delivered about 14 frames per second in the owner's usual room
light and 21 to 29.5 with daylight from the window: the rate follows the
light.
**Missing:** stages 1 to 6.

## Rules for this milestone

- **Nothing is installed or built until the owner says so.** The owner approves
  the install method before stage 0 runs.
- **Libraries** follow [library integration](../../processes/library-integration.md):
  pinned versions, licences read from the source, and an adapter so the
  recognizer code does not call MediaPipe directly.
- **No external API, no paid service (owner).** The tracker opens no network
  connection while it runs. Camera frames never leave the PC and are never
  saved. A library update needs a network check first (see stage 0).
- **Landmarks only.** Recordings store hand coordinates, never camera images.
  The owner also agreed (stage 1) to one motion number per frame: the share of
  the image's bottom band that changed, used to time a hand's entry.
  Debug video clips, if any, stay out of Git. Only a small set of recordings,
  used as test fixtures, is committed.
- **No Godot in M0.** The output is engine-independent: JSON recordings and
  symbol events with timestamps.
- **Three kinds of result stay separate:** the agent's checks passed, the
  behaviour works live, and the owner accepted it.
- **Evidence:** each stage records its commands and raw output in
  `projects/tenmark/evidence/m0-stage-<n>.md`.

Layout, under `projects/tenmark/`: code in `tracker/`, tests in
`tracker/tests/`, recordings in `tracker/recordings/` (ignored by Git except
`tracker/recordings/fixtures/`).

## Pass rules (confirmed by the owner on 2026-12-26)

The values and reasons were proposed by the agent; the owner accepted them.

| Rule | Value | Why |
|---|---|---|
| Tracking test | A symbol's required hands are tracked in at least 95% of the frames of every hold | A symbol that drops out mid-hold will feel unfair in the game |
| Accuracy | At least 95% correct per symbol, on sessions not used for tuning | The agent's reading of the anti-goal "missed symbols feel like the game's fault": about one miss in twenty casts |
| False triggers | At most 1 per minute of ordinary movement (typing, reaching for the mouse, touching the face) | Spurious casts are worse than misses |
| Seal delay | Confirmed within 400 ms of the hand reaching the pose | Includes the short hold that confirms a seal |
| Rune delay | Classified within 150 ms of the end of the stroke | The stroke itself is the player's time; recognition should not add to it |
| Deflect delay | Confirmed within 300 ms of the hand entering the view | Includes finding the hand again; M1 announces enemy hits to cover it |
| Rune orientation | Correct in at least 95% of strokes | Orientation decides where a shape faces on the grid |
| Enough symbols | At least 3 one-hand seals, 3 runes, 1 two-hand seal and deflect pass | The smallest alphabet M1 needs |

Delays are measured from the frame's arrival in the program. The camera's own
capture delay cannot be measured this way, so the owner also judges the felt
delay in stage 6.

## Stages

### 0. Environment ready

- **Output:**
  - A Python version that the pinned MediaPipe release supports on Windows,
    checked on PyPI, and a virtual environment in `tracker/` that Git ignores.
  - Pinned versions of `mediapipe`, `opencv-contrib-python` and `numpy`.
    MediaPipe requires `opencv-contrib-python`; adding `opencv-python` too
    would install two conflicting `cv2` packages.
  - The Hand Landmarker model file, with its source URL and SHA-256 recorded.
  - An integration brief following the library integration process, covering
    the licences read from the sources (MediaPipe, OpenCV, the model card) and
    the $Q licence (New BSD), whose copyright notice the port keeps. The
    repository's third-party notices are updated.
- **Check:** a script prints the versions and opens the webcam, showing frames
  and the measured frame rate. It exits with code 0. A test loads the model.
- **Result (2026-12-26):**
  - **Built:** `tracker/requirements.txt` with MediaPipe's own Python 3.12 lock
    for 0.10.21 and wheel hashes; `fetch_model.py`; the adapter
    `tenmark_tracker/hand_tracker.py`; `check_env.py`; `unittest` tests. Brief:
    `projects/tenmark/integration-brief.md`. Raw output:
    `projects/tenmark/evidence/m0-stage-0.md`.
  - **Changed approach:** the first install used MediaPipe 1.5.0, the latest
    release. Its Windows library sends usage data to `play.googleapis.com`
    (its privacy notice says so, and a test run without a camera opened the
    connection). Windows releases from 0.10.30 contain the same logger. The
    owner chose 0.10.21, the last release without it; a run of 0.10.21 opened
    no connection. It is almost two years old and receives no fixes.
  - **Webcam:** the default Windows capture backend (Media Foundation) took
    about 11 s to open and repeated about half of the frames to reach a
    reported 30 fps. DirectShow opens in about 1 s with no repeated frames, so
    the tracker uses it.
  - **Agent checks passed:** every test, the network check, landmarks read from
    MediaPipe's public test images, and the environment check without a window
    (exit code 0).
  - **Works live:** the owner ran the check with the preview window for 30
    seconds in the usual playing light: mirrored image, frame-rate label,
    14.2 fps, exit code 0.
  - **Owner accepted** stage 0 on 2026-12-26.

### 1. Live view, recorder and replayer

- **Output:**
  - A window with a mirrored preview, both hands' skeletons, handedness labels
    (taken from the unmirrored data), frame rate and processing time per frame.
  - A recorder that saves sessions as JSON lines: a timestamp, then for each
    hand 21 landmarks, world landmarks, handedness and score, plus labels.
  - A replayer that draws a session again without the camera.
- **Check:**
  - Replaying a recorded session gives the same features as live processing,
    tested automatically.
  - The overlay follows the owner's hands.
  - The delay from a hand entering the view to its first tracked landmarks is
    measured over repeated raises and recorded.
- **Result so far (2026-12-26):**
  - **Built:** `live_view.py` (mirrored preview, skeletons, handedness and
    score, frame rate, tracker time, `--record`, `--label`, `--left-handed`,
    `--camera-settings`) and `replay.py`, on modules for the session format,
    features, raise delays and drawing. Reading and replaying a session does
    not load MediaPipe. Raw output: `projects/tenmark/evidence/m0-stage-1.md`.
  - **How the raise delay is measured:** frames are never saved, so the entry
    of a hand is taken from motion in the bottom fifth of the image, kept as
    one number per frame in the recording (the share of the band that changed;
    not an image), which the owner agreed to keep. A
    hand counts once tracked for 3 frames in a row; a raise follows at least
    0.5 s without one; the entry is the start of the motion burst before it.
    Arm movement can make the entry early, so the delay can be overstated, not
    understated. Resolution: one frame.
  - **Handedness:** on MediaPipe's test images the label is the hand as it
    appears, so the unmirrored webcam frame needs no swap.
  - **Agent checks passed:** every test, including replay equals live; the same
    comparison with the real tracker on test images and on 10 s of webcam (no
    feature differs); both programs without a window.
  - **Works live (owner, 2026-12-26):** the overlay follows the hands; the
    right hand is green and `Right`, the left orange and `Left`. The replay
    window repeats a recorded session as it was made.
  - **Raise delay (daylight, 29.5 fps, 21 of 22 raises):** from the hand
    entering the view to its first landmarks, p50 91 ms, p95 141 ms, max
    144 ms.
  - **Found:** the first 1 to 5 frames of every raise were labelled `Left`
    although the right hand was raised, and `Left` returned for single frames
    while the wrist was below the frame. The first correctly labelled frame
    came p50 164 ms, max 250 ms after entry. Recognizers must not trust a
    hand's label at entry. Single-frame detections at one fixed spot appeared
    in room light and not in daylight. The 14 fps in room light is probably
    the camera's exposure priority.
  - **Found at 09:16 (owner, 2026-12-26):** in a session labelled room light,
    still at 28 fps, the hand was often not found until the owner brought it
    in front of the face. Four raises were never detected, against none of 42
    at 08:36. The cause is not yet known.
  - **Light profiles and calibration (owner, 2026-12-26):** the owner asked
    for a repeatable way to set the app up for each light situation (day,
    night, lamps) and confirm it works. Design approved the same day:
    `projects/tenmark/design/calibration.md`. It adds named light profiles, a
    settings screen with sliders, a check at start and an automatic
    calibration. A profile passes when every prompted raise is found, the hand
    is found while still crossing the bottom edge, and the delay from entry
    to landmarks has a p95 of at most 200 ms (rule set by the owner).
  - **Pending:** building the profiles and calibration, in the design's order:
    probe (with the owner), profiles and settings screen, check at start,
    automatic calibration. Acceptance when two profiles pass their
    verification, one in daylight and one in the evening room light.

### 2. Candidate symbols and recordings

- **Output:**
  - A candidate list with more symbols than M1 needs, so some can fail:
    roughly 6 one-hand seals, 6 runes, 3 two-hand seals (side by side or
    touching, never interlocked) and the deflect gesture. They are original
    shapes, chosen with fingertips visible to the camera; the owner approves
    the list. Proposal: a "pen" pose (index finger extended, other fingers
    curled) starts and ends a rune stroke.
  - A recording protocol in the final seated setup: about 30 takes per symbol
    over at least three sessions, in at least two lighting conditions, plus
    "none" sessions of ordinary movement.
  - Sessions split into tuning and held-out sets by session, not by take.
- **Check:** the dataset index lists takes per symbol and session. The tracking
  test runs on every candidate and drops those that fail, with a report.
- **Needs from the owner:** approval of the candidate list. Recordings are made
  in the final setup: seated, webcam on top of the monitor, gesturing with the
  mouse hand.
- **Candidate list:** in the **Symbol candidates** tab, approved by the owner
  on 2026-12-26 (evidence: `projects/tenmark/evidence/m0-stage-2.md`).
  Recording starts after stage 1 is accepted.

### 3. Seal recognizer

- **Output:**
  - Features independent of hand position, size and rotation: wrist-relative,
    scaled by the palm, plus finger angles.
  - Rules where they suffice, then a small classifier trained on the tuning set
    with a `none` class. k-nearest neighbours in NumPy needs no extra library.
  - For two-hand seals, both hands' features ordered by handedness, plus their
    relative offset.
  - For the left-handed option, left-hand landmarks are mirrored into the
    right-hand frame, so one classifier serves both. Runes need no mirroring:
    they are strokes in screen space.
  - Confirmation by a short hold, with hysteresis and a neutral state.
- **Check:**
  - A confusion matrix on held-out sessions.
  - Per-symbol accuracy, false triggers per minute on "none" sessions and
    confirmation delay, all against the pass rules.

### 4. Rune recognizer

- **Output:**
  - The index fingertip path while the pen pose is held, smoothed and projected
    to 2D.
  - A Python port of $Q.
  - Orientation from the raw stroke, separate from $Q, which ignores position
    and size.
- **Check:**
  - The port gives the same results as the original JavaScript on the same
    sample gestures, tested automatically.
  - Held-out accuracy, orientation accuracy and delay after the end of the
    stroke, against the pass rules.

### 5. Deflect gesture

- **Output:** a recognizer for deflect. The owner chose its form on
  2026-12-26: an open palm to the camera, all five fingers out, raised fast
  into view. It is recognized from the finger states, the palm orientation and
  the hand's speed in its first frames, without waiting for the Left or Right
  label. The sideways sweep of the open hand is kept for another use.
- **Check:**
  - Delay from the hand entering the view to a confirmed deflect.
  - False deflects on "none" sessions.
  - Confusion between deflect and the start of a cast. Both begin by raising a
    hand, so this is the main risk of this stage.

### 6. Report and owner trial

- **Output:**
  - A report script that writes the evidence file: tracking test, confusion
    matrices, accuracy, false triggers and delays for every candidate.
  - A practice mode: the owner performs symbols and sees the recognized
    sequence, with a few sample combos of 2–3 symbols matched through a prefix
    tree.
- **Check:**
  - The owner practises for about ten minutes at M1's pace (2–3 skills a
    minute), then reports arm fatigue, felt delay, and whether misses felt like
    the owner's fault or the program's.
  - The symbols that passed are recorded in the game sheet, closing its open
    question on the exact symbols.

## Optional extensions

- Symbol events sent over UDP on localhost, with a minimal Godot script that
  prints them. This may instead be M1's first stage.
- A tuning view for the One Euro filter.
- A held-out session made with the other hand, to check the left-handed
  mirroring.
- An image-based classifier, only if the owner wants a two-hand seal that fails
  the landmark tracking test.

## Order and dependencies

Stage 0, then 1, then 2. Stages 3, 4 and 5 share the recordings and can
proceed in any order. Stage 6 comes last.

## Risks

- MediaPipe may not publish Windows wheels for the newest Python. Stage 0 picks
  the version from PyPI, not from memory.
- MediaPipe is pinned to 0.10.21 (February 2025) because newer Windows releases
  send usage data to Google. A bug in 0.10.21 cannot be fixed by updating
  without breaking the no-external-API rule.
- Lighting, background and the webcam's frame rate affect every result. The
  final setup is used from stage 2 onwards, because recordings do not carry over
  between setups.
- The webcam delivered about 14 frames per second, about 70 ms apart, at night
  and in the owner's usual playing light, although it declares 30. That leaves
  few frames inside the 300 ms deflect and 400 ms seal budgets, and the tracker
  adds about 35 ms per frame. The model card also lists low light as untested.
  Stage 1 has the owner try the camera's exposure priority setting; if the rate
  stays low, more light comes before any change to the pass rules, which only
  the owner can change.
- A fixed spot in the room is detected as a hand for single frames in room
  light (stage 1). Left alone, it could trigger false symbols later.
- Handedness is wrong in a hand's first frames and flickers while the wrist is
  out of view (stage 1). The deflect budget of 300 ms already spends about
  160 ms, up to 250 ms, before the right label in daylight, and room light is
  slower. Stage 5 may need to recognize deflect without trusting the label, or
  the recording protocol may need the whole hand, wrist included, in view.
- Finding the hand may depend on the scene: in one session (stage 1, 09:16)
  raises at the side were missed until the hand was in front of the face. A
  raise the tracker does not see would make deflect fail. Stage 1 looks for
  the cause before acceptance.
- Deflect and the start of a cast may be confused (stage 5).
- Mid-air accuracy of $Q is unknown; it was designed for touch and pen.
- Finding the hand again may be slow. That would lengthen enemy telegraphs in
  M1 rather than block M0.
