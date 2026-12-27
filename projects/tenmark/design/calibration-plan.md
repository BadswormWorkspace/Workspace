# Light profiles and calibration: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** named light profiles for the Tenmark tracker's webcam, with a
settings screen, a check at start and an automatic calibration, judged by the
owner's pass rule.

**Architecture:** pure, tested modules under `tenmark_tracker/`:
- camera settings;
- the profile store;
- a windowed live raise watcher;
- a prompt runner with the pass rule;
- the run log;
- the automatic search.

They are driven by a new `calibrate.py` and by `live_view.py`. The capture
loop moves out of `live_view.py` so both programs share it. Everything that
judges a run can recompute it from the recording plus `events.jsonl`.

**Tech Stack:** Python 3.12.10 in `projects/tenmark/tracker/.venv`, OpenCV
4.10.0.84 (DirectShow), MediaPipe 0.10.21, NumPy 1.26.4, stdlib `unittest`.

**Spec:** `projects/tenmark/design/calibration.md` (approved 2026-12-26).

All paths below are relative to `projects/tenmark/tracker/` unless they start
with `projects/` or `workspace/`. Test command, run from that folder:
`.venv/Scripts/python.exe -m unittest discover -s tests -t .`. Its expected
result is `OK`. The `check_env` tests also print `FAILED` lines from a broken
fake camera, on purpose.

## Global Constraints

- No installs and no new dependencies. Tests use stdlib `unittest` only.
- No network. Camera frames are never saved. Recordings hold landmarks and the
  per-frame band motion number only. No image statistic is computed.
- The M0 plan's pass rules are unchanged. MediaPipe confidence options stay at
  0.5 (`TRACKER_OPTIONS` in `live_view.py`).
- Pass rule (owner): every counted raise is found; the lowest landmark at
  the first frame with landmarks is at y ≥ 0.95; and the p95 delay from entry
  to first landmarks is ≤ 200 ms. The check needs 5 counted raises and the
  verification 10. A run stops as "delay not measurable" after 2 × needed
  prompts without enough counted raises.
- Raise definitions are reused from `tenmark_tracker/raises.py`:
  - a hand counts as present after `MIN_TRACKED_FRAMES` = 3 frames;
  - `MIN_ABSENT_S` = 0.5;
  - `MOTION_NOISE` = 0.003 and `MOTION_PEAK` = 0.01;
  - `LOOKBACK_S` = 1.0 and `MISSED_WAIT_S` = 1.0.
- Profiles file: `camera_profiles.json` in the tracker folder, ignored by Git.
  Profile names match `^[a-z0-9][a-z0-9-]{0,31}$`.
- `calibrate.py` and `live_view.py` put the camera's original values back when
  they close, including on an error or when the owner quits.
- Git: no branch change, stage or commit without the owner's go-ahead (on
  hold while another chat saves its work). Each task ends with the full suite
  and a note in `projects/tenmark/evidence/m0-stage-1.md`, section 9 "Light
  profiles and calibration": the command and the raw result, with RED excerpts.
- After a change to Workspace files, run `node scripts/check-template.mjs` and
  `npm run test:preview` from the repository root.
- Owner steps (marked **Owner**): stop and tell the owner in Italian exactly
  what to do, for how long and which commands to run. Record the raw output and
  the owner's words in the evidence.
- Files are written in English.

## Review Focus

1. **The camera stalls during a prompt.** No frame arrives for more than 1 s,
   as the 1.4 s gap at 09:16 did. The prompt ends as `stall`, is not counted
   and is repeated, and the run reports the stall rather than blaming the
   light. Test in Task 4.
2. **The owner quits mid-run** (q, Esc, closing the window, Ctrl+C). The camera
   gets its original values back, no profile is written, and the run folder is
   kept, marked interrupted. Tests in Tasks 4, 5 and 7.
3. **The profiles file is corrupt or wrongly hand-edited.** Loading raises
   `ProfileFormatError` naming the file and the problem, and the file is never
   overwritten. Test in Task 2.
4. **The camera refuses a profile setting** (`set` returns False, or the value
   read back differs, as with another webcam). The setting is listed as not
   applied, and the check still runs and judges. Tests in Tasks 1 and 6.
5. **The first frames carry the label `Left`.** Handedness is unreliable at
   entry, and in stage 1 it was wrong for 1–5 frames. Such a raise still counts:
   the watcher ignores handedness. Test in Task 3.

