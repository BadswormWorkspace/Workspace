# Light profiles, camera settings and calibration (design)

**Status:** approved by the owner on 2026-12-26, after two reads by a
reviewer whose questions are settled in it, as the owner's decisions or the
agent's calls. Not built.

## Why

On 2026-12-26 the same raise at the side was found every time at 08:36 and
missed 4 times out of 7 at 09:16, when the room light was on and the
daylight from the side was stronger (`projects/tenmark/evidence/m0-stage-1.md`,
section 8.5). The owner asked for a repeatable process that sets the app up
for the light of the moment and then confirms that it works, so that
recognition does not depend on the day's light. The game needs the same
guarantee later: a raise the tracker does not see is a failed deflect.

In the owner's words, there are several light situations (day, night, lamps
and so on), and the owner wants both **settings** and a **calibration
process**. Settings means two things, both wanted: a saved profile per light
situation, and a screen to see the webcam's values and change them by hand.

## What it does

### Light profiles

A profile is a named set of webcam settings for one light situation. The
owner chooses the names, for example `day`, `evening-lamp` or `night`. Each
profile holds:

- the settings;
- how they were found (automatic calibration or by hand);
- the date;
- the result of its last verification, or "not verified".

All profiles live in one file, `projects/tenmark/tracker/camera_profiles.json`,
ignored by Git. The file also keeps the camera's original values from before
the first change, and which profile was used last.

### Commands

