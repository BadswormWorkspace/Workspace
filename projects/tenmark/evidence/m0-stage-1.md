# M0 stage 1: live view, recorder and replayer (evidence)

**Status (2026-12-26):** built; the agent's checks pass (sections 3 to 7). In
the owner's live session the overlay and labels work and the raise delay was
measured in daylight, and the replay works (section 8). In a session labelled
room light the hand was often not found (section 8.5); the cause, the
measurement in room light, the camera setting and the owner's acceptance are
pending. Light profiles and automatic calibration are implemented (section 9).
The first evening calibration, under dim warm light behind the owner on the
left, failed all seven configurations; no evening profile was saved (9.10).

Commands run from `projects/tenmark/tracker/` unless noted. Scratch scripts
lived in the session's scratch folder, not in the repository; their sessions
contain landmarks only. MediaPipe's `INFO:`, `I0000` and `W0000` log lines are
filtered out.

## 1. Handedness convention

The legacy MediaPipe Hands documentation says its handedness assumes a
mirrored (selfie) image. The plan takes handedness from the unmirrored frame,
so the convention of the 0.10.21 Hand Landmarker was checked before drawing
labels. A scratch script ran the adapter on MediaPipe's public test images,
as given and mirrored, and compared the label with the hand's chirality from
its own landmarks: with x right and y down in pixels and z away from the
camera, a curled finger moves toward the palm, so
`s = dot(tip12 - knuckle9, cross(knuckle5 - wrist, knuckle17 - wrist))` is
positive for a hand that looks like a right hand and negative for a left one.

```text
thumb_up.jpg     as given  label=Right score=0.984 geometry=right (s=+22.5 px)
thumb_up.jpg     mirrored  label=Left  score=0.632 geometry=left (s=-30.8 px)
pointing_up.jpg  as given  label=Right score=0.966 geometry=right (s=+19.9 px)
pointing_up.jpg  mirrored  label=Left  score=0.999 geometry=left (s=-37.0 px)
```

In all four cases the label is the hand as it appears in the image. A camera
facing the owner does not mirror, so the owner's right hand should be labelled
`Right` with no swap. The owner's live session confirms it (section 8).

## 2. Webcam frame rate

The owner's live check in stage 0 measured 14.2 fps in the usual playing
light, the same as at night. Formats and sizes, requested through OpenCV with
DirectShow, without a window:

```text
$ python camera_modes.py  (scratch script)
request fourcc=- fps=- 640x480 -> got YUY2 640x480; distinct 14.24 fps, interval p50 64.6 ms, max 85.6 ms; mean brightness 85.8/255; reported exposure -6.0, auto exposure -1.00
request fourcc=- fps=30 640x480 -> got YUY2 640x480; distinct 14.23 fps, interval p50 64.5 ms, max 80.9 ms; mean brightness 84.9/255; reported exposure -6.0, auto exposure -1.00
request fourcc=MJPG fps=- 640x480 -> got YUY2 640x480; distinct 14.24 fps, interval p50 64.3 ms, max 81.0 ms; mean brightness 85.2/255; reported exposure -6.0, auto exposure -1.00
request fourcc=MJPG fps=30 640x480 -> got YUY2 640x480; distinct 14.24 fps, interval p50 64.4 ms, max 81.1 ms; mean brightness 84.9/255; reported exposure -6.0, auto exposure -1.00
request fourcc=YUY2 fps=30 640x480 -> got YUY2 640x480; distinct 14.24 fps, interval p50 64.3 ms, max 80.8 ms; mean brightness 84.6/255; reported exposure -6.0, auto exposure -1.00
request fourcc=MJPG fps=30 1280x720 -> got YUY2 1280x720; distinct 9.93 fps, interval p50 96.5 ms, max 113.3 ms; mean brightness 98.3/255; reported exposure -6.0, auto exposure -1.00
exit=0
```

```text
$ python camera_sizes.py  (scratch script)
request 320x240 fourcc_after=- -> YUY2 320x240; distinct 14.22 fps
request 424x240 fourcc_after=- -> }�6� 320x240; distinct 14.22 fps
request 352x288 fourcc_after=- -> YUY2 352x288; distinct 14.22 fps
request 160x120 fourcc_after=- -> YUY2 160x120; distinct 14.21 fps
request 640x360 fourcc_after=- -> }�6� 640x400; distinct 14.27 fps
request 640x480 fourcc_after=MJPG -> YUY2 640x480; distinct 14.22 fps
request 1280x720 fourcc_after=MJPG -> YUY2 1280x720; distinct 9.93 fps
exit=0
```

OpenCV did not switch the camera to MJPG. The modes the driver declares, read
with the ffmpeg already installed on the PC
(`ffmpeg -hide_banner -list_options true -f dshow -i video="AUKEY PC-W1"`;
the device is `usb#vid_0c45&pid_6366`), one line per mode:

```text
pixel_format=yuyv422  min s=1280x1024 fps=5 max s=1280x1024 fps=5
pixel_format=yuyv422  min s=1280x480 fps=5 max s=1280x480 fps=15
pixel_format=yuyv422  min s=1280x720 fps=5 max s=1280x720 fps=10
pixel_format=yuyv422  min s=1280x960 fps=5 max s=1280x960 fps=10
pixel_format=yuyv422  min s=160x120 fps=5 max s=160x120 fps=30
pixel_format=yuyv422  min s=176x144 fps=5 max s=176x144 fps=30
pixel_format=yuyv422  min s=1920x1080 fps=5 max s=1920x1080 fps=5
pixel_format=yuyv422  min s=320x240 fps=5 max s=320x240 fps=30
pixel_format=yuyv422  min s=352x288 fps=5 max s=352x288 fps=30
pixel_format=yuyv422  min s=640x400 fps=5 max s=640x400 fps=30
pixel_format=yuyv422  min s=640x480 fps=5 max s=640x480 fps=30
pixel_format=yuyv422  min s=800x600 fps=5 max s=800x600 fps=20
pixel_format=yuyv422  min s=848x480 fps=5 max s=848x480 fps=20
vcodec=mjpeg  min s=1280x1024 fps=5 max s=1280x1024 fps=30
vcodec=mjpeg  min s=1280x480 fps=5 max s=1280x480 fps=30
vcodec=mjpeg  min s=1280x720 fps=5 max s=1280x720 fps=30
vcodec=mjpeg  min s=1280x960 fps=5 max s=1280x960 fps=30
vcodec=mjpeg  min s=160x120 fps=5 max s=160x120 fps=30
vcodec=mjpeg  min s=176x144 fps=5 max s=176x144 fps=30
vcodec=mjpeg  min s=1920x1080 fps=5 max s=1920x1080 fps=30
vcodec=mjpeg  min s=320x240 fps=5 max s=320x240 fps=30
vcodec=mjpeg  min s=352x288 fps=5 max s=352x288 fps=30
vcodec=mjpeg  min s=640x400 fps=5 max s=640x400 fps=30
vcodec=mjpeg  min s=640x480 fps=5 max s=640x480 fps=30
vcodec=mjpeg  min s=800x600 fps=5 max s=800x600 fps=30
vcodec=mjpeg  min s=848x480 fps=5 max s=848x480 fps=30
```

640×480 is declared up to 30 fps in both YUY2 and MJPEG. ffmpeg asking for
30 fps, frames sent to the null output:

```text
$ ffmpeg -hide_banner -f dshow -pixel_format yuyv422 -video_size 640x480 -framerate 30 -i video="AUKEY PC-W1" -t 8 -f null -
  Stream #0:0: Video: rawvideo (YUY2 / 0x32595559), yuyv422(tv, bt470bg/bt709/unknown), 640x480, 30 fps, 30 tbr, 10000k tbn, start 154309.701531
  Stream #0:0 -> #0:0 (rawvideo (native) -> wrapped_avframe (native))
  Stream #0:0: Video: wrapped_avframe, yuv422p(tv, bt470bg/bt709/unknown, progressive), 640x480, q=2-31, 200 kb/s, 30 fps, 30 tbn
frame=  115 fps= 14 q=-0.0 Lsize=N/A time=00:00:08.03 bitrate=N/A speed=0.988x elapsed=0:00:08.13    
$ ffmpeg -hide_banner -f dshow -vcodec mjpeg -video_size 640x480 -framerate 30 -i video="AUKEY PC-W1" -t 8 -f null -
  Stream #0:0: Video: mjpeg (Baseline) (MJPG / 0x47504A4D), yuvj422p(pc, bt470bg/bt709/unknown), 640x480, 30 fps, 30 tbr, 10000k tbn, start 154319.825354
  Stream #0:0 -> #0:0 (mjpeg (native) -> wrapped_avframe (native))
  Stream #0:0: Video: wrapped_avframe, yuvj422p(pc, bt470bg/bt709/unknown, progressive), 640x480, q=2-31, 200 kb/s, 30 fps, 30 tbn
frame=  114 fps= 14 q=-0.0 Lsize=N/A time=00:00:07.96 bitrate=N/A speed=0.986x elapsed=0:00:08.08
```

Reading: about 14 fps at every size up to 640×480 and in both formats, while
the driver declares 30, and the same at night and in the morning. Bandwidth is
not the limit (160×120 gives the same rate). The likely cause is the camera's
exposure priority (often shown as "low light compensation"), which lengthens
frames in room light. Changing it is a setting of the owner's device that the
driver keeps, so the owner tries it in the live session (section 8).

## 3. Tests

Written before the code. First runs, before each module existed (excerpts of
the output shown in the session):

```text
ModuleNotFoundError: No module named 'tenmark_tracker.hands'
ModuleNotFoundError: No module named 'tenmark_tracker.camera'
ModuleNotFoundError: No module named 'tenmark_tracker.session'
ModuleNotFoundError: No module named 'tenmark_tracker.features'
ModuleNotFoundError: No module named 'tenmark_tracker.motion'
ModuleNotFoundError: No module named 'tenmark_tracker.live'
ModuleNotFoundError: No module named 'tenmark_tracker.raises'
ModuleNotFoundError: No module named 'tenmark_tracker.overlay'
ImportError: cannot import name 'RollingRate' from 'tenmark_tracker.timing'
ModuleNotFoundError: No module named 'tenmark_tracker.report'
ModuleNotFoundError: No module named 'live_view'
```