---

### Task 1: Camera settings and the probe

**Files:**
- Create: `tenmark_tracker/camera_settings.py`
- Create: `probe_camera.py`
- Test: `tests/test_camera_settings.py`

**Interfaces:**
- Produces:
  - `SETTING_PROPS: dict[str, int]`: name to OpenCV property for
    `brightness`, `contrast`, `saturation`, `gain`, `exposure`, `gamma`,
    `sharpness`, `backlight`.
  - `EXPOSURE_AUTO = "exposure_auto"`: a pseudo-setting (1.0 automatic, 0.0
    manual). It is never read from the camera.
  - `SETTING_RANGES: dict[str, tuple[float, float, float]]` (min, max, step).
    The probe fills it in Step 6.
  - `EXPOSURE_AUTO_ON_VALUE: float`, also set by the probe.
  - `read_settings(capture) -> dict[str, float]`, without `exposure_auto`.
  - `apply_settings(capture, settings: dict[str, float]) -> list[str]`: the
    names not applied.
  - `probe_setting(capture, name: str, values: list[float], settle=lambda: None) -> ProbeResult`.
  - `@dataclass(frozen=True) ProbeResult(name: str, original: float, read_back: dict[float, float], restored: bool)`.

- [ ] **Step 1: Write the failing tests** with a `FakeCapture`. It keeps a
  dict of properties, accepts `set` only for allowed properties and values,
  and can be told to report a different value than the one set.
  - `test_read_settings_returns_every_named_setting`: the keys equal
    `set(SETTING_PROPS)`.
  - `test_apply_reports_refused_and_misread_settings`: with `gain` refused and
    `contrast` read back as 40 after being set to 32, the result equals
    `["contrast", "gain"]` in sorted order.
  - `test_exposure_auto_on_uses_the_probed_value`: applying
    `{"exposure_auto": 1.0}` calls `set(cv2.CAP_PROP_AUTO_EXPOSURE, EXPOSURE_AUTO_ON_VALUE)`.
  - `test_manual_exposure_sets_the_exposure_value`: applying
    `{"exposure_auto": 0.0, "exposure": -7}` calls
    `set(CAP_PROP_EXPOSURE, -7)` and no `AUTO_EXPOSURE` call.
  - `test_probe_restores_the_original_value`: probing `brightness` with values
    `[-64, 0, 64]` from an original of 0 gives `restored` True, and the
    property is 0 afterwards.
- [ ] **Step 2: Run** `.venv/Scripts/python.exe -m unittest tests.test_camera_settings`.
  Expected: `ImportError` for `tenmark_tracker.camera_settings`.
- [ ] **Step 3: Implement the module.** A setting is applied when `set`
  returns True and the value read back is within 0.5 of the target.
  `exposure_auto` is applied before `exposure`, and when it is 1.0 the
  `exposure` key is skipped.
- [ ] **Step 4: Run the suite.** Expected: `OK`.
- [ ] **Step 5: Write `probe_camera.py`**, a thin script over
  `probe_setting`, with no unit test.
  - Options: `--camera`, `--backend` and `--auto-on-value`.
  - For each name in `SETTING_PROPS`, try a wide list of candidate values
    (exposure −13 to −1, backlight 0 to 2, gain and brightness across their
    UVC ranges), reading 10 frames after each `set`.
  - Print one line per value tried and the restored state.
  - Then set manual exposure at the original value, and try
    `set(CAP_PROP_AUTO_EXPOSURE, <auto-on-value>)` (default 1).
  - Print the frame rate over 3 s before and after.
- [ ] **Step 6: Owner — probe.** Takes about 3 minutes, with the owner at the
  PC. Recovery if exposure stays manual: tick Auto in the driver window.
  1. `live_view.py --camera-settings --seconds 20`: the owner reads the
     exposure Auto box.
  2. `probe_camera.py`.
  3. `live_view.py --camera-settings --seconds 20` again: the owner reads the
     Auto box and the fps.
  - If Auto is not restored, repeat 2–3 with `--auto-on-value` 0.75, then 3.
  - If none restores it, **stop and return to the owner**: the spec makes this
    a design decision.
  - Otherwise write `SETTING_RANGES` and `EXPOSURE_AUTO_ON_VALUE` into the
    module from the probe output, with a comment pointing to the evidence.
- [ ] **Step 7: Checkpoint.** Run the suite. Record the probe output, the
  owner's two readings and the chosen constants in the evidence.