One program, `projects/tenmark/tracker/calibrate.py`, with a video window and
on-screen prompts (agent's call on the names):

| Command | What it does |
|---|---|
| `calibrate.py auto <profile>` | Automatic calibration (2–3 minutes), ending with a verification; creates or replaces the profile. |
| `calibrate.py manual [<profile>]` | The settings screen; starts from the profile's values if it exists, or from the camera's current ones. |
| `calibrate.py check [<profile>]` | The check (about 20 s per profile tried). |
| `calibrate.py list` | Profiles with date, source and last verification. |
| `calibrate.py delete <profile>` | Removes a profile. |
| `calibrate.py restore` | Puts the camera's original values back, for example after a crash. |

`live_view.py` chooses a profile and runs the check when it starts:
`--profile <name>` checks only that one, and without it the choice is
automatic (below). `--no-check` applies the profile without the check, and
`--no-profile` leaves the camera as it is. It prints the settings it ran with.

### The check and the automatic choice of profile

The check applies a profile and prompts five raises. It passes or fails by
the pass rule. With a profile named, only that one is checked. Without one,
the last profile used is checked first. If it fails, the other profiles are
checked one at a time, most recently verified first, and the first that
passes is used. If none passes, the program says so and suggests
`calibrate.py auto <new name>` or the settings screen. The owner does not have
to remember which light is in; trying several profiles costs about 20 s each,
and only when the light has changed.

### Automatic calibration

It tries a short list of camera configurations; for each, it prompts five
raises and measures them. Only settings that OpenCV can set through
DirectShow are in scope. A stepwise search keeps the run short:

1. the camera's current settings (the baseline);
2. backlight compensation off, then on; keep the better;
3. exposure: automatic, then a few fixed values around the current one;
   keep the best;
4. gain, only if the best configuration so far does not pass the rule. The
   program computes no image statistic to decide this (agent's call).

Configurations are ranked by missed raises, then by p95 delay, then by frame
rate. A shorter fixed exposure also raises the frame rate in dim light, which
may fix the 14 fps of the usual room light. The best configuration is then
verified with ten raises and saved with the result. If no configuration
passes, the program says so and names the configuration that came closest. It
suggests changing the light (curtain, lamp) or trying the settings screen.

### The settings screen

The live preview, with one slider per webcam setting that the probe found
settable (expected: backlight compensation, exposure, gain, brightness,
contrast). Moving a slider changes the camera at once. The screen shows the
raises seen and missed, the last delay, the p95 of the last ten measured
raises and the frame rate, live, so the owner sees whether a change helps.
Keys (agent's call):

- `v` runs the verification: ten prompted raises, by the pass rule;
- `s` saves the current values to the profile, with the result of the last
  verification made with exactly these values, or "not verified";
- `d` puts back the camera's original values;
- `q` closes the screen without saving.

A profile found automatically can be opened here and adjusted by hand. A
profile saved as "not verified" is still checked at start like any other.

### Pass rule (owner, 2026-12-26)

All three conditions must hold:

1. Every prompted raise is found (no missed entry).
2. The hand is found while it is still crossing the bottom edge: at the first
   frame with landmarks, its lowest landmark is at y ≥ 0.95 (0 is the top of
   the image, 1 the bottom edge; MediaPipe can place landmarks beyond it). A
   raise found higher up counts as missed. Added by the owner after the
   reviewer's second read.
3. The delay from entry to first landmarks has a p95 of at most 200 ms.

The check uses five raises and the verification ten. The delay limit leaves
about 100 ms of the plan's 300 ms deflect budget for recognizing the palm
after the landmarks.

Condition 2 guards the delay against dark images. In a darker image the band
notices the hand later, so the measured delay looks shorter than it was, and
the automatic search leans toward darker settings (a shorter exposure gives
more frames per second). Where the hand is first found does not depend on
brightness, and it measures what deflect needs: the hand seen as it comes in.

For reference, the 08:36 daylight session would pass: no miss, lowest landmark
at first detection 0.97 to 1.08, p95 141 ms. The 09:16 session would fail on
condition 1 (four raises never found) and on condition 2 (0.94 and 0.79).

The definitions are the existing ones in `tenmark_tracker/raises.py`. A raise
is found when a hand is tracked for 3 frames in a row after at least 0.5 s
without one. It is missed when band motion peaks above 1% with no tracked
hand from 0.5 s before to 1 s after. The delay runs from the start of the band
motion to the end of the tracker's work on the first frame with landmarks.

### Prompts

Check, calibration and verification show one instruction at a time, large
enough to read from the seat, for example:

```text
 Calibration 3/7: backlight compensation off, exposure -6
 Raise your hand from below, at your side (2/5)
 seen 1   missed 0   last delay 96 ms
```

The prompt asks for a raise from below the frame, at the owner's side,
because the entry is timed only when the hand crosses the bottom band. After
each prompt the program waits for a found raise or a missed entry. Then it
asks the owner to lower the hand and waits until no hand has been seen for
0.5 s before the next prompt. Three cases need a rule (agent's calls, after
the reviewer's questions):

- **Nothing happens within a few seconds of the prompt** (no hand, no band
  motion): it counts as a missed raise. A dark image can hide the hand from
  the tracker and from the band alike, so this cannot be told apart from
  the owner not raising. Counting it as missed can only make a configuration
  look worse, never better. If the owner really did not raise, a key voids
  that prompt.
- **A hand is found but the band saw no entry** (the hand came in from the
  side edge): it counts as found, so it is not a miss. It has no delay, so it
  does not count toward the five (or ten) measured raises, and the prompt
  repeats. After twice as many prompts as raises needed, the run ends as
  "delay not measurable", which does not pass.
- **A missed entry** counts toward the raises and fails the rule.
- **A hand that came in from below but was found higher up** (condition 2)
  counts as missed.

### Leaving the camera as it was

Changed settings may stay in the camera after the program ends and affect
other apps, such as video calls. `calibrate.py` and `live_view.py` put the
original values back when they close; `calibrate.py restore` does it after a
crash. The camera driver's own settings window
(`live_view.py --camera-settings`) and its Default button remain a manual
fallback.

### Records

The raises of every check, configuration and verification are recorded in the
existing landmark format, in `recordings/calibration/<date_time>/`. They carry
the labels `task=calibration` (or `check`, `verification`), `profile=<name>`
and `config=<name>`. The settings in force go in the session header.

The verdict also depends on the prompts: when each started, and whether it
timed out, was voided or ended in a found or missed raise. These events are
not in the frames, so each run also writes them to a side file,
`events.jsonl`, in the same folder (agent's call, after the reviewer's second
read). The landmark format stays as it is. `calibrate.py` can recompute a
recorded run's verdict from the recording and its events, so a check or a
verification in the evidence can be checked again, as the stage 1
replay-equals-live check was. No image or image statistic is stored beyond the
per-frame motion number the owner already approved.

## Goals

- A check of about 20 s that says whether a saved profile works in the
  current light, and picks one by itself when no name is given.
- A calibration of 2–3 minutes that finds settings for a light situation, or
  says that the light itself must change.
- A screen to see and adjust the webcam's values by hand, with live raise
  counts and the same verification.
- The same result from the same light: the automatic search is fixed.

## Non-goals

- Tuning MediaPipe's confidence options (they stay at 0.5).
- Recalibrating during play; the check runs at start.
- Settings that OpenCV cannot reach, such as the driver's low-light
  compensation. The driver window stays available for those.
- Choosing a profile from the time of day or from image brightness.
- The Godot side. The future tracker process will run the same check at
  launch, and the game will get its own settings menu.

## Anti-goals

It fails even if it technically works when:

- it leaves the webcam changed for other apps;
- it takes long enough that the owner skips it;
- it passes on raises that are not like play (they must be at the side,
  hands starting out of view);
- it stores camera images.

## Constraints

- No network, no images saved, plan pass rules unchanged.
- MediaPipe 0.10.21 and OpenCV 4.10 through DirectShow on the owner's AUKEY
  PC-W1.
- What OpenCV read on 2026-12-26: brightness 0, contrast 32, saturation 64,
  gain 0, exposure −6, gamma 100, backlight compensation 1, automatic white
  balance 1 (4600). Whether exposure is automatic could not be read
  (`CAP_PROP_AUTO_EXPOSURE` returned −1).

## Approaches

How the settings for a light are found:

- **A. The app searches the settings itself** (chosen by the owner). It is
  repeatable and needs no knowledge of webcams. It reaches only what OpenCV
  can set.
- **B. The owner searches by hand while the app shows found and missed raises
  live.** It is less repeatable. The owner then asked for this too, as the
  settings screen, alongside A rather than instead of it. It uses the app's
  own sliders rather than the driver window, so the values can be saved to a
  profile.
- **C. Automatic exposure aimed at the hand region from image brightness.**
  Dropped: it needs image statistics beyond what the owner approved, and the
  raise counts already measure what matters. Computing brightness live
  without storing it is not planned either. With timeouts counted as missed
  raises, the raise counts cover a too-dark image.

How a profile is chosen at start: the owner names it, or the app tries the
saved ones. Both are built (agent's call). Naming one is fastest; the
automatic choice spares the owner from knowing which light is in.

## Build order (agent's proposal)

1. **The probe**, run only with the owner's agreement because it writes to the
   camera. For each setting, read it, set it, read it back and restore it.
   Find which settings OpenCV can set and restore on this camera, with their
   ranges. OpenCV cannot read whether exposure is automatic
   (`CAP_PROP_AUTO_EXPOSURE` returns −1), and the evidence suggests it is:
   the frame rate followed the light while the exposure read −6. So the owner
   takes part (agent's call). With the driver window open
   (`--camera-settings`), the owner reads the exposure Auto box before the
   probe and after it restores. The frame rate following the light again is a
   second sign. If automatic exposure cannot be restored through OpenCV, the
   design comes back to the owner before anything else.
2. **Profiles and the settings screen**, with the verification and the
   restore. It is useful at once for trying settings by hand.
3. **The check at start** with the automatic choice of profile, in
   `calibrate.py check` and `live_view.py`.
4. **Automatic calibration.**

## Where it sits in M0

Profiles, the settings screen and calibration become part of stage 1.
Proposal: stage 1 is accepted when two profiles pass their verification, one
in daylight and one in the evening room light, with the output in the
stage 1 evidence.

## Left to the builder

- The exact settings, ranges, exposure values and gain values, from the probe.
- Prompt timing, layout and wording; the slider layout.
- How the live counts are kept up to date. `find_missed_entries` scans the
  whole session today and needs an incremental or windowed form for
  live use.
- The profile file's exact layout.
- Tests: the search order, the ranking, the pass rule, the profile file, the
  automatic choice of profile and the restore, with fake cameras and recorded
  sessions, test first.