`tests/test_replay.py` was written before `replay.py` but not run until it
existed. The first live view had a muddled time-limit check in its capture loop; it was
rewritten before its tests ran. After the change in section 5, the raise tests
first failed on the missing `count_brief_detections`, and the report tests on
the missing brief-detection line. Final run:

```text
$ .venv\Scripts\python -m unittest discover -s tests -t . -v
test_an_identical_frame_is_a_repeat (tests.test_camera.IsRepeatTest.test_an_identical_frame_is_a_repeat) ... ok
test_one_changed_pixel_is_a_new_frame (tests.test_camera.IsRepeatTest.test_one_changed_pixel_is_a_new_frame) ... ok
test_the_first_frame_is_never_a_repeat (tests.test_camera.IsRepeatTest.test_the_first_frame_is_never_a_repeat) ... ok
test_a_camera_that_does_not_open_is_released_and_reported (tests.test_camera.OpenCameraTest.test_a_camera_that_does_not_open_is_released_and_reported) ... ok
test_default_backend_is_directshow (tests.test_camera.OpenCameraTest.test_default_backend_is_directshow) ... ok
test_requested_size_is_passed_to_the_camera (tests.test_camera.OpenCameraTest.test_requested_size_is_passed_to_the_camera) ... ok
test_reports_failure_for_a_camera_index_that_does_not_exist (tests.test_check_env.CheckCameraTest.test_reports_failure_for_a_camera_index_that_does_not_exist) ... ok
test_stops_at_the_time_limit_when_reads_fail_after_the_first_frame (tests.test_check_env.CheckCameraTimeLimitTest.test_stops_at_the_time_limit_when_reads_fail_after_the_first_frame) ... ok
test_a_collapsed_hand_is_refused (tests.test_features.HandFeaturesTest.test_a_collapsed_hand_is_refused) ... ok
test_a_hand_closer_to_the_camera_has_the_same_shape_features (tests.test_features.HandFeaturesTest.test_a_hand_closer_to_the_camera_has_the_same_shape_features) ... ok
test_moving_the_hand_in_the_image_does_not_change_its_shape_features (tests.test_features.HandFeaturesTest.test_moving_the_hand_in_the_image_does_not_change_its_shape_features) ... ok
test_size_and_type (tests.test_features.HandFeaturesTest.test_size_and_type) ... ok
test_world_landmarks_are_kept_as_they_are (tests.test_features.HandFeaturesTest.test_world_landmarks_are_kept_as_they_are) ... ok
test_x_is_measured_in_the_same_units_as_y (tests.test_features.HandFeaturesTest.test_x_is_measured_in_the_same_units_as_y) ... ok
test_loads_the_model_and_finds_no_hands_in_a_black_frame (tests.test_hand_tracker.HandTrackerTest.test_loads_the_model_and_finds_no_hands_in_a_black_frame) ... INFO: Created TensorFlow Lite XNNPACK delegate for CPU.
ok
test_refuses_a_missing_model (tests.test_hand_tracker.HandTrackerTest.test_refuses_a_missing_model) ... ok
test_the_skeleton_joins_all_21_landmarks (tests.test_hands.HandConnectionsTest.test_the_skeleton_joins_all_21_landmarks) ... ok
test_left_handed_option_swaps_the_roles (tests.test_hands.HandRoleTest.test_left_handed_option_swaps_the_roles) ... ok
test_right_handed_owner_gestures_with_the_right_hand (tests.test_hands.HandRoleTest.test_right_handed_owner_gestures_with_the_right_hand) ... ok
test_recording_and_replay_modules_do_not_load_mediapipe (tests.test_hands.NoMediaPipeImportTest.test_recording_and_replay_modules_do_not_load_mediapipe) ... ok
test_processing_time_is_the_tracker_call (tests.test_live.LiveProcessorTest.test_processing_time_is_the_tracker_call) ... ok
test_replaying_a_recorded_session_gives_the_same_features_as_live (tests.test_live.LiveProcessorTest.test_replaying_a_recorded_session_gives_the_same_features_as_live) ... ok
test_the_tracker_gets_the_unmirrored_frame_unchanged (tests.test_live.LiveProcessorTest.test_the_tracker_gets_the_unmirrored_frame_unchanged) ... ok
test_time_starts_at_the_first_frame_and_timestamps_always_increase (tests.test_live.LiveProcessorTest.test_time_starts_at_the_first_frame_and_timestamps_always_increase) ... ok
test_a_label_without_value_or_given_twice_is_refused (tests.test_live_view.OptionsTest.test_a_label_without_value_or_given_twice_is_refused) ... ok
test_default_recording_name_has_the_time_and_labels (tests.test_live_view.OptionsTest.test_default_recording_name_has_the_time_and_labels) ... ok
test_labels_are_key_value_pairs (tests.test_live_view.OptionsTest.test_labels_are_key_value_pairs) ... ok
test_gives_up_when_no_frame_arrives (tests.test_live_view.RunTest.test_gives_up_when_no_frame_arrives) ... ok
test_repeated_frames_are_skipped_and_the_rest_reach_the_recorder (tests.test_live_view.RunTest.test_repeated_frames_are_skipped_and_the_rest_reach_the_recorder) ... ok
test_stops_at_the_time_limit_when_the_camera_stops_delivering (tests.test_live_view.RunTest.test_stops_at_the_time_limit_when_the_camera_stops_delivering) ... ok
test_discards_a_download_whose_hash_differs (tests.test_model_file.DownloadModelTest.test_discards_a_download_whose_hash_differs) ... ok
test_keeps_a_download_whose_hash_matches (tests.test_model_file.DownloadModelTest.test_keeps_a_download_whose_hash_matches) ... ok
test_accepts_the_pinned_model (tests.test_model_file.VerifyModelTest.test_accepts_the_pinned_model) ... ok
test_missing_file_names_the_path_and_the_fix (tests.test_model_file.VerifyModelTest.test_missing_file_names_the_path_and_the_fix) ... ok
test_rejects_a_file_with_the_right_size_and_other_content (tests.test_model_file.VerifyModelTest.test_rejects_a_file_with_the_right_size_and_other_content) ... ok
test_rejects_a_file_with_the_wrong_size (tests.test_model_file.VerifyModelTest.test_rejects_a_file_with_the_wrong_size) ... ok
test_a_change_above_the_band_is_ignored (tests.test_motion.EdgeMotionTest.test_a_change_above_the_band_is_ignored) ... ok
test_a_hand_entering_half_the_band_gives_about_half (tests.test_motion.EdgeMotionTest.test_a_hand_entering_half_the_band_gives_about_half) ... ok
test_identical_frames_have_no_motion (tests.test_motion.EdgeMotionTest.test_identical_frames_have_no_motion) ... ok
test_sensor_noise_is_not_motion (tests.test_motion.EdgeMotionTest.test_sensor_noise_is_not_motion) ... ok
test_the_first_frame_has_no_motion (tests.test_motion.EdgeMotionTest.test_the_first_frame_has_no_motion) ... ok
test_the_hand_is_drawn_where_the_mirror_shows_it (tests.test_overlay.DrawHandsTest.test_the_hand_is_drawn_where_the_mirror_shows_it) ... ok
test_mirrored_preview_flips_x_only (tests.test_overlay.ToPixelsTest.test_mirrored_preview_flips_x_only) ... ok
test_a_brief_false_detection_does_not_hide_the_next_raise (tests.test_raises.FindRaisesTest.test_a_brief_false_detection_does_not_hide_the_next_raise) ... ok
test_a_hand_already_up_when_recording_starts_is_not_a_raise (tests.test_raises.FindRaisesTest.test_a_hand_already_up_when_recording_starts_is_not_a_raise) ... ok
test_a_hand_found_in_its_first_frame_costs_only_processing (tests.test_raises.FindRaisesTest.test_a_hand_found_in_its_first_frame_costs_only_processing) ... ok
test_a_hand_seen_in_fewer_than_three_frames_is_not_a_raise (tests.test_raises.FindRaisesTest.test_a_hand_seen_in_fewer_than_three_frames_is_not_a_raise) ... ok
test_a_raise_without_motion_is_flagged (tests.test_raises.FindRaisesTest.test_a_raise_without_motion_is_flagged) ... ok
test_a_short_tracking_gap_is_not_a_raise (tests.test_raises.FindRaisesTest.test_a_short_tracking_gap_is_not_a_raise) ... ok
test_brief_detections_are_counted (tests.test_raises.FindRaisesTest.test_brief_detections_are_counted) ... ok
test_delay_runs_from_the_first_frame_with_motion_to_landmarks_ready (tests.test_raises.FindRaisesTest.test_delay_runs_from_the_first_frame_with_motion_to_landmarks_ready) ... ok
test_repeated_raises_are_numbered (tests.test_raises.FindRaisesTest.test_repeated_raises_are_numbered) ... ok
test_the_look_back_stops_after_one_second (tests.test_raises.FindRaisesTest.test_the_look_back_stops_after_one_second) ... ok
test_summary_uses_only_raises_with_motion (tests.test_raises.SummarizeRaisesTest.test_summary_uses_only_raises_with_motion) ... ok
test_a_file_that_is_not_a_session_fails_with_a_message (tests.test_replay.ReplayTest.test_a_file_that_is_not_a_session_fails_with_a_message) ... ok
test_prints_the_session_and_its_raises_without_a_window (tests.test_replay.ReplayTest.test_prints_the_session_and_its_raises_without_a_window) ... ok
test_lists_each_raise_and_the_summary (tests.test_report.DescribeRaisesTest.test_lists_each_raise_and_the_summary) ... ok
test_no_raises (tests.test_report.DescribeRaisesTest.test_no_raises) ... ok
test_an_empty_session_says_so (tests.test_report.DescribeSessionTest.test_an_empty_session_says_so) ... ok
test_counts_brief_detections (tests.test_report.DescribeSessionTest.test_counts_brief_detections) ... ok
test_counts_frames_by_hands_and_reports_rate_and_processing (tests.test_report.DescribeSessionTest.test_counts_frames_by_hands_and_reports_rate_and_processing) ... ok
test_a_cut_off_last_line_is_dropped_and_reported (tests.test_session.SessionRoundTripTest.test_a_cut_off_last_line_is_dropped_and_reported) ... ok
test_a_file_of_another_format_is_refused_at_line_1 (tests.test_session.SessionRoundTripTest.test_a_file_of_another_format_is_refused_at_line_1) ... ok
test_a_hand_without_21_landmarks_is_refused_with_its_line (tests.test_session.SessionRoundTripTest.test_a_hand_without_21_landmarks_is_refused_with_its_line) ... ok
test_frames_read_back_exactly_as_written (tests.test_session.SessionRoundTripTest.test_frames_read_back_exactly_as_written) ... ok
test_header_carries_format_version_and_given_fields (tests.test_session.SessionRoundTripTest.test_header_carries_format_version_and_given_fields) ... ok
test_header_needs_the_frame_size (tests.test_session.SessionRoundTripTest.test_header_needs_the_frame_size) ... ok
test_refuses_to_overwrite_an_existing_session (tests.test_session.SessionRoundTripTest.test_refuses_to_overwrite_an_existing_session) ... ok
test_no_rate_before_two_frames (tests.test_timing.RollingRateTest.test_no_rate_before_two_frames) ... ok
test_rate_follows_the_recent_frames_only (tests.test_timing.RollingRateTest.test_rate_follows_the_recent_frames_only) ... ok
test_needs_two_frames (tests.test_timing.SummarizeIntervalsTest.test_needs_two_frames) ... ok
test_one_long_gap_shows_in_max_and_lowers_fps (tests.test_timing.SummarizeIntervalsTest.test_one_long_gap_shows_in_max_and_lowers_fps) ... ok
test_steady_30_fps (tests.test_timing.SummarizeIntervalsTest.test_steady_30_fps) ... ok

----------------------------------------------------------------------
Ran 73 tests in 1.610s

OK
Camera 9 (dshow): FAILED to open
Camera 0 (dshow): backend FAKE; opened in 0 ms
Camera 0 (dshow): first frame 0 ms after opening
Camera 0 (dshow): frame 4x4; reported 0x0 at 0.0 fps, FOURCC 0
Camera 0 (dshow): FAILED: only one frame received
exit=0
```