### Task 2: Profile store

**Files:**
- Create: `tenmark_tracker/profiles.py`
- Modify: `.gitignore` (add `camera_profiles.json`)
- Test: `tests/test_profiles.py`

**Interfaces:**
- Produces:
  - `@dataclass(frozen=True) Verification(passed: bool, reason: str, counted: int, missed: int, p95_ms: float | None, date: str)`.
  - `@dataclass(frozen=True) Profile(name: str, settings: dict[str, float], source: str, created: str, verification: Verification | None)`,
    where `source` is `"auto"` or `"manual"`.
  - `ProfileFormatError(ValueError)`.
  - `ProfileStore(path: Path)`, with:
    - `.load()`, which returns self and is a no-op for a missing file;
    - `.save()`, atomic: write `<path>.tmp`, then `os.replace`;
    - `.names() -> list[str]`, `.get(name) -> Profile`,
      `.put(profile)` and `.delete(name)`;
    - `.last_used: str | None` and `.mark_used(name)`;
    - `.original: dict[str, float] | None` and
      `.remember_original(settings)`, which never overwrites.
  - `valid_name(name) -> bool`.
- File layout (agent's call): `{"format": "tenmark-camera-profiles", "version": 1, "original": {...} | null, "last_used": ... | null, "profiles": {name: {...}}}`.

- [ ] **Step 1: Write the failing tests.**
  - `test_round_trip_keeps_every_field`: put, save, then load in a new store
    gives an equal `Profile`, verification included.
  - `test_missing_file_is_an_empty_store`: `names()` equals `[]` and
    `original` is None.
  - `test_original_is_remembered_once`: `remember_original({"gain": 0})`, then
    `remember_original({"gain": 9})`, leaves `original == {"gain": 0}`.
  - `test_bad_names_are_refused`: `put` with the names `"Day"`, `"a b"`, `""`
    and a 33-character name raises `ValueError`.
  - `test_corrupt_file_names_the_file_and_is_not_overwritten` (Review Focus 3):
    truncated JSON, then a wrong `format`, then a profile without `settings`.
    Each raises `ProfileFormatError` whose message contains the path, and the
    file's bytes are unchanged.
  - `test_delete_unknown_profile_raises_key_error`.
- [ ] **Step 2: Run** `.venv/Scripts/python.exe -m unittest tests.test_profiles`.
  Expected: `ImportError`.
- [ ] **Step 3: Implement `profiles.py`** to the interfaces above.
- [ ] **Step 4: Run the suite.** Expected: `OK`.
- [ ] **Step 5: Checkpoint**, as in Global Constraints.

### Task 3: Live raise watcher

**Files:**
- Create: `tenmark_tracker/live_raises.py`
- Modify: `tenmark_tracker/raises.py` (`MissedEntry` gains `last_t: float | None = None`, set by `find_missed_entries`)
- Modify: `tests/helpers.py` (add `make_hand_at`)
- Test: `tests/test_live_raises.py`

**Interfaces:**
- Consumes: `find_raises` and `find_missed_entries` from `raises.py`, and
  `Frame`.
- Produces:
  - `EDGE_Y = 0.95` and `WINDOW_S = 4.0`.
  - `@dataclass(frozen=True) RaiseEvent(kind: str, frame: int, t: float, delay_ms: float | None, lowest_y: float | None)`.
    `kind` is one of:
    - `"found"`: band entry seen, hand found at the bottom edge;
    - `"late"`: band entry seen, hand found higher than `EDGE_Y`;
    - `"no_entry"`: hand found, no band entry;
    - `"missed"`: a missed entry.
  - `RaiseWatcher()`, with `.update(frame) -> list[RaiseEvent]`. Each event is
    reported once.
  - `tests/helpers.py`: `make_hand_at(lowest_y: float, handedness: str = "Right", rng=None) -> TrackedHand`,
    whose largest landmark y equals `lowest_y`.

- [ ] **Step 1: Write the failing tests.** Frames are 14 fps, built like
  `session_with_motion` in `tests/test_raises.py`.
  - `test_a_raise_from_below_is_found_with_its_delay_and_lowest_point`: the
    burst at frames 10–12, a hand at `lowest_y` 1.02 from frame 13 on. It gives
    one `found` event at frame 13; its `delay_ms` equals that of
    `find_raises(frames)[0]` and its `lowest_y` is 1.02.
  - `test_a_hand_first_seen_high_is_late`: the same with `lowest_y` 0.80 gives
    kind `late`.
  - `test_a_hand_without_band_entry_is_no_entry`.
  - `test_missed_entry_is_reported_only_after_the_wait`: no hand. No event
    before the frame at `last_t + 1.0`, and exactly one `missed` event after it.
  - `test_events_are_reported_once`: feeding 60 more empty frames adds none.
  - `test_matches_offline_analysis_on_a_recording`: over
    `recordings/fixtures/` (or a synthetic 20 s session if no fixture has
    raises), the found and no-entry frames equal `find_raises`, and the missed
    frames equal `find_missed_entries`.
  - `test_entry_labelled_left_still_counts` (Review Focus 5): the first 3
    present frames are labelled `Left` and the kind is still `found`.
- [ ] **Step 2: Run** `.venv/Scripts/python.exe -m unittest tests.test_live_raises`.
  Expected: `ImportError`.
- [ ] **Step 3: Implement.** Keep a deque of frames no older than `WINDOW_S`,
  and on each update run `find_raises` and `find_missed_entries` over it.
  - Report a raise when its tracked frame is new.
  - Report a missed entry when its entry frame is new and
    `last_t + MISSED_WAIT_S` ≤ the newest frame's `t`.
  - `lowest_y` is the maximum landmark y over all hands of the tracked frame.
  - A raise with `motion_seen` False is `no_entry`.
- [ ] **Step 4: Run the suite.** Expected: `OK`, including the existing
  `test_raises` and `test_report`.
- [ ] **Step 5: Checkpoint.**

### Task 4: Prompt runner, pass rule and run log

**Files:**
- Create: `tenmark_tracker/prompts.py`
- Create: `tenmark_tracker/run_log.py`
- Test: `tests/test_prompts.py`, `tests/test_run_log.py`

**Interfaces:**
- Consumes: `RaiseWatcher` and `RaiseEvent` (Task 3), `SessionWriter` and
  `read_session`, and `Verification` (Task 2).
- Produces, in `prompts.py`:
  - Constants: `P95_LIMIT_MS = 200.0`, `CHECK_RAISES = 5`,
    `VERIFY_RAISES = 10`, `PROMPT_TIMEOUT_S = 4.0`, `SETTLE_S = 1.5`,
    `STALL_S = 1.0`.
  - `@dataclass(frozen=True) PromptOutcome(number: int, kind: str, frame: int, delay_ms: float | None, lowest_y: float | None)`,
    where `kind` is one of `found`, `late`, `missed`, `timeout`, `no_entry`,
    `stall` or `voided`.
  - `@dataclass(frozen=True) Verdict(passed: bool, reason: str, counted: int, missed: int, p95_ms: float | None)`,
    with `.to_verification(date) -> Verification`.
  - `judge(outcomes: list[PromptOutcome], needed: int) -> Verdict`.
  - `PromptRunner(needed: int, timeout_s=PROMPT_TIMEOUT_S, settle_s=SETTLE_S, stall_s=STALL_S)`,
    with:
    - `.update(frame) -> list[dict]`: events with keys `type` (`prompt`,
      `outcome` or `done`) and `frame`, plus the outcome's fields;
    - `.void()`, which voids the current prompt at the next update;
    - `.state`, `.instruction`, `.outcomes`, `.done` and `.verdict()`.
  - `replay_prompts(frames, events: list[dict], needed: int) -> PromptRunner`.
- Produces, in `run_log.py`:
  - `RunLog(root: Path, kind: str, profile: str | None, now: datetime)`. Its
    `folder` is
    `root / f"{now:%Y-%m-%d_%H-%M-%S}_{kind}_{profile or 'none'}"`, holding
    `events.jsonl`.
  - `.start_part(name: str, settings: dict, header: dict) -> SessionWriter`.
  - `.event(part: str, event: dict)`.
  - `.close(verdict: Verdict | None, interrupted: bool)`.
  - `read_run(folder) -> RunRecord(parts: list[PartRecord], verdict: dict | None, interrupted: bool)`,
    with `PartRecord(name: str, settings: dict, frames: list[Frame], events: list[dict])`.
  - `root` is `recordings/calibration`.

- [ ] **Step 1: Write the failing tests for `judge`.**
  - `test_five_found_fast_raises_pass`: delays 90–140 ms and `lowest_y` 1.0
    give `passed` True, `counted` 5 and `reason` `"passed"`.
  - `test_any_missed_timeout_or_late_fails`: each kind in turn, among four
    `found`, gives `passed` False and `missed` 1.
  - `test_p95_over_200_fails`: delays `[90, 100, 110, 120, 400]` (p95 344 by
    `numpy.percentile`) give a reason starting with `"p95 344 ms"`.
  - `test_no_entry_stall_and_voided_are_not_counted`.
  - `test_delay_not_measurable_after_twice_the_prompts`: 10 `no_entry` and
    0 counted, with `needed` 5, give the reason `"delay not measurable"`.
- [ ] **Step 2: Write the failing tests for `PromptRunner`,** at 14 fps.
  - `test_waits_to_settle_then_prompts`: there is no `prompt` event before
    `t` ≥ 1.5, and the instruction then starts with `"Raise your hand"`.
  - `test_found_raise_then_lower_then_next_prompt`: the state goes `prompt`,
    `lower`, `clearing`, `prompt`.
  - `test_no_reaction_within_4_s_is_a_timeout`.
  - `test_a_burst_in_progress_delays_the_timeout`: motion at `t` = 3.9 s after
    the prompt is still judged as `missed` or `found`.
  - `test_void_cancels_the_current_prompt`: an outcome of `voided`, not
    counted, and the prompt number repeats.
  - `test_camera_stall_ends_the_prompt_as_stall` (Review Focus 1): a 1.4 s gap
    between frames during a prompt gives a `stall` outcome and a repeat.
  - `test_runner_is_done_after_the_needed_counted_raises`.
  - `test_replay_gives_the_same_outcomes_as_live`: feed frames and one void
    live, write the events, and `replay_prompts` gives equal `outcomes`.
- [ ] **Step 3: Write the failing tests for `run_log`.**
  - `test_parts_and_events_round_trip`.
  - `test_an_interrupted_run_is_marked` (Review Focus 2): `close(None, interrupted=True)`
    gives `read_run(...).interrupted` True with no verdict.
- [ ] **Step 4: Run** `.venv/Scripts/python.exe -m unittest tests.test_prompts tests.test_run_log`.
  Expected: `ImportError`.
- [ ] **Step 5: Implement both modules.**
  - The runner's states are `settling`, `clearing` (no hand for
    `MIN_ABSENT_S`), `prompt`, `lower` and `done`, all decided from frame `t`
    only, so that replay is deterministic.
  - A prompt counts only `RaiseEvent`s whose frame comes after the prompt
    frame.
  - Map the event kinds to outcomes: `found`, `late`, `no_entry` and
    `missed`.
  - `RunLog` writes one recording per part through `SessionWriter`. Its header
    holds the part name and settings, under `"calibration": {...}`, and the
    labels `{"task": kind, "profile": profile, "config": name}`. `replay.py`
    shows them.
- [ ] **Step 6: Run the suite.** Expected: `OK`.
- [ ] **Step 7: Checkpoint.**

### Task 5: Shared capture loop, `calibrate.py` basics and the settings screen

**Files:**
- Create: `tenmark_tracker/capture_loop.py` (`run`, `RunResult` and `FIRST_FRAME_TIMEOUT_S` moved from `live_view.py`; `run` gains `until: Callable[[], bool] | None = None`, checked after each processed frame)
- Modify: `live_view.py` (import them from `capture_loop`)
- Modify: `tenmark_tracker/overlay.py` (add `draw_prompt(canvas, text: str) -> None`: large centred text)
- Create: `tenmark_tracker/settings_screen.py`
- Create: `calibrate.py`
- Test: `tests/test_capture_loop.py` (the `run` tests move here from `tests/test_live_view.py`), `tests/test_overlay.py`, `tests/test_settings_screen.py`, `tests/test_calibrate.py`

**Interfaces:**
- Consumes: Tasks 1, 2 and 4.
- Produces:
  - `SettingsController(capture, store: ProfileStore, profile: str, ranges=SETTING_RANGES, apply=apply_settings)`,
    with:
    - `.values`;
    - `.set_value(name, value) -> bool`;
    - `.restore_original() -> dict`;
    - `.record_verification(verdict)`;
    - `.save(now: datetime) -> Profile`.
  - `restore_camera(capture, store) -> list[str]`: the names not applied.
    Used by every program on close.
  - `calibrate.py` subcommands: `list`, `delete <profile>`, `restore` and
    `manual [<profile>]`.