`test_replaying_a_recorded_session_gives_the_same_features_as_live` in
`tests/test_live.py` is the stage's automatic check, with a scripted tracker
returning MediaPipe-like float32 values. `test_recording_and_replay_modules_do_not_load_mediapipe`
checks that reading and replaying a session never loads MediaPipe.

## 4. Replay equals live on real data

The same comparison with the real tracker, through `live_view.run`: record,
read back, compare every frame's fields and every hand's features exactly.
First on MediaPipe's public test images pasted at the bottom of a 640×480
canvas as a fake camera (10 empty frames, then 6 with the hand, twice):

```text
$ python replay_equals_live.py samples  (scratch script, public test images as camera)
samples: frames live 32, replayed 32; hands compared 12; feature mismatches 0; file 37293 bytes
  Session: 32 frames over 3.01 s
  Frames: 10.30 fps; interval p50 92.9 ms, p95 108.3, max 113.3
  Tracker: processing p50 19.8 ms, p95 37.4, max 40.5
  Frames with no hand 20 (62.5%), one hand 12 (37.5%), two hands 0 (0.0%)
  Hands: Right in 12 (37.5%), Left in 0 (0.0%)
  Raise 1: entry frame 10, landmarks in frame 10 (0 frames later): 33 ms
  Raise 2: entry frame 26, landmarks in frame 26 (0 frames later): 31 ms
  Raises: 2, measured 2, found in their first frame 2; delay p50 32 ms, p95 33, max 33 ms
  first hand: frame 10, Right 0.993
exit=0
```

Then the real webcam for 10 s, without a window:

```text
$ python replay_equals_live.py camera 10  (scratch script, real webcam, no window)
camera: frames live 144, replayed 144; hands compared 4; feature mismatches 0; file 29539 bytes
  Session: 144 frames over 10.05 s
  Frames: 14.23 fps; interval p50 64.3 ms, p95 80.2, max 80.5
  Tracker: processing p50 34.6 ms, p95 49.5, max 55.8
  Frames with no hand 140 (97.2%), one hand 4 (2.8%), two hands 0 (0.0%)
  Hands: Right in 4 (2.8%), Left in 0 (0.0%)
  Raise 1: no motion in the entry band; not measured
  Raise 2: no motion in the entry band; not measured
  Raise 3: no motion in the entry band; not measured
  Raise 4: no motion in the entry band; not measured
  Raises: 4, measured 0, found in their first frame 0
  first hand: frame 25, Right 0.708
exit=0
```

No feature differs. The four "raises" in the webcam run were single-frame
detections, which led to the change in section 5.

## 5. Brief detections

Every hand in the two webcam runs, from their recordings:

```text
camera             frame  25 t  1.76s Right score 0.708 wrist x 0.93 y 0.73; box 38x52 px; edge motion 0.000
camera             frame  57 t  4.00s Right score 0.869 wrist x 0.93 y 0.73; box 43x46 px; edge motion 0.000
camera             frame 104 t  7.31s Right score 0.902 wrist x 0.93 y 0.73; box 40x48 px; edge motion 0.000
camera             frame 123 t  8.64s Right score 0.685 wrist x 0.93 y 0.73; box 37x47 px; edge motion 0.000
live_view_headless frame  13 t  0.93s Right score 0.816 wrist x 0.93 y 0.74; box 37x48 px; edge motion 0.000
live_view_headless frame  25 t  1.76s Right score 0.900 wrist x 0.93 y 0.73; box 39x47 px; edge motion 0.000
live_view_headless frame  56 t  3.94s Right score 0.710 wrist x 0.94 y 0.75; box 40x48 px; edge motion 0.000
live_view_headless frame  83 t  5.84s Right score 0.543 wrist x 0.93 y 0.73; box 38x46 px; edge motion 0.000
live_view_headless frame  88 t  6.19s Right score 0.978 wrist x 0.93 y 0.73; box 40x49 px; edge motion 0.000
```

All of them sit at the same place, still and small: unmirrored x 0.93, y 0.73,
which is near the left edge of the mirrored preview, about three quarters of
the way down. Something there looks like a hand to the model, or a hand rests
at the edge of the view; the agent cannot see which. The owner looks in the
live session (section 8).

Change: a hand now counts only when it is tracked for at least 3 frames in a
row (about 0.2 s). Shorter detections are reported as brief detections and do
not interrupt the hand-free time before the next raise.

## 6. The programs

`live_view.py` without a window, recording, then `replay.py` on each session.
The first two sessions come from the scratch script of section 4.

```text
$ .venv\Scripts\python replay.py <scratch>/stage1_sessions/samples.jsonl --no-window
Replay samples.jsonl: recorded unknown, frame 640x480, gesture hand Right, labels check=samples
Session: 32 frames over 3.01 s
Frames: 10.30 fps; interval p50 92.9 ms, p95 108.3, max 113.3
Tracker: processing p50 19.8 ms, p95 37.4, max 40.5
Frames with no hand 20 (62.5%), one hand 12 (37.5%), two hands 0 (0.0%)
Hands: Right in 12 (37.5%), Left in 0 (0.0%)
Brief detections (a hand in fewer than 3 frames in a row): 0
Raise 1: entry frame 10, landmarks in frame 10 (0 frames later): 33 ms
Raise 2: entry frame 26, landmarks in frame 26 (0 frames later): 31 ms
Raises: 2, measured 2, found in their first frame 2; delay p50 32 ms, p95 33, max 33 ms
exit=0
$ .venv\Scripts\python replay.py <scratch>/stage1_sessions/camera.jsonl --no-window
Replay camera.jsonl: recorded unknown, frame 640x480, gesture hand Right, labels check=camera
Session: 144 frames over 10.05 s
Frames: 14.23 fps; interval p50 64.3 ms, p95 80.2, max 80.5
Tracker: processing p50 34.6 ms, p95 49.5, max 55.8
Frames with no hand 140 (97.2%), one hand 4 (2.8%), two hands 0 (0.0%)
Hands: Right in 4 (2.8%), Left in 0 (0.0%)
Brief detections (a hand in fewer than 3 frames in a row): 4
Raises: none (a raise needs 0.5 s without hands first)
exit=0
$ .venv\Scripts\python live_view.py --no-window --seconds 8 --record <scratch>/stage1_sessions/live_view_headless.jsonl --label check=headless
Camera 0 (dshow): repeated frames skipped 0; failed reads 0
Session: 115 frames over 8.02 s
Frames: 14.22 fps; interval p50 64.3 ms, p95 80.2, max 80.5
Tracker: processing p50 37.4 ms, p95 43.1, max 56.2
Frames with no hand 110 (95.7%), one hand 5 (4.3%), two hands 0 (0.0%)
Hands: Right in 5 (4.3%), Left in 0 (0.0%)
Brief detections (a hand in fewer than 3 frames in a row): 5
Raises: none (a raise needs 0.5 s without hands first)
Recorded: C:\Users\Utente\AppData\Local\Temp\claude\s\635224946463\scratchpad\stage1_sessions\live_view_headless.jsonl (115 frames, landmarks only)
Result: OK
exit=0
$ .venv\Scripts\python replay.py <scratch>/stage1_sessions/live_view_headless.jsonl --no-window
Replay live_view_headless.jsonl: recorded 2026-12-26T08:19:33+01:00, frame 640x480, gesture hand Right, labels check=headless
Session: 115 frames over 8.02 s
Frames: 14.22 fps; interval p50 64.3 ms, p95 80.2, max 80.5
Tracker: processing p50 37.4 ms, p95 43.1, max 56.2
Frames with no hand 110 (95.7%), one hand 5 (4.3%), two hands 0 (0.0%)
Hands: Right in 5 (4.3%), Left in 0 (0.0%)
Brief detections (a hand in fewer than 3 frames in a row): 5
Raises: none (a raise needs 0.5 s without hands first)
exit=0
```

The window's drawing was checked on a public test image rendered to a file:
skeleton on the mirrored hand, label and score under the wrist, status lines
at the top, and the replay with the gesture hand green and the other orange.
The `--camera-settings` dialog has not been opened yet: it would appear on the
owner's screen.

## 7. Workspace checks

After the M0 plan tab and the card were updated, from the repository root. The
preview test's deliberate failed-module `console.error` lines are left out.