- [ ] **Step 1: Move `run` to `capture_loop.py`** and its tests to
  `tests/test_capture_loop.py`. Add
  `test_until_stops_after_the_frame_that_satisfies_it`. Run the suite:
  the new test fails and the moved tests pass.
- [ ] **Step 2: Implement `until` and run the suite.** Expected: `OK`.
- [ ] **Step 3: Write the failing tests.**
  - `test_draw_prompt_changes_the_centre_of_the_canvas`.
  - `test_saving_without_verification_is_not_verified`.
  - `test_verification_counts_only_for_the_same_values`: verify, change one
    slider, save, and `verification` is None.
  - `test_restore_original_applies_the_remembered_values`.
  - `test_original_is_remembered_before_the_first_change`.
  - `test_list_prints_name_source_date_and_result` (`calibrate.main(["list"])`,
    with a temporary store).
  - `test_delete_and_unknown_profile_messages`.
  - `test_quitting_the_screen_restores_the_camera_and_writes_nothing`
    (Review Focus 2): a fake loop whose `show` returns False at once leaves
    the store file unchanged and calls `restore_camera`.
- [ ] **Step 4: Run them.** Expected: `ImportError` or `AttributeError`.
- [ ] **Step 5: Implement.**
  - `calibrate.py manual` opens the window `Tenmark settings`, with one
    `cv2.createTrackbar` per entry in `SETTING_RANGES`. A trackbar position
    maps to `min + pos * step`, and `exposure_auto` is a 0/1 trackbar.
  - Live lines from a `RaiseWatcher`: seen, missed, last delay, the p95 of the
    last 10 measured raises, and fps from `RollingRate`.
  - Keys: `v` starts a `PromptRunner(VERIFY_RAISES)`, recorded through
    `RunLog(kind="verification")`; `x` voids a prompt; `s` saves; `d`
    restores the original values; `q` or Esc quits.
  - A `finally` calls `restore_camera`.
  - The store path option is `--profiles`, defaulting to
    `camera_profiles.json` beside the script, so that tests can use a
    temporary file.