```text
$ node scripts/check-template.mjs
Template passed: 2 personal cards, no samples, 0 images, 0 videos, 20 shared skills, empty connections and account placeholders.
exit=0
```

```text
$ npm run test:preview
> mr-mak-workspace@0.6.6 test:preview
> node scripts/check-preview-ui.mjs
Browser preview passed: 2 Workspace cards plus one fixture, 7 steps and failed-module recovery.
exit=0
```

## 8. Owner's live session

### 8.1 Step 1: live view (owner, 2026-12-26, about 08:35)

Run by the owner from this session's prompt; the prompt moved it to the
background after 120 s and kept its output:

```text
$ D:/Repositories/badsworm-workspace/projects/tenmark/tracker/.venv/Scripts/python.exe D:/Repositories/badsworm-workspace/projects/tenmark/tracker/live_view.py
INFO: Created TensorFlow Lite XNNPACK delegate for CPU.
WARNING: All log messages before absl::InitializeLog() is called are written to STDERR
W0000 00:00:1798269966.050550   10004 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798269966.071439    8008 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798269967.639067   20668 landmark_projection_calculator.cc:186] Using NORM_RECT without IMAGE_DIMENSIONS is only supported for the square ROI. Provide IMAGE_DIMENSIONS or use PROJECTION_MATRIX.
Camera 0 (dshow): repeated frames skipped 0; failed reads 0; stopped by the user
Session: 4300 frames over 205.10 s
Frames: 20.96 fps; interval p50 40.8 ms, p95 80.0, max 336.9
Tracker: processing p50 21.0 ms, p95 37.7, max 330.5
Frames with no hand 2975 (69.2%), one hand 802 (18.7%), two hands 523 (12.2%)
Hands: Right in 702 (16.3%), Left in 1125 (26.2%)
Brief detections (a hand in fewer than 3 frames in a row): 2
Raise 1: no motion in the entry band; not measured
Raise 2: entry frame 145, landmarks in frame 147 (2 frames later): 172 ms
Raise 3: entry frame 313, landmarks in frame 315 (2 frames later): 172 ms
Raise 4: entry frame 524, landmarks in frame 527 (3 frames later): 245 ms
Raise 5: no motion in the entry band; not measured
Raise 6: no motion in the entry band; not measured
Raise 7: no motion in the entry band; not measured
Raise 8: entry frame 1342, landmarks in frame 1345 (3 frames later): 244 ms
Raise 9: no motion in the entry band; not measured
Raise 10: entry frame 3306, landmarks in frame 3313 (7 frames later): 266 ms
Raise 11: no motion in the entry band; not measured
Raises: 11, measured 5, found in their first frame 0; delay p50 244 ms, p95 262, max 266 ms
Result: OK

[exited with code 0]
```

Reading, from the output alone:

- The frame rate rose to 21 fps on average, with half the intervals at 41 ms
  or less, against 14.2 fps in every earlier run. The run was after sunrise;
  more light shortening the camera's frames fits the exposure-priority
  explanation in section 2, but the light was not measured.
- Two brief detections in 205 s, against four or five per 10 s before.
- Eleven raises, five measured (172 to 266 ms). The owner did not make
  deliberate raises in step 1: these are hands moving in and out of view
  while trying the labels, not the stage's measurement. The six
  unmeasured raises showed no motion in the bottom band before the hand was
  found: the hand may have entered from a side, or come back while still
  partly in view.
- The longest interval (337 ms) and the longest tracker time (330 ms) are
  single events; when they happened is not recorded.

Owner's observation (2026-12-26):

- The right hand was green and labelled `Right`, the left orange and labelled
  `Left`, and the skeletons followed the fingers. This confirms the
  handedness convention of section 1: no swap is needed.
- No skeleton was seen flashing near the left edge. With two brief detections
  in 205 s, the fixed-spot detections of section 5 did not show up in this
  light; what caused them is still unknown.
- More daylight came in than during the early-morning check. The higher frame
  rate went with more light; the light itself was not measured.

### 8.2 Step 2: raises

The owner first started the raise recording with the wrong hand and stopped it
after 92 s (`recordings/2026-12-26_08-33-27_raises.jsonl`, kept but not used
for the measurement). The second run, right hand only, was complete:

```text
$ D:/Repositories/badsworm-workspace/projects/tenmark/tracker/.venv/Scripts/python.exe D:/Repositories/badsworm-workspace/projects/tenmark/tracker/live_view.py --record --label task=raises --seconds 120
INFO: Created TensorFlow Lite XNNPACK delegate for CPU.
WARNING: All log messages before absl::InitializeLog() is called are written to STDERR
W0000 00:00:1798270601.658677   27140 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798270601.682982   36648 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798270603.607273   28980 landmark_projection_calculator.cc:186] Using NORM_RECT without IMAGE_DIMENSIONS is only supported for the square ROI. Provide IMAGE_DIMENSIONS or use PROJECTION_MATRIX.
Camera 0 (dshow): repeated frames skipped 0; failed reads 0
Session: 3541 frames over 120.03 s
Frames: 29.49 fps; interval p50 32.1 ms, p95 47.9, max 87.9
Tracker: processing p50 16.5 ms, p95 30.4, max 49.1
Frames with no hand 2387 (67.4%), one hand 1154 (32.6%), two hands 0 (0.0%)
Hands: Right in 1020 (28.8%), Left in 134 (3.8%)
Brief detections (a hand in fewer than 3 frames in a row): 0
Raise 1: no motion in the entry band; not measured
Raise 2: no motion in the entry band; not measured
Raise 3: entry frame 347, landmarks in frame 348 (1 frames later): 60 ms
Raise 4: entry frame 506, landmarks in frame 507 (1 frames later): 59 ms
Raise 5: no motion in the entry band; not measured
Raise 6: entry frame 822, landmarks in frame 823 (1 frames later): 62 ms
Raise 7: no motion in the entry band; not measured
Raise 8: no motion in the entry band; not measured
Raise 9: entry frame 1269, landmarks in frame 1270 (1 frames later): 59 ms
Raise 10: no motion in the entry band; not measured
Raise 11: entry frame 1590, landmarks in frame 1591 (1 frames later): 61 ms
Raise 12: no motion in the entry band; not measured
Raise 13: entry frame 1893, landmarks in frame 1894 (1 frames later): 61 ms
Raise 14: no motion in the entry band; not measured
Raise 15: no motion in the entry band; not measured
Raise 16: entry frame 2438, landmarks in frame 2439 (1 frames later): 76 ms
Raise 17: entry frame 2628, landmarks in frame 2629 (1 frames later): 63 ms
Raise 18: entry frame 2799, landmarks in frame 2800 (1 frames later): 59 ms
Raise 19: entry frame 2983, landmarks in frame 2984 (1 frames later): 61 ms
Raise 20: entry frame 3169, landmarks in frame 3170 (1 frames later): 61 ms
Raise 21: entry frame 3337, landmarks in frame 3338 (1 frames later): 65 ms
Raise 22: entry frame 3511, landmarks in frame 3512 (1 frames later): 75 ms
Raises: 22, measured 13, found in their first frame 0; delay p50 61 ms, p95 75, max 76 ms
Recorded: D:\Repositories\badsworm-workspace\projects\tenmark\tracker\recordings\2026-12-26_08-36-41_raises.jsonl (3541 frames, landmarks only)
Result: OK

[exited with code 0]
```

The frame rate was 29.5 fps in daylight.

**The entry rule missed most raises.** The band motion before each raise, from
the recording (k is the first frame with a present hand):

```text
raise  1 k   77 ---- Left  0.99 wrist y 0.88 x 0.04 lowest y 0.88
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 .001 .007 .003 .003 .004 .003 .001 .001 .001 0 0
raise  2 k  198 ---- Left  0.92 wrist y 0.97 x 0.07 lowest y 0.97
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .014 .014 .011 .011
raise  3 k  348 meas Left  0.96 wrist y 1.01 x 0.11 lowest y 1.01
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .003 .033 .009
raise  4 k  507 meas Left  0.96 wrist y 1.06 x 0.12 lowest y 1.06
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .001 .029 .014
raise  5 k  657 ---- Left  0.87 wrist y 1.03 x 0.17 lowest y 1.03
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .022 .016 .009 .003
raise  6 k  823 meas Left  0.97 wrist y 1.03 x 0.07 lowest y 1.03
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .020 .024
raise  7 k  970 ---- Left  1.00 wrist y 1.01 x 0.17 lowest y 1.01
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .012 .026 .010 .003
raise  8 k 1120 ---- Left  0.93 wrist y 1.02 x 0.16 lowest y 1.02
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .027 .019 .010 .006
raise  9 k 1270 meas Left  0.85 wrist y 1.05 x 0.10 lowest y 1.05
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .015 .025 .016
raise 10 k 1446 ---- Left  0.99 wrist y 1.02 x 0.14 lowest y 1.02
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .009 .030 .014 .007
raise 11 k 1591 meas Left  0.85 wrist y 1.07 x 0.08 lowest y 1.07
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .033 .021
raise 12 k 1724 ---- Left  0.87 wrist y 1.04 x 0.14 lowest y 1.04
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .004 .030 .018 .011
raise 13 k 1894 meas Left  0.71 wrist y 1.05 x 0.11 lowest y 1.05
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .001 .031 .018
raise 14 k 2072 ---- Left  0.84 wrist y 1.05 x 0.10 lowest y 1.05
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .002 .033 .013 .009
raise 15 k 2242 ---- Left  0.94 wrist y 1.06 x 0.12 lowest y 1.06
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .022 .019 .016
raise 16 k 2439 meas Left  0.97 wrist y 1.05 x 0.15 lowest y 1.05
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .009 .023 .011
raise 17 k 2629 meas Left  0.95 wrist y 1.07 x 0.13 lowest y 1.07
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .034 .013
raise 18 k 2800 meas Left  0.97 wrist y 1.08 x 0.13 lowest y 1.08
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .027 .013
raise 19 k 2984 meas Left  0.93 wrist y 1.08 x 0.11 lowest y 1.08
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .032 .017
raise 20 k 3170 meas Left  0.96 wrist y 1.08 x 0.15 lowest y 1.08
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .030 .013
raise 21 k 3338 meas Left  0.67 wrist y 1.03 x 0.10 lowest y 1.03
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .036 .016
raise 22 k 3512 meas Left  0.78 wrist y 1.08 x 0.17 lowest y 1.08
     band motion k-20..k: 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .001 .026 .014
```

The hand produces a burst of 2 to 4 frames of motion that often fades below
the first rule's threshold (0.02) in the frame just before the hand is found,
so the walk back stopped at once. Raise 1 entered at the image's edge
(x 0.04) with almost no band motion. Still frames stay at 0.002 or less.

**Change (test first):** the entry is now the start of the burst: walk back
while the motion stays above 0.003, and count the burst only if it peaks above
0.01. The new tests failed on the old rule
(`test_the_entry_is_the_start_of_the_motion_burst_even_if_it_fades`,
`test_a_quiet_frame_ends_the_burst`); the full suite then passed (77 tests).
Both recordings analysed again:

```text
$ .venv\Scripts\python replay.py recordings\2026-12-26_08-36-41_raises.jsonl --no-window
Replay 2026-12-26_08-36-41_raises.jsonl: recorded 2026-12-26T08:36:43+01:00, frame 640x480, gesture hand Right, labels task=raises
Session: 3541 frames over 120.03 s
Frames: 29.49 fps; interval p50 32.1 ms, p95 47.9, max 87.9
Tracker: processing p50 16.5 ms, p95 30.4, max 49.1
Frames with no hand 2387 (67.4%), one hand 1154 (32.6%), two hands 0 (0.0%)
Hands: Right in 1020 (28.8%), Left in 134 (3.8%)
Brief detections (a hand in fewer than 3 frames in a row): 0
Raise 1: no clear motion in the entry band; not measured
Raise 2: entry frame 195, landmarks in frame 198 (3 frames later): 126 ms
Raise 3: entry frame 346, landmarks in frame 348 (2 frames later): 92 ms
Raise 4: entry frame 506, landmarks in frame 507 (1 frames later): 59 ms
Raise 5: entry frame 654, landmarks in frame 657 (3 frames later): 141 ms
Raise 6: entry frame 822, landmarks in frame 823 (1 frames later): 62 ms
Raise 7: entry frame 967, landmarks in frame 970 (3 frames later): 130 ms
Raise 8: entry frame 1117, landmarks in frame 1120 (3 frames later): 125 ms
Raise 9: entry frame 1268, landmarks in frame 1270 (2 frames later): 91 ms
Raise 10: entry frame 1443, landmarks in frame 1446 (3 frames later): 127 ms
Raise 11: entry frame 1590, landmarks in frame 1591 (1 frames later): 61 ms
Raise 12: entry frame 1721, landmarks in frame 1724 (3 frames later): 144 ms
Raise 13: entry frame 1893, landmarks in frame 1894 (1 frames later): 61 ms
Raise 14: entry frame 2070, landmarks in frame 2072 (2 frames later): 98 ms
Raise 15: entry frame 2240, landmarks in frame 2242 (2 frames later): 94 ms
Raise 16: entry frame 2437, landmarks in frame 2439 (2 frames later): 108 ms
Raise 17: entry frame 2628, landmarks in frame 2629 (1 frames later): 63 ms
Raise 18: entry frame 2799, landmarks in frame 2800 (1 frames later): 59 ms
Raise 19: entry frame 2983, landmarks in frame 2984 (1 frames later): 61 ms
Raise 20: entry frame 3169, landmarks in frame 3170 (1 frames later): 61 ms
Raise 21: entry frame 3337, landmarks in frame 3338 (1 frames later): 65 ms
Raise 22: entry frame 3511, landmarks in frame 3512 (1 frames later): 75 ms
Raises: 22, measured 21, found in their first frame 0; delay p50 91 ms, p95 141, max 144 ms
exit=0
$ .venv\Scripts\python replay.py recordings\2026-12-26_08-33-27_raises.jsonl --no-window
Replay 2026-12-26_08-33-27_raises.jsonl: recorded 2026-12-26T08:33:29+01:00, frame 640x480, gesture hand Right, labels task=raises
Session: 2516 frames over 92.05 s
Frames: 27.32 fps; interval p50 32.2 ms, p95 48.0, max 95.2
Tracker: processing p50 20.0 ms, p95 37.3, max 59.1
Frames with no hand 2073 (82.4%), one hand 441 (17.5%), two hands 2 (0.1%)
Hands: Right in 236 (9.4%), Left in 207 (8.2%)
Brief detections (a hand in fewer than 3 frames in a row): 8
Raise 1: no clear motion in the entry band; not measured
Raise 2: entry frame 255, landmarks in frame 267 (12 frames later): 418 ms
Raise 3: entry frame 411, landmarks in frame 419 (8 frames later): 306 ms
Raise 4: no clear motion in the entry band; not measured
Raise 5: no clear motion in the entry band; not measured
Raise 6: no clear motion in the entry band; not measured
Raise 7: no clear motion in the entry band; not measured
Raise 8: no clear motion in the entry band; not measured
Raise 9: no clear motion in the entry band; not measured
Raise 10: no clear motion in the entry band; not measured
Raise 11: no clear motion in the entry band; not measured
Raise 12: entry frame 2103, landmarks in frame 2111 (8 frames later): 285 ms
Raises: 12, measured 3, found in their first frame 0; delay p50 306 ms, p95 407, max 418 ms
exit=0
```

**Measurement (daylight, 29.5 fps, 21 of 22 raises):** from the hand entering
the view to its first landmarks, p50 91 ms, p95 141 ms, max 144 ms. The first
recording's three measured raises (285 to 418 ms) come from a run with mixed
hands and side entries; long arm movement in the band makes the entry early,
which this rule cannot tell apart.

**Handedness at entry.** In every raise the first frames were labelled `Left`
although the owner raised the right hand:

```text
raise  1: held  38 frames; labels at start LLLRRRRRRRRRRR; first Right after 3 frames (107 ms, wrist y then 0.82); Left after that: 1
raise  2: held  46 frames; labels at start LRRRRRRRRRRRRR; first Right after 1 frames (35 ms, wrist y then 0.95); Left after that: 2
raise  3: held  47 frames; labels at start LLRRRRRRRRRRRR; first Right after 2 frames (69 ms, wrist y then 0.98); Left after that: 1
raise  4: held  44 frames; labels at start LLLLLRRRRRRRRR; first Right after 5 frames (167 ms, wrist y then 1.00); Left after that: 2
raise  5: held  50 frames; labels at start LLLRRRRRRRRRRR; first Right after 3 frames (103 ms, wrist y then 1.00); Left after that: 3
raise  6: held  50 frames; labels at start LLLLLRRRRRRRRR; first Right after 5 frames (187 ms, wrist y then 1.00); Left after that: 1
raise  7: held  43 frames; labels at start LRRRRRRRRRRRRR; first Right after 1 frames (34 ms, wrist y then 1.02); Left after that: 3
raise  8: held  49 frames; labels at start LRRRRRRLRRRRLR; first Right after 1 frames (33 ms, wrist y then 1.02); Left after that: 10
raise  9: held  51 frames; labels at start LLRRRRRRRRRRRR; first Right after 2 frames (67 ms, wrist y then 1.03); Left after that: 2
raise 10: held  42 frames; labels at start LRRRRRRLRRRRRL; first Right after 1 frames (36 ms, wrist y then 1.02); Left after that: 5
raise 11: held  46 frames; labels at start LLLLRRRRRRRRRR; first Right after 4 frames (157 ms, wrist y then 1.00); Left after that: 2
raise 12: held  53 frames; labels at start LRRRRRRRRRRRRR; first Right after 1 frames (37 ms, wrist y then 1.05); Left after that: 0
raise 13: held  69 frames; labels at start LLLLRRLRRRRRRR; first Right after 4 frames (136 ms, wrist y then 1.01); Left after that: 4
raise 14: held  64 frames; labels at start LRRRRRLRRRRRRR; first Right after 1 frames (41 ms, wrist y then 1.04); Left after that: 11
raise 15: held  81 frames; labels at start LLLRRRRRRRRRRR; first Right after 3 frames (102 ms, wrist y then 1.01); Left after that: 1
raise 16: held  69 frames; labels at start LLLRRRRRRRRRRR; first Right after 3 frames (99 ms, wrist y then 0.99); Left after that: 0
raise 17: held  54 frames; labels at start LRLRRRRRRRRRRR; first Right after 1 frames (37 ms, wrist y then 1.05); Left after that: 3
raise 18: held  44 frames; labels at start LRLLLRRRRRRRRR; first Right after 1 frames (32 ms, wrist y then 1.09); Left after that: 10
raise 19: held  67 frames; labels at start LLRRRLRRLRRRRR; first Right after 2 frames (67 ms, wrist y then 1.03); Left after that: 12
raise 20: held  48 frames; labels at start LRLLRRRRRRRRRR; first Right after 1 frames (35 ms, wrist y then 1.07); Left after that: 9
raise 21: held  70 frames; labels at start LLLRRRRRRRRRRR; first Right after 3 frames (112 ms, wrist y then 0.99); Left after that: 1
raise 22: held  29 frames; labels at start LRLLRRRRRRRRRR; first Right after 1 frames (32 ms, wrist y then 1.07); Left after that: 2
frames labelled Left before the first Right: median 2, max 5; time median 67 ms, max 187 ms
```

The wrong label lasts 1 to 5 frames, and `Left` also comes back for single
frames later in a hold, mostly while the wrist is at or below the bottom edge
(y ≥ 1.0) and only part of the hand is in view. Time from entry to the first
frame with the right label:

```text
$ python <scratch>/entry_to_correct_hand.py recordings/2026-12-26_08-36-41_raises.jsonl  (scratch analysis)
raises measured 21
entry -> first landmarks:        p50 91 ms, p95 141, max 144
entry -> first frame Right:      p50 164 ms, p95 245, max 250
per raise (found / correct hand, ms): 126/159, 92/163, 59/230, 141/245, 62/250, 130/164, 125/159, 91/158, 127/165, 61/217, 144/182, 61/196, 98/136, 94/195, 108/207, 63/99, 59/92, 61/129, 61/94, 65/173, 75/109
exit=0
```

Consequences for later stages: a recognizer cannot trust the label of a hand's
first frames, and the deflect budget (300 ms from entering the view) already
spends about 160 ms, up to 250 ms, before the hand is even labelled correctly
in daylight. At the 14 fps of the usual room light every frame takes 70 ms
instead of 34, so these times are likely longer there; that is not measured
yet.