- [ ] **Step 6: Run the suite.** Expected: `OK`.
- [ ] **Step 7: Owner — settings screen.** About 5 minutes:
  `calibrate.py manual day`.
  1. Move each slider and check that the image changes.
  2. Press `v` and do the 10 raises.
  3. Press `s`, then `q`.
  4. Run `calibrate.py list`.
  - Record the output and the owner's observations.
- [ ] **Step 8: Checkpoint.**

### Task 6: The check at start and the automatic choice

**Files:**
- Create: `tenmark_tracker/check.py`
- Modify: `calibrate.py` (`check [<profile>]`)
- Modify: `live_view.py` (`--profile`, `--no-check`, `--no-profile`; the header gains `"camera": {"profile", "settings", "not_applied"}`; restore on close)
- Test: `tests/test_check.py`, `tests/test_live_view.py`

**Interfaces:**
- Consumes: Tasks 1, 2, 4 and 5.
- Produces:
  - `profile_order(store, requested: str | None) -> list[str]`:
    - a named profile gives `[requested]`, or raises `KeyError` if unknown;
    - otherwise `last_used` comes first, then the rest by verification date,
      newest first, with unverified profiles last.
  - `run_check(capture, processor, store, order, log_root, show=None, loop=run) -> CheckResult(profile: str | None, verdicts: dict[str, Verdict], not_applied: dict[str, list[str]])`.
    It marks the winner as used.

- [ ] **Step 1: Write the failing tests.**
  - `test_named_profile_is_the_only_one_tried`.
  - `test_order_is_last_used_then_newest_verified_then_unverified`.
  - `test_first_passing_profile_wins_and_is_marked_used`: a fake loop feeds
    recorded frames. The first profile fails by timeouts, the second passes,
    and the result is the second.
  - `test_none_passing_returns_no_profile_and_all_verdicts`.
  - `test_refused_setting_is_reported_and_the_check_still_runs`
    (Review Focus 4).
  - `test_live_view_no_profile_leaves_the_camera_alone`: with a fake capture,
    no `set` calls besides width and height.
  - `test_live_view_restores_on_close`.
- [ ] **Step 2: Run them.** Expected: `ImportError`.
- [ ] **Step 3: Implement.**
  - `live_view.py` runs the check before its main loop, unless it gets
    `--no-check` or `--no-profile`. It prints the profile and the settings it
    runs with, and any setting not applied.
  - When no profile passes, it prints each verdict and the suggestion
    (`calibrate.py auto <name>` or `calibrate.py manual <name>`), then exits
    with 1.