### 8.3 Step 3: replay in the window

The owner's first attempt named `...raises.json` instead of `.jsonl`; the
replayer refused it (`FAILED: [Errno 2] No such file or directory`). Then:

```text
$ D:/Repositories/badsworm-workspace/projects/tenmark/tracker/.venv/Scripts/python.exe D:/Repositories/badsworm-workspace/projects/tenmark/tracker/replay.py D:/Repositories/badsworm-workspace/projects/tenmark/tracker/recordings/2026-12-26_08-36-41_raises.jsonl
Replay 2026-12-26_08-36-41_raises.jsonl: recorded 2026-12-26T08:36:43+01:00, frame 640x480, gesture hand Right, labels task=raises
Session: 3541 frames over 120.03 s
Frames: 29.49 fps; interval p50 32.1 ms, p95 47.9, max 87.9
Tracker: processing p50 16.5 ms, p95 30.4, max 49.1
Frames with no hand 2387 (67.4%), one hand 1154 (32.6%), two hands 0 (0.0%)
Hands: Right in 1020 (28.8%), Left in 134 (3.8%)
Brief detections (a hand in fewer than 3 frames in a row): 0
Raise 1: no clear motion in the entry band; not measured
Raise 2: entry frame 195, landmarks in frame 198 (3 frames later): 126 ms
Raise 3: entry frame 346, landmarks in frame 348 (2 frames later): 92 ms
Raise 4: entry frame 506, landmarks in frame 507 (1 frames later): 59 ms
Raise 5: entry frame 654, landmarks in frame 657 (3 frames later): 141 ms
Raise 6: entry frame 822, landmarks in frame 823 (1 frames later): 62 ms
Raise 7: entry frame 967, landmarks in frame 970 (3 frames later): 130 ms
Raise 8: entry frame 1117, landmarks in frame 1120 (3 frames later): 125 ms
Raise 9: entry frame 1268, landmarks in frame 1270 (2 frames later): 91 ms
Raise 10: entry frame 1443, landmarks in frame 1446 (3 frames later): 127 ms
Raise 11: entry frame 1590, landmarks in frame 1591 (1 frames later): 61 ms
Raise 12: entry frame 1721, landmarks in frame 1724 (3 frames later): 144 ms
Raise 13: entry frame 1893, landmarks in frame 1894 (1 frames later): 61 ms
Raise 14: entry frame 2070, landmarks in frame 2072 (2 frames later): 98 ms
Raise 15: entry frame 2240, landmarks in frame 2242 (2 frames later): 94 ms
Raise 16: entry frame 2437, landmarks in frame 2439 (2 frames later): 108 ms
Raise 17: entry frame 2628, landmarks in frame 2629 (1 frames later): 63 ms
Raise 18: entry frame 2799, landmarks in frame 2800 (1 frames later): 59 ms
Raise 19: entry frame 2983, landmarks in frame 2984 (1 frames later): 61 ms
Raise 20: entry frame 3169, landmarks in frame 3170 (1 frames later): 61 ms
Raise 21: entry frame 3337, landmarks in frame 3338 (1 frames later): 65 ms
Raise 22: entry frame 3511, landmarks in frame 3512 (1 frames later): 75 ms
Raises: 22, measured 21, found in their first frame 0; delay p50 91 ms, p95 141, max 144 ms
```

Owner's observation (2026-12-26): the skeletons repeated the raises as the
owner made them.

### 8.4 Owner decision: the motion number stays

On 2026-12-26 the owner agreed that recordings keep, besides the hand
coordinates, one motion number per frame (the share of the bottom band that
changed). It is not an image and the image cannot be rebuilt from it.

### 8.5 Raise measurement labelled room light: the hand was not found (09:16)

The owner ran the step 2 command with `--label light=room` and stopped it
after 28 s. MediaPipe log lines are filtered out:

```text
$ D:/Repositories/badsworm-workspace/projects/tenmark/tracker/.venv/Scripts/python.exe D:/Repositories/badsworm-workspace/projects/tenmark/tracker/live_view.py --record --label task=raises --label light=room --seconds 120
Camera 0 (dshow): repeated frames skipped 0; failed reads 0; stopped by the user
Session: 791 frames over 28.18 s
Frames: 28.04 fps; interval p50 32.0 ms, p95 47.9, max 1379.6
Tracker: processing p50 16.3 ms, p95 31.5, max 41.4
Frames with no hand 654 (82.7%), one hand 137 (17.3%), two hands 0 (0.0%)
Hands: Right in 109 (13.8%), Left in 28 (3.5%)
Brief detections (a hand in fewer than 3 frames in a row): 2
Raise 1: entry frame 453, landmarks in frame 463 (10 frames later): 365 ms
Raise 2: entry frame 537, landmarks in frame 543 (6 frames later): 247 ms
Raise 3: entry frame 627, landmarks in frame 630 (3 frames later): 122 ms
Raises: 3, measured 3, found in their first frame 0; delay p50 247 ms, p95 353, max 365 ms
Recorded: D:\Repositories\badsworm-workspace\projects\tenmark\tracker\recordings\2026-12-26_09-16-02_raises_room.jsonl (791 frames, landmarks only)
Result: OK
```

Owner's observation (2026-12-26): the hand was not picked up by the camera
until the owner brought it in front of the face.

The frame rate (28 fps) matches daylight rather than the 14 fps of the usual
room light. The agent compared this recording with the 08:36 one
(scratch analysis of the two files with `read_session` and `find_raises`).
Motion bursts are runs of frames with band motion above 0.3% that peak above
1%:

| | 08:36 session | 09:16 session |
|---|---|---|
| Motion bursts with no hand just before | 42 | 7 |
| Of those, no hand within 1 s after the burst | 0 | 4 (at 10.9, 11.2, 13.6 and 14.7 s) |
| Peak motion to first landmarks (ms) | median 32 | 240, 144, 32 |
| Lowest landmark at first detection (y, 1 = bottom edge) | 0.97 to 1.08 | 0.94, 0.79, 0.97 |
| Wrist x at first detection (unmirrored, 0 = owner's right edge) | 0.07 to 0.17 | 0.19, 0.13, 0.26 |
| First frames labelled `Left` | 1 to 5 | 7, 4, 1 |

In the 08:36 session the hand was found while still crossing the bottom edge.
At 09:16, four raises were never found, and the three measured ones were found
only higher up and nearer the centre. That agrees with the owner's
observation, so these three delays do not measure the usual raise. The cause
is not yet known: the recording holds no images, by design.

The 1379.6 ms gap is between frames 110 and 111 (t 3.73 to 5.11 s), with no
hand in view and no band motion. Its cause is not known.

Owner's answers on the scene (2026-12-26): at 09:16 the room light was on and
daylight came in; the strongest light was at the owner's side; the raises
were made as at 08:36. So the difference from 08:36 is the light: the room
light on, and later-morning daylight from the side.

**The count added to the report.** So that the next sessions show the misses
live, the report now counts entries with no hand found: a burst of band motion
peaking above 1% with no present hand from 0.5 s before it to 1 s after it
(`find_missed_entries` in `tenmark_tracker/raises.py`; `describe_recording`
in `tenmark_tracker/report.py`, used by `live_view.py` and `replay.py`).
Tests first:

```text
$ .venv/Scripts/python.exe -m unittest tests.test_raises tests.test_report
ImportError: cannot import name 'find_missed_entries' from 'tenmark_tracker.raises'
ImportError: cannot import name 'MissedEntry' from 'tenmark_tracker.raises'
FAILED (errors=2)
$ .venv/Scripts/python.exe -m unittest tests.test_report tests.test_replay
ImportError: cannot import name 'describe_recording' from 'tenmark_tracker.report'
AssertionError: 'Entries with no hand found (band motion, no hand within 1 s): 0' not found in 'Replay s.jsonl: ...
FAILED (failures=1, errors=1)
$ .venv/Scripts/python.exe -m unittest discover -s tests -t .
Ran 86 tests in 1.578s
OK
```

(The run also prints `FAILED` lines from the `check_env` tests that feed a
broken fake camera on purpose.)

On the two real recordings:

```text
$ .venv/Scripts/python.exe replay.py recordings/2026-12-26_08-36-41_raises.jsonl --no-window
Replay 2026-12-26_08-36-41_raises.jsonl: recorded 2026-12-26T08:36:43+01:00, frame 640x480, gesture hand Right, labels task=raises
Brief detections (a hand in fewer than 3 frames in a row): 0
Raises: 22, measured 21, found in their first frame 0; delay p50 91 ms, p95 141, max 144 ms
Entries with no hand found (band motion, no hand within 1 s): 0
$ .venv/Scripts/python.exe replay.py recordings/2026-12-26_09-16-02_raises_room.jsonl --no-window
Replay 2026-12-26_09-16-02_raises_room.jsonl: recorded 2026-12-26T09:16:04+01:00, frame 640x480, gesture hand Right, labels task=raises, light=room
Brief detections (a hand in fewer than 3 frames in a row): 2
Raises: 3, measured 3, found in their first frame 0; delay p50 247 ms, p95 353, max 365 ms
Entries with no hand found (band motion, no hand within 1 s): 4, at 10.9 s, 11.2 s, 13.6 s, 14.7 s
```

(Only the lines that differ between the two files are shown.)

### 8.6 Still to do in the live session

- Find why the hand was not found at 09:16, then the raise measurement in
  the usual room light, and step 4 (camera setting).
- The owner's acceptance of stage 1.

## 9. Light profiles and calibration

Built from `projects/tenmark/design/calibration.md` (approved 2026-12-26)
following `projects/tenmark/design/calibration-plan.md`. Not committed: Git is
on hold. Test command, run from `projects/tenmark/tracker/`:
`.venv/Scripts/python.exe -u -m unittest discover -s tests -t .`. Its
summary is the `Ran … tests` line and `OK`; the `FAILED` lines around it are
the `check_env` tests' deliberate fake-camera output.

### 9.1 Task 1: camera settings and the probe (agent part)

Files: `tenmark_tracker/camera_settings.py`, `probe_camera.py`,
`tests/test_camera_settings.py`.

RED, `.venv/Scripts/python.exe -m unittest tests.test_camera_settings`:

```text
ImportError: Failed to import test module: test_camera_settings
ModuleNotFoundError: No module named 'tenmark_tracker.camera_settings'
```

GREEN: `Ran 9 tests … OK`; full suite `Ran 95 tests … OK`.
`probe_camera.py --help` prints its usage. The probe has not run: it writes
to the camera and waits for the owner (plan Task 1, step 6).
`SETTING_RANGES` is still empty and `EXPOSURE_AUTO_ON_VALUE` is the
provisional 1.0.

### 9.2 Task 2: profile store

Files: `tenmark_tracker/profiles.py`, `tests/test_profiles.py`, `.gitignore`
(`camera_profiles.json` and its `.tmp`).

RED, `.venv/Scripts/python.exe -m unittest tests.test_profiles`:

```text
ImportError: Failed to import test module: test_profiles
ModuleNotFoundError: No module named 'tenmark_tracker.profiles'
```

GREEN: `Ran 8 tests … OK`; full suite `Ran 103 tests … OK`. The corrupt-file
test covers a truncated file, a wrong format and a profile with no settings:
each raises `ProfileFormatError` naming the file, and the file's bytes are
unchanged.

### 9.3 Task 3: live raise watcher

Files: `tenmark_tracker/live_raises.py`, `tenmark_tracker/raises.py`
(`MissedEntry.last_t`), `tests/helpers.py` (`make_hand_at`),
`tests/test_live_raises.py`, `tests/test_raises.py`.

RED: `ModuleNotFoundError: No module named 'tenmark_tracker.live_raises'`
and `AttributeError: 'MissedEntry' object has no attribute 'last_t'`.

The first implementation re-judged every event on each update over the 4 s
window. Two tests failed on it. In the synthetic session the watcher reported
a missed entry at frame 185 that the offline analysis does not see
(`Lists differ: [185] != []`). A targeted test gave a false raise
(`Lists differ: [10, 21] != [10]`). Cause: once the window cuts a present
hand down to 2 frames, that hand no longer counts as present. The watcher now
judges each event once, on the update where it becomes known. A third
targeted test, motion just after a hand left, fails with the old rule
(checked in a scratch run) and passes now.

GREEN: `tests.test_live_raises` and `tests.test_raises`, `Ran 30 tests … OK`.
Then, with the motion test added, `tests.test_live_raises` `Ran 10 tests … OK`.

Live watcher against the offline analysis on the owner's recordings, which
are not in the repository (scratch script `watch_vs_offline.py`):

```text
2026-12-26_08-36-41_raises.jsonl: 3541 frames; live {'no_entry': 1, 'found': 21}; offline 22 raises, 0 missed; same raises True, same delays True, same missed True; 0.03 ms per update
2026-12-26_09-16-02_raises_room.jsonl: 791 frames; live {'missed': 4, 'late': 2, 'found': 1}; offline 3 raises, 4 missed; same raises True, same delays True, same missed True; 0.04 ms per update
```

By the pass rule, the 09:16 light fails (4 missed and 2 found too high), as
the owner saw.

### 9.4 Task 4: prompt runner, pass rule and run log

Files: `tenmark_tracker/prompts.py`, `tenmark_tracker/run_log.py`,
`tests/test_prompts.py`, `tests/test_run_log.py`.

RED, `.venv/Scripts/python.exe -m unittest tests.test_prompts tests.test_run_log`:

```text
ModuleNotFoundError: No module named 'tenmark_tracker.prompts'
```

At first one test failed: `test_runner_is_done_after_the_needed_counted_raises`
gave `p95 227 ms over 200 ms`. The cause was the test's simulated owner, whose
hand appeared three frames after the band burst began. That is 227 ms at
14 fps, unlike the recordings. The simulated hand now appears in the burst's
second frame, 84 ms. GREEN: `Ran 21 tests … OK`.

The runner tests drive a simulated owner who answers each prompt. They cover:
- settling, then the first prompt;
- the states prompt, lower, clearing, prompt;
- a timeout;
- a burst 3.9 s after the prompt, judged as missed;
- a void and a camera stall of 1.4 s, each repeated with the same prompt
  number;
- done after the needed raises;
- the cap at twice the prompts;
- replay from the events giving the same outcomes and verdict.

### 9.5 Task 1: the probe with the owner (2026-12-26, about 12:25)

The owner's first command reached the chat without running: a space came
before `!`. The agent ran the three steps, and the owner read the driver
window. Commands run from `projects/tenmark/tracker/`. MediaPipe's log lines
are left out.

Step 1, `.venv\Scripts\python live_view.py --camera-settings --seconds 20`,
was run twice so the owner could find the box:

```text
Session: 559 frames over 20.00 s
Frames: 27.90 fps; interval p50 32.7 ms, p95 49.4, max 116.0
Tracker: processing p50 24.6 ms, p95 41.5, max 61.2
---
Session: 581 frames over 20.02 s
Frames: 28.97 fps; interval p50 32.2 ms, p95 46.8, max 72.8
Tracker: processing p50 24.1 ms, p95 33.0, max 49.6
```

The owner, before the probe: "si e' spuntata. nella prima pagina non si
legge automatico o auto". Exposure Auto was ticked in the camera control
tab. The first tab (brightness, contrast and the like) has no Auto box.

Step 2, `.venv\Scripts\python probe_camera.py`, elapsed 50 s:

```text
brightness: original 0; set->read -64->-64, -32->-32, 0->0, 32->32, 64->64, 128->64, 255->64; accepted 5 of 7 (-64..64); restored True
contrast: original 32; set->read 0->0, 16->16, 32->32, 64->64, 95->64, 100->64, 255->64; accepted 4 of 7 (0..64); restored True
saturation: original 64; set->read 0->0, 32->32, 64->64, 100->100, 128->128, 255->128; accepted 5 of 6 (0..128); restored True
gain: original 0; set->read 0->0, 16->16, 32->32, 64->64, 100->100, 128->100, 255->100; accepted 5 of 7 (0..100); restored True
exposure: original -6; set->read -13->-13, -12->-12, -11->-11, -10->-10, -9->-9, -8->-8, -7->-7, -6->-6, -5->-5, -4->-4, -3->-3, -2->-2, -1->-1; accepted 13 of 13 (-13..-1); restored True
gamma: original 100; set->read 72->72, 100->100, 150->150, 300->300, 500->500; accepted 5 of 5 (72..500); restored True
sharpness: original 0; set->read 0->0, 2->2, 4->4, 6->6, 7->6, 100->6; accepted 4 of 6 (0..6); restored True
backlight: original 1; set->read 0->0, 1->1, 2->2; accepted 3 of 3 (0..2); restored True
Exposure as found: -6; frame rate 30.2 fps
Manual exposure -6: set returned True; reads -6; frame rate 30.4 fps
Automatic exposure with value 1: set returned True; exposure reads -6; auto reads -1; frame rate 30.4 fps
Now check the exposure Auto box in the driver window (live_view.py --camera-settings).
```

Step 3, the same command as step 1:

```text
Session: 206 frames over 20.08 s
Frames: 10.21 fps; interval p50 87.4 ms, p95 177.4, max 283.2
Tracker: processing p50 73.8 ms, p95 145.8, max 260.7
Entries with no hand found (band motion, no hand within 1 s): 4, at 0.3 s, 8.5 s, 9.6 s, 10.7 s
```

The owner, after the probe: "si". Exposure Auto is ticked again. In step 3
the frame rate tells nothing about exposure. Processing took 74 ms a frame
instead of 24, so the PC was busy, and the frame interval follows the
processing time. The four band entries are probably the owner moving to
read the window. This is not confirmed.

Decided from this: `EXPOSURE_AUTO_ON_VALUE` = 1, as the owner's reading
shows; `--auto-on-value 0.75` was not needed. `SETTING_RANGES` holds the
accepted values, with step 1:

| Setting | Range |
|---|---|
| brightness | −64 to 64 |
| contrast | 0 to 64 |
| saturation | 0 to 128 |
| gain | 0 to 100 |
| exposure | −13 to −1 |
| gamma | 72 to 500 |
| sharpness | 0 to 6 |
| backlight | 0 to 2 |

Test, `.venv/Scripts/python.exe -m unittest tests.test_camera_settings`.
RED: `test_every_setting_has_a_probed_range` failed with
`Items in the second set but not the first`. GREEN: `Ran 10 tests … OK`.

### 9.6 Task 5: shared capture loop, `calibrate.py` and the settings screen (agent part)

Files:
- new: `tenmark_tracker/capture_loop.py` (`run` moved from `live_view.py`,
  plus `until`), `tenmark_tracker/settings_screen.py` and `calibrate.py`,
  with the commands `list`, `delete`, `restore` and `manual`;
- changed: `tenmark_tracker/camera_settings.py` (`remember_camera`,
  `restore_camera`), `tenmark_tracker/overlay.py` (`draw_prompt`),
  `tenmark_tracker/run_log.py` (`RecordedPrompts`) and `live_view.py`;
- tests: `tests/test_capture_loop.py` (with the `run` tests moved from
  `tests/test_live_view.py`), `tests/test_settings_screen.py`,
  `tests/test_calibrate.py`, `tests/scene.py` (a simulated camera, tracker
  and owner on a fake clock) and `tests/helpers.py` (`FakeCapture` and
  `NoHandsTracker`).

RED:
- after the move: `TypeError: run() got an unexpected keyword argument 'until'`;
  the moved tests passed;
- `cannot import name 'remember_camera'`;
- `cannot import name 'draw_prompt'`;
- `cannot import name 'RecordedPrompts'`;
- `No module named 'calibrate'`.

GREEN: the targeted modules give `Ran 33 tests … OK` and
`tests.test_calibrate` gives `Ran 10 tests … OK`. One `test_calibrate` test
runs a full ten-raise verification on the screen with the simulated owner.
It checks the profile saved as verified, then recomputes the verdict from
the run folder with `replay_prompts`. Full suite:
`.venv/Scripts/python.exe -u -m unittest discover -s tests -t .` gives
`Ran 162 tests … OK`.

Real window with a fake camera (scratch `window_smoke.py`, 20 polls):
`window ok; actions {None} values 9 settings`.

### 9.7 Task 5: the settings screen with the owner (2026-12-26, 14:51 to 14:55)

The owner's first `!` command reached bash, which dropped the backslashes,
so it did not run:

```text
/usr/bin/bash: line 1: cd: D:Repositoriesbadsworm-workspaceprojectstenmarktracker: No such file or directory
```

The agent ran `.venv\Scripts\python calibrate.py manual day-manual` from
`projects/tenmark/tracker/`. The name `day-manual` keeps this test apart
from the automatic `day` profile planned for Task 8. The program printed:

```text
Saved profile day-manual (not verified): {'brightness': 0.0, 'contrast': 32.0, 'saturation': 64.0, 'gain': 0.0,
'exposure': -6.0, 'gamma': 100.0, 'sharpness': 0.0, 'backlight': 1.0, 'exposure_auto': 0.0}
Camera 0 (dshow): original values put back
```

The owner said "si, tutto ok". Asked whether every slider changed the image
and whether the prompts read well from the seat, they answered "si
esattamente".

The verification run is `recordings/calibration/2026-12-26_14-52-34_verification_day-manual/`.
Its settings had `exposure_auto` 1.0, with the other values as saved. Its
verdict, from `run.json`: `passed false`, reason
`1 of 10 raises missed (1 found too high)`, `counted 10`, `missed 1`,
`p95_ms 182.8`. The verdict recomputed from the folder (`read_run` and
`replay_prompts`) is the same as the live one. The part lasted 28.8 s:
765 frames at 26.5 fps.

| Prompt | Outcome | Delay | Lowest y |
|---|---|---|---|
| 1 | found too high | 377 ms | 0.89 |
| 2 | found | 119 ms | 1.05 |
| 3 | found | 153 ms | 1.06 |
| 4 | found | 135 ms | 1.04 |
| 5 | found | 189 ms | 1.05 |
| 6 | found | 123 ms | 1.13 |
| 7 | found | 174 ms | 1.09 |
| 8 | found | 149 ms | 1.09 |
| 9 | found | 127 ms | 1.12 |
| 10 | found | 125 ms | 1.10 |

`calibrate.py list` afterwards:

```text
Light profiles in D:\Repositories\badsworm-workspace\projects\tenmark\tracker\camera_profiles.json:
day-manual  manual  2026-12-26  not verified
```

Open: the profile was saved with `exposure_auto` 0.0, while the verification
used 1.0. So the values changed between the end of the verification and `s`,
and the verification does not carry over. The cause is not known yet: the
owner was asked whether a slider was touched. The screen does not report
slider changes, so its output cannot settle it.

Follow-up, agent: the screen now prints every slider change with its time,
for example `14:53:10 exposure -> -6`. Its save message lists the values
changed since the verification, for example
`Saved profile lamp (not verified: changed since the verification: exposure_auto 1 -> 0)`.
RED: `AttributeError: 'SettingsController' object has no attribute 'changed_since_verification'`,
`TypeError: … unexpected keyword argument 'on_change'`, and the screen test
`'exposure -> -6' not found`. GREEN: `Ran 24 tests … OK`.

### 9.8 Task 6: the check at start (agent part)

Files:
- new: `tenmark_tracker/check.py` (`profile_order`, `run_part`, `run_check`,
  `make_check_window` and `describe_verdict`);
- changed: `calibrate.py` (`check [<profile>]`) and `live_view.py`
  (`--profile`, `--no-check` and `--no-profile`, the check before the
  session, the header's `camera` gaining `profile`, `settings` and
  `not_applied`, and the restore at close);
- tests: `tests/test_check.py` and new tests in `tests/test_calibrate.py`
  and `tests/test_live_view.py`.

RED:
- `No module named 'tenmark_tracker.check'`;
- the void test, `AssertionError: 'found' != 'voided'`;
- nine `AttributeError` and `ImportError` failures for the missing
  `make_tracker`, `make_check_window` and `check` command.

GREEN: `tests.test_check` gives `Ran 9 tests … OK`; `tests.test_live_view`
with `tests.test_calibrate` gives `Ran 23 tests … OK`; the full suite gives
`Ran 183 tests … OK`. The check window with a fake frame (scratch
`check_window_smoke.py`) gives `check window ok; answers {True}`.

The simulated owner in these tests makes raises that are found only with
backlight compensation off. Under that rule:
- a check of night, then day, picks day and marks it as used;
- every profile starts from the original values;
- a setting the camera refuses is listed and the check still judges;
- x voids a prompt;
- quitting marks the run interrupted and marks no profile as used;
- `live_view.py` runs its session with the chosen profile, from t = 0;
- when no profile passes, it exits without recording and puts the camera
  back.

The owner's live check is still to do. It goes with Task 8, because no
profile is verified yet.

### 9.9 Task 7: automatic calibration (agent part)

Files:
- new: `tenmark_tracker/search.py` (`Config`, `Trial`, `rank_key`,
  `StepwiseSearch` and `describe_config`) and `tests/test_search.py`;
- changed: `calibrate.py` (`auto <profile>`, with its tests in
  `tests/test_calibrate.py`) and `tenmark_tracker/check.py` (the window
  title).

RED:
- `No module named 'tenmark_tracker.search'`;
- five `ERROR`s for the missing `auto` command.

The tests caught two faults of mine, both fixed:
- the bound printed as `Calibration n/8`: from a fixed best, the step 0 is
  the best itself, so the longest run is 7;
- the simulated camera read exposure 0, which clipped every step to −1. It
  now reads −6, like the AUKEY.

GREEN: `tests.test_search` with `tests.test_calibrate` gives
`Ran 29 tests … OK`; the full suite gives `Ran 199 tests … OK`.

The simulated owner's raises are found only with backlight compensation
off. A run of `calibrate.py auto day` printed:

```text
Calibration 1/7: camera as it is
  failed: 5 of 5 raises missed (5 no raise seen); 14.0 fps
Calibration 2/7: backlight compensation off
  passed (p95 72 ms, 5 raises); 14.0 fps
…
Verification: passed (p95 72 ms, 10 raises)
Saved profile day (passed (p95 72 ms, 10 raises)): {…, 'backlight': 0.0, …}
Camera 0 (dshow): original values put back
```

Other simulated cases:
- With every raise missed, all seven configurations run, gain last. No
  profile is written; the run names the closest configuration and suggests
  changing the light or `calibrate.py manual`.
- A failed verification writes nothing.
- Stopping mid-run writes nothing, puts the camera back and marks the run
  folder interrupted.
- Every part of a run recomputes from its folder to the verdict printed live.
  That test passed at once: it guards existing behaviour.

The owner's live runs are still to do (Task 8).

### 9.10 Task 8: first evening calibration (2026-12-26)

The owner described the light as: "ora sono con luce tenue calda, senza luci
esterne, si trova dietro di me a sx" (dim warm light behind the owner on the
left, with no outside light). This run targets `evening-room`, not `day`.