- [ ] **Step 4: Run the suite.** Expected: `OK`.
- [ ] **Step 5: Owner — check.** About 1 minute:
  1. `calibrate.py check day`.
  2. `live_view.py --seconds 30`, which uses the automatic choice.
  - Record the output.
- [ ] **Step 6: Checkpoint.**

### Task 7: Automatic calibration

**Files:**
- Create: `tenmark_tracker/search.py`
- Modify: `calibrate.py` (`auto <profile>`)
- Test: `tests/test_search.py`, `tests/test_calibrate.py`

**Interfaces:**
- Consumes: Tasks 1, 2, 4, 5 and 6.
- Produces:
  - `@dataclass(frozen=True) Config(name: str, settings: dict[str, float])`.
  - `@dataclass(frozen=True) Trial(config: Config, verdict: Verdict, fps: float)`.
  - `rank_key(trial) -> tuple`: `(missed, p95_ms or inf, -fps)`.
  - `StepwiseSearch(baseline: dict[str, float], ranges: dict, exposure_steps=(-1, 0, 1), gain_fractions=(1/3, 2/3))`,
    with `.next_config(trials: list[Trial]) -> Config | None`.

- [ ] **Step 1: Write the failing tests.**
  - `test_first_config_is_the_baseline`.
  - `test_backlight_tries_the_other_values_and_keeps_the_better`: after
    trials where backlight 0 has fewer misses, every later config has
    backlight 0.
  - `test_exposure_tries_auto_then_steps_around_the_read_value`: a baseline
    exposure of −6 gives configs with `exposure_auto` 1, then manual −7, −6
    and −5, clipped to `ranges`.
  - `test_gain_only_when_the_best_so_far_fails`: if a trial passes before
    the gain step, `next_config` returns None.
  - `test_ranking_prefers_fewer_misses_then_lower_p95_then_higher_fps`.
  - `test_auto_saves_only_a_verified_profile`: with fake loops, a passing
    verification gives a profile with `source` `"auto"` and the verification.
    A failing one leaves the store unchanged and prints the closest config's
    settings.
  - `test_interrupted_auto_writes_no_profile_and_restores` (Review Focus 2).
- [ ] **Step 2: Run them.** Expected: `ImportError`.
- [ ] **Step 3: Implement.**
  - Each config is applied and measured as a part with
    `PromptRunner(CHECK_RAISES)`.
  - The fps is (frames − 1) / (last t − first t).
  - The best by `rank_key` is then verified with
    `PromptRunner(VERIFY_RAISES)`.
  - Progress lines use the form shown in the spec:
    `Calibration n/m: <settings>`.
- [ ] **Step 4: Run the suite.** Expected: `OK`.
- [ ] **Step 5: Checkpoint.**

### Task 8: Documentation, evidence and the owner's acceptance runs

**Files:**
- Modify: `README.md` (tracker): `calibrate.py`, profiles, the pass rule, the
  restore and `live_view.py`'s new options
- Modify: `projects/tenmark/evidence/m0-stage-1.md`, section 9
- Modify: `workspace/2026-12-25_ninjutsu-game-ee349b0e/m0-plan.md` and
  `content.card.json` (status)
- Modify: `projects/tenmark/design/calibration.md` (status: built)

- [ ] **Step 1: Write the README section,** then run the suite.
- [ ] **Step 2: Owner — daylight profile.** About 4 minutes:
  `calibrate.py auto day`, then `calibrate.py list`. Record the output.
- [ ] **Step 3: Owner — evening room-light profile.** About 4 minutes:
  `calibrate.py auto evening-room`, then `calibrate.py check` (automatic
  choice). Record the output.
- [ ] **Step 4: Recompute both verifications** from their run folders. Use
  `read_run` and `replay_prompts` in a scratch script, or a `calibrate.py`
  subcommand if one was added. Record that the verdicts match the live ones.
- [ ] **Step 5: Update the plan, the card and the design status.** Then run
  `node scripts/check-template.mjs` and `npm run test:preview`. Expected:
  both report passed.
- [ ] **Step 6: Owner — stage 1 acceptance.** Ask the owner, reporting
  separately:
  - the agent checks;
  - what works live;
  - the two verification results.