Before resuming the live work, the agent reran
`.venv\Scripts\python.exe -m unittest discover -s tests -t .`:
`Ran 202 tests in 4.777s`, `OK`. The suite also emitted existing resource
warnings about temporary log files; its fake camera failure messages are
expected. No tracker code was changed in this session.

The first launch at 16:55 failed before calibration began:

```text
FAILED: Camera 0 (dshow) did not open
```

Windows reported the AUKEY PC-W1 as present with status `OK`, camera access
allowed, and no other tracker process was found. A subsequent two-second
DirectShow capture opened in 1349 ms, received 30 frames at 14.28 fps, and
reported no repeated frames or failed reads. The initial opening failure's
cause remains unknown; no application or device was restarted.

After the owner said "riprendi", the agent launched:

```powershell
.venv\Scripts\python.exe -u calibrate.py auto evening-room
```

Run: `recordings/calibration/2026-12-26_17-53-53_calibration_evening-room/`.
Console: `recordings/calibration/2026-12-26_17-53-50_evening-room-console.txt`.
Raw output, excluding MediaPipe diagnostics:

```text
Calibration 1/7: camera as it is
  failed: 3 of 5 raises missed (2 found too high, 1 not found); 14.2 fps
Calibration 2/7: backlight compensation off
  failed: 5 of 5 raises missed (1 found too high, 4 not found); 14.3 fps
Calibration 3/7: exposure -7
  failed: 5 of 5 raises missed (5 no raise seen); 29.7 fps
Calibration 4/7: exposure -6
  failed: 4 of 4 raises missed (2 not found, 2 no raise seen); 28.9 fps
Calibration 5/7: exposure -5
  failed: 5 of 5 raises missed (5 not found); 28.6 fps
Calibration 6/7: gain 33
  failed: 1 of 5 raises missed (1 not found); 14.3 fps
Calibration 7/7: gain 67
  failed: 5 of 5 raises missed (5 not found); 14.3 fps
No configuration passed in this light. Closest: gain 33 (failed: 1 of 5 raises missed (1 not found)): {'brightness': 0.0, 'contrast': 32.0, 'saturation': 64.0, 'gain': 33.0, 'exposure': -6.0, 'gamma': 100.0, 'sharpness': 0.0, 'backlight': 1.0, 'exposure_auto': 1.0}
Change the light (curtain, lamp) and run it again, or adjust the settings by hand with calibrate.py manual evening-room.
Camera 0 (dshow): original values put back
```

Exit code: `1`. The run completed (`interrupted: false`), but none of the
five-raise trials passed, so the ten-raise verification was not run and no
profile was saved. For the best trial (`gain33`), four raises were found at
the required bottom edge, one was missed, and the p95 delay of the four found
raises was **515.3 ms**, also above the **200 ms** limit. Detection count alone
therefore understates the remaining problem. Camera frames were not saved.

The agent ran:

```powershell
.venv\Scripts\python.exe calibrate.py recompute 2026-12-26_17-53-53_calibration_evening-room
.venv\Scripts\python.exe calibrate.py list
```

All seven recomputed verdicts matched the live ones:
`All recomputed verdicts match the live ones.` The only profile remained
`day-manual  manual  2026-12-26  not verified`. Profiles, console logs and run
recordings were confirmed ignored by Git.

Next owner step proposed: add or move a diffuse light near the monitor so
it illuminates the raised right hand, then repeat `auto evening-room` under
that fixed lighting. This is a proposed comparison, not a confirmed diagnosis
of the failed detections. The daylight calibration, successful evening
verification, automatic profile check and stage 1 acceptance remain pending.
