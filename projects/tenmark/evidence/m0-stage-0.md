# M0 stage 0: environment ready (evidence)

**Status (2026-12-26):** done. The agent's checks pass with MediaPipe 0.10.21
(section 4); the owner's live check with the preview window passed and the
owner accepted stage 0 (section 6).

Machine: Windows 11 Pro 10.0.26300, AMD64. Webcam: AUKEY PC-W1 (from
`Win32_PnPEntity`). Commands run from `projects/tenmark/tracker/` unless noted.
Raw output follows each command. Lines starting with `INFO:`, `I0000` or
`W0000` are MediaPipe and LiteRT log messages on stderr.

**Final environment:** Python 3.12.10 in `tracker/.venv` (ignored by Git);
MediaPipe 0.10.21, opencv-contrib-python 4.10.0.84, NumPy 1.26.4 and their
pinned dependencies from `tracker/requirements.txt`; model
`hand_landmarker.task`, SHA-256
`fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1`.
Licences: [integration brief](../integration-brief.md).

## 1. First install: MediaPipe 1.5.0 (replaced)

The first environment used the latest release. Section 2 explains why it was
replaced; its logs stay here as the record of that decision.

### 1.1 Version choice (read on 2026-12-26)

- PyPI `mediapipe` 1.5.0, uploaded 2026-12-18: one Windows x64 wheel,
  `mediapipe-1.5.0-py3-none-win_amd64.whl`, SHA-256
  `7e259ee37ddbdfa3acf9f76f45d30ba366c78ac22c31093a0eeaaf05113eada7`.
  Classifiers list Python 3.9 to 3.14. `Requires-Dist`: absl-py~=2.3, certifi,
  numpy, sounddevice~=0.5, flatbuffers~=25.9, opencv-contrib-python,
  matplotlib.
- Upstream lock for Python 3.12 at tag `v1.5.0` (commit
  `e8d09278e6b868635011a1c95f2863772be20606`): `requirements_lock_3_12.txt`.
  The first `requirements.txt` pinned exactly those versions with the SHA-256
  of each Windows wheel on PyPI.
- MediaPipe depends on `opencv-contrib-python`, not `opencv-python`. Both
  install a `cv2` package, so only `opencv-contrib-python` is installed. This
  replaces the plan's `opencv-python`, and still holds with 0.10.21.
- Python 3.12.10 was already installed (`py -0p`); no new Python was installed.

### 1.2 Virtual environment and Git exclusion

```text
$ py -3.12 -m venv .venv
exit=0
$ .venv\Scripts\python --version
Python 3.12.10
$ .venv\Scripts\python -m pip --version
pip 25.0.1 from D:\Repositories\badsworm-workspace\projects\tenmark\tracker\.venv\Lib\site-packages\pip (python 3.12)

$ git check-ignore -v .venv/pyvenv.cfg models/hand_landmarker.task recordings/session.jsonl
.gitignore:18:.venv*/	.venv/pyvenv.cfg
projects/tenmark/tracker/.gitignore:2:models/*.task	models/hand_landmarker.task
projects/tenmark/tracker/.gitignore:6:recordings/*	recordings/session.jsonl
$ git check-ignore -v recordings/fixtures/.gitkeep (expect no output, exit 1)
exit=1
```

### 1.3 Install

```text
$ .venv\Scripts\python -m pip install --require-hashes --only-binary=:all: --no-cache-dir -r requirements.txt
Collecting mediapipe==1.5.0 (from -r requirements.txt (line 13))
  Downloading mediapipe-1.5.0-py3-none-win_amd64.whl (33.8 MB)
     --------------------------------------- 33.8/33.8 MB 43.7 MB/s eta 0:00:00
Collecting absl-py==2.5.1 (from -r requirements.txt (line 15))
  Downloading absl_py-2.5.1-py3-none-any.whl (137 kB)
Collecting certifi==2026.11.20 (from -r requirements.txt (line 17))
  Downloading certifi-2026.11.20-py3-none-any.whl (127 kB)
Collecting cffi==1.17.1 (from -r requirements.txt (line 19))
  Downloading cffi-1.17.1-cp312-cp312-win_amd64.whl (181 kB)
Collecting contourpy==1.3.0 (from -r requirements.txt (line 21))
  Downloading contourpy-1.3.0-cp312-cp312-win_amd64.whl (218 kB)
Collecting cycler==0.12.1 (from -r requirements.txt (line 23))
  Downloading cycler-0.12.1-py3-none-any.whl (8.3 kB)
Collecting flatbuffers==25.12.19 (from -r requirements.txt (line 25))
  Downloading flatbuffers-25.12.19-py2.py3-none-any.whl (26 kB)
Collecting fonttools==4.69.1 (from -r requirements.txt (line 27))
  Downloading fonttools-4.69.1-cp312-cp312-win_amd64.whl (3.0 MB)
     ---------------------------------------- 3.0/3.0 MB 29.1 MB/s eta 0:00:00
Collecting kiwisolver==1.4.7 (from -r requirements.txt (line 30))
  Downloading kiwisolver-1.4.7-cp312-cp312-win_amd64.whl (55 kB)
Collecting matplotlib==3.9.2 (from -r requirements.txt (line 32))
  Downloading matplotlib-3.9.2-cp312-cp312-win_amd64.whl (7.8 MB)
     ---------------------------------------- 7.8/7.8 MB 34.6 MB/s eta 0:00:00
Collecting numpy==1.26.4 (from -r requirements.txt (line 34))
  Downloading numpy-1.26.4-cp312-cp312-win_amd64.whl (15.5 MB)
     --------------------------------------- 15.5/15.5 MB 31.5 MB/s eta 0:00:00
Collecting opencv-contrib-python==4.10.0.84 (from -r requirements.txt (line 36))
  Downloading opencv_contrib_python-4.10.0.84-cp37-abi3-win_amd64.whl (45.5 MB)
     --------------------------------------- 45.5/45.5 MB 47.5 MB/s eta 0:00:00
Collecting packaging==24.1 (from -r requirements.txt (line 38))
  Downloading packaging-24.1-py3-none-any.whl (53 kB)
Collecting pillow==13.0.0 (from -r requirements.txt (line 40))
  Downloading pillow-13.0.0-cp312-cp312-win_amd64.whl (7.3 MB)
     ---------------------------------------- 7.3/7.3 MB 56.1 MB/s eta 0:00:00
Collecting pycparser==2.22 (from -r requirements.txt (line 42))
  Downloading pycparser-2.22-py3-none-any.whl (117 kB)
Collecting pyparsing==3.1.4 (from -r requirements.txt (line 44))
  Downloading pyparsing-3.1.4-py3-none-any.whl (104 kB)
Collecting python-dateutil==2.9.0.post0 (from -r requirements.txt (line 46))
  Downloading python_dateutil-2.9.0.post0-py2.py3-none-any.whl (229 kB)
Collecting six==1.16.0 (from -r requirements.txt (line 48))
  Downloading six-1.16.0-py2.py3-none-any.whl (11 kB)
Collecting sounddevice==0.5.0 (from -r requirements.txt (line 50))
  Downloading sounddevice-0.5.0-py3-none-win_amd64.whl (189 kB)
Installing collected packages: flatbuffers, six, pyparsing, pycparser, pillow, packaging, numpy, kiwisolver, fonttools, cycler, certifi, absl-py, python-dateutil, opencv-contrib-python, contourpy, cffi, sounddevice, matplotlib, mediapipe
Successfully installed absl-py-2.5.1 certifi-2026.11.20 cffi-1.17.1 contourpy-1.3.0 cycler-0.12.1 flatbuffers-25.12.19 fonttools-4.69.1 kiwisolver-1.4.7 matplotlib-3.9.2 mediapipe-1.5.0 numpy-1.26.4 opencv-contrib-python-4.10.0.84 packaging-24.1 pillow-13.0.0 pycparser-2.22 pyparsing-3.1.4 python-dateutil-2.9.0.post0 six-1.16.0 sounddevice-0.5.0
exit=0
$ .venv\Scripts\python -m pip check
No broken requirements found.
exit=0
$ .venv\Scripts\python -m pip list
Package               Version
--------------------- -----------
absl-py               2.5.1
certifi               2026.11.20
cffi                  1.17.1
contourpy             1.3.0
cycler                0.12.1
flatbuffers           25.12.19
fonttools             4.69.1
kiwisolver            1.4.7
matplotlib            3.9.2
mediapipe             1.5.0
numpy                 1.26.4
opencv-contrib-python 4.10.0.84
packaging             24.1
pillow                13.0.0
pip                   25.0.1
pycparser             2.22
pyparsing             3.1.4
python-dateutil       2.9.0.post0
six                   1.16.0
sounddevice           0.5.0
```

### 1.4 Model file

The official Hand Landmarker guide links
`https://huggingface.co/litert-community/MediaPipe-HandLandmarker-Full/resolve/main/hand_landmarker.task`.
`fetch_model.py` uses the same file pinned to repository commit
`74806d5014cdd5bd6ce94a80a0e4e93ae4cf2f9b`. Three checks agree on SHA-256
`fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1` and
7,819,105 bytes:

- Hugging Face `X-Linked-ETag` header and the model card's file table;
- the Google bucket copy
  (`https://storage.googleapis.com/mediapipe-models/hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task`),
  downloaded to a scratch folder: its MD5 `FTGEMOo4UWcP6ZFBFqnPrQ==` matches the
  bucket's `x-goog-hash`, and its SHA-256 matches;
- `fetch_model.py` below, which verifies size and SHA-256 before keeping the file.

```text
$ .venv\Scripts\python fetch_model.py
Downloading https://huggingface.co/litert-community/MediaPipe-HandLandmarker-Full/resolve/74806d5014cdd5bd6ce94a80a0e4e93ae4cf2f9b/hand_landmarker.task
Saved and verified: D:\Repositories\badsworm-workspace\projects\tenmark\tracker\models\hand_landmarker.task
SHA-256 fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1
exit=0
$ .venv\Scripts\python fetch_model.py   (second run)
Already present and verified: D:\Repositories\badsworm-workspace\projects\tenmark\tracker\models\hand_landmarker.task
SHA-256 fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1
exit=0
```

### 1.5 Tests

Written before the code. The first run failed because the modules did not
exist yet:

```text
EEE
======================================================================
ERROR: tests.test_hand_tracker (unittest.loader._FailedTest.tests.test_hand_tracker)
----------------------------------------------------------------------
ImportError: Failed to import test module: tests.test_hand_tracker
Traceback (most recent call last):
  File "C:\Users\Utente\AppData\Local\Programs\Python\Python312\Lib\unittest\loader.py", line 396, in _find_test_path
    module = self._get_module_from_name(name)
             ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "C:\Users\Utente\AppData\Local\Programs\Python\Python312\Lib\unittest\loader.py", line 339, in _get_module_from_name
    __import__(name)
  File "D:\Repositories\badsworm-workspace\projects\tenmark\tracker\tests\test_hand_tracker.py", line 9, in <module>
    from tenmark_tracker.hand_tracker import HandTracker
ModuleNotFoundError: No module named 'tenmark_tracker.hand_tracker'


======================================================================
ERROR: tests.test_model_file (unittest.loader._FailedTest.tests.test_model_file)
----------------------------------------------------------------------
ImportError: Failed to import test module: tests.test_model_file
Traceback (most recent call last):
  File "C:\Users\Utente\AppData\Local\Programs\Python\Python312\Lib\unittest\loader.py", line 396, in _find_test_path
    module = self._get_module_from_name(name)
             ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "C:\Users\Utente\AppData\Local\Programs\Python\Python312\Lib\unittest\loader.py", line 339, in _get_module_from_name
    __import__(name)
  File "D:\Repositories\badsworm-workspace\projects\tenmark\tracker\tests\test_model_file.py", line 8, in <module>
    from tenmark_tracker import model_file
ImportError: cannot import name 'model_file' from 'tenmark_tracker' (unknown location)


======================================================================
ERROR: tests.test_timing (unittest.loader._FailedTest.tests.test_timing)
----------------------------------------------------------------------
ImportError: Failed to import test module: tests.test_timing
Traceback (most recent call last):
  File "C:\Users\Utente\AppData\Local\Programs\Python\Python312\Lib\unittest\loader.py", line 396, in _find_test_path
    module = self._get_module_from_name(name)
             ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "C:\Users\Utente\AppData\Local\Programs\Python\Python312\Lib\unittest\loader.py", line 339, in _get_module_from_name
    __import__(name)
  File "D:\Repositories\badsworm-workspace\projects\tenmark\tracker\tests\test_timing.py", line 5, in <module>
    from tenmark_tracker.timing import summarize_intervals
ModuleNotFoundError: No module named 'tenmark_tracker.timing'


----------------------------------------------------------------------
Ran 3 tests in 0.001s

FAILED (errors=3)
```

After the implementation (the camera test only opens index 9, which does not
exist):

```text
$ .venv\Scripts\python -m unittest discover -s tests -t . -v
test_reports_failure_for_a_camera_index_that_does_not_exist (tests.test_check_env.CheckCameraTest.test_reports_failure_for_a_camera_index_that_does_not_exist) ... ok
test_loads_the_model_and_finds_no_hands_in_a_black_frame (tests.test_hand_tracker.HandTrackerTest.test_loads_the_model_and_finds_no_hands_in_a_black_frame) ... INFO: [environment.cc:36] Creating LiteRT environment with options
INFO: [accelerator_registry.cc:54] RegisterAccelerator: ptr=00000260C5E4ABB0, name=CpuAccelerator
INFO: [cpu_registry.cc:75] XNNPACK CPU accelerator registered.
INFO: [compiled_model.cc:1292] Flatbuffer model initialized directly from incoming litert model.
INFO: Created TensorFlow Lite XNNPACK delegate for CPU.
INFO: [environment.cc:36] Creating LiteRT environment with options
INFO: [accelerator_registry.cc:54] RegisterAccelerator: ptr=00000260C5E4C6B0, name=CpuAccelerator
INFO: [cpu_registry.cc:75] XNNPACK CPU accelerator registered.
INFO: [compiled_model.cc:1292] Flatbuffer model initialized directly from incoming litert model.
INFO: [accelerator_registry.cc:43] DestroyAccelerator: ptr=00000260C5E4ABB0, name=CpuAccelerator
INFO: [accelerator_registry.cc:43] DestroyAccelerator: ptr=00000260C5E4C6B0, name=CpuAccelerator
ok
test_refuses_a_missing_model (tests.test_hand_tracker.HandTrackerTest.test_refuses_a_missing_model) ... ok
test_discards_a_download_whose_hash_differs (tests.test_model_file.DownloadModelTest.test_discards_a_download_whose_hash_differs) ... ok
test_keeps_a_download_whose_hash_matches (tests.test_model_file.DownloadModelTest.test_keeps_a_download_whose_hash_matches) ... ok
test_accepts_the_pinned_model (tests.test_model_file.VerifyModelTest.test_accepts_the_pinned_model) ... ok
test_missing_file_names_the_path_and_the_fix (tests.test_model_file.VerifyModelTest.test_missing_file_names_the_path_and_the_fix) ... ok
test_rejects_a_file_with_the_right_size_and_other_content (tests.test_model_file.VerifyModelTest.test_rejects_a_file_with_the_right_size_and_other_content) ... ok
test_rejects_a_file_with_the_wrong_size (tests.test_model_file.VerifyModelTest.test_rejects_a_file_with_the_wrong_size) ... ok
test_needs_two_frames (tests.test_timing.SummarizeIntervalsTest.test_needs_two_frames) ... ok
test_one_long_gap_shows_in_max_and_lowers_fps (tests.test_timing.SummarizeIntervalsTest.test_one_long_gap_shows_in_max_and_lowers_fps) ... ok
test_steady_30_fps (tests.test_timing.SummarizeIntervalsTest.test_steady_30_fps) ... ok

----------------------------------------------------------------------
Ran 12 tests in 0.477s

OK
Camera 9 (dshow): FAILED to open
exit=0
```

A later run added three tests for repeated-frame detection: 15 tests, `OK`.

### 1.6 Webcam, without a window

No frame was shown or saved. "Repeated frames" are frames identical, pixel for
pixel, to the previous one; the repeat count was added before the third run.

Default backend (MSMF):

```text
$ .venv\Scripts\python check_env.py --no-window --seconds 10
INFO: [environment.cc:36] Creating LiteRT environment with options
INFO: [accelerator_registry.cc:54] RegisterAccelerator: ptr=00000287B5312520, name=CpuAccelerator
INFO: [cpu_registry.cc:75] XNNPACK CPU accelerator registered.
INFO: [compiled_model.cc:1292] Flatbuffer model initialized directly from incoming litert model.
INFO: Created TensorFlow Lite XNNPACK delegate for CPU.
INFO: [environment.cc:36] Creating LiteRT environment with options
INFO: [accelerator_registry.cc:54] RegisterAccelerator: ptr=00000287B540E510, name=CpuAccelerator
INFO: [cpu_registry.cc:75] XNNPACK CPU accelerator registered.
INFO: [compiled_model.cc:1292] Flatbuffer model initialized directly from incoming litert model.
INFO: [accelerator_registry.cc:43] DestroyAccelerator: ptr=00000287B5312520, name=CpuAccelerator
INFO: [accelerator_registry.cc:43] DestroyAccelerator: ptr=00000287B540E510, name=CpuAccelerator
Python 3.12.10 (D:\Repositories\badsworm-workspace\projects\tenmark\tracker\.venv\Scripts\python.exe)
Platform Windows-11-10.0.26300-SP0 AMD64
mediapipe 1.5.0
opencv-contrib-python 4.10.0.84
numpy 1.26.4
cv2.__version__ 4.10.0
Model: D:\Repositories\badsworm-workspace\projects\tenmark\tracker\models\hand_landmarker.task
Model: SHA-256 verified (fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1)
Model: loaded and ran once in 275 ms; hands in a black frame: 0
Camera 0 (auto): backend MSMF; opened in 11645 ms
Camera 0 (auto): first frame 1212 ms after opening
Camera 0 (auto): frame 640x480; reported 640x480 at 30.0 fps, FOURCC 22
Camera 0 (auto): measured 30.05 fps over 303 frames in 10.05 s; interval mean 33.3 ms, p50 9.6, p95 73.9, max 87.4
Camera 0 (auto): failed reads 0; window not shown
Result: OK
exit=0
```

DirectShow:

```text
$ .venv\Scripts\python check_env.py --no-window --seconds 10 --backend dshow
INFO: [environment.cc:36] Creating LiteRT environment with options
INFO: [accelerator_registry.cc:54] RegisterAccelerator: ptr=0000022F0BF595F0, name=CpuAccelerator
INFO: [cpu_registry.cc:75] XNNPACK CPU accelerator registered.
INFO: [compiled_model.cc:1292] Flatbuffer model initialized directly from incoming litert model.
INFO: Created TensorFlow Lite XNNPACK delegate for CPU.
INFO: [environment.cc:36] Creating LiteRT environment with options
INFO: [accelerator_registry.cc:54] RegisterAccelerator: ptr=0000022F0BF5C110, name=CpuAccelerator
INFO: [cpu_registry.cc:75] XNNPACK CPU accelerator registered.
INFO: [compiled_model.cc:1292] Flatbuffer model initialized directly from incoming litert model.
INFO: [accelerator_registry.cc:43] DestroyAccelerator: ptr=0000022F0BF595F0, name=CpuAccelerator
INFO: [accelerator_registry.cc:43] DestroyAccelerator: ptr=0000022F0BF5C110, name=CpuAccelerator
Python 3.12.10 (D:\Repositories\badsworm-workspace\projects\tenmark\tracker\.venv\Scripts\python.exe)
Platform Windows-11-10.0.26300-SP0 AMD64
mediapipe 1.5.0
opencv-contrib-python 4.10.0.84
numpy 1.26.4
cv2.__version__ 4.10.0
Model: D:\Repositories\badsworm-workspace\projects\tenmark\tracker\models\hand_landmarker.task
Model: SHA-256 verified (fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1)
Model: loaded and ran once in 439 ms; hands in a black frame: 0
Camera 0 (dshow): backend DSHOW; opened in 1256 ms
Camera 0 (dshow): first frame 597 ms after opening
Camera 0 (dshow): frame 640x480; reported 640x480 at 0.0 fps, FOURCC YUY2
Camera 0 (dshow): measured 14.26 fps over 144 frames in 10.03 s; interval mean 70.2 ms, p50 64.1, p95 80.1, max 100.4
Camera 0 (dshow): failed reads 0; window not shown
Result: OK
exit=0
```

MSMF again, with repeat counting:

```text
$ .venv\Scripts\python check_env.py --no-window --seconds 10
INFO: [environment.cc:36] Creating LiteRT environment with options
INFO: [accelerator_registry.cc:54] RegisterAccelerator: ptr=0000022C670BB180, name=CpuAccelerator
INFO: [cpu_registry.cc:75] XNNPACK CPU accelerator registered.
INFO: [compiled_model.cc:1292] Flatbuffer model initialized directly from incoming litert model.
INFO: Created TensorFlow Lite XNNPACK delegate for CPU.
INFO: [environment.cc:36] Creating LiteRT environment with options
INFO: [accelerator_registry.cc:54] RegisterAccelerator: ptr=0000022C672B82E0, name=CpuAccelerator
INFO: [cpu_registry.cc:75] XNNPACK CPU accelerator registered.
INFO: [compiled_model.cc:1292] Flatbuffer model initialized directly from incoming litert model.
INFO: [accelerator_registry.cc:43] DestroyAccelerator: ptr=0000022C670BB180, name=CpuAccelerator
INFO: [accelerator_registry.cc:43] DestroyAccelerator: ptr=0000022C672B82E0, name=CpuAccelerator
Python 3.12.10 (D:\Repositories\badsworm-workspace\projects\tenmark\tracker\.venv\Scripts\python.exe)
Platform Windows-11-10.0.26300-SP0 AMD64
mediapipe 1.5.0
opencv-contrib-python 4.10.0.84
numpy 1.26.4
cv2.__version__ 4.10.0
Model: D:\Repositories\badsworm-workspace\projects\tenmark\tracker\models\hand_landmarker.task
Model: SHA-256 verified (fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1)
Model: loaded and ran once in 302 ms; hands in a black frame: 0
Camera 0 (auto): backend MSMF; opened in 11179 ms
Camera 0 (auto): first frame 1231 ms after opening
Camera 0 (auto): frame 640x480; reported 640x480 at 30.0 fps, FOURCC 22
Camera 0 (auto): measured 30.05 fps over 303 frames in 10.05 s; interval mean 33.3 ms, p50 9.2, p95 73.8, max 83.6
Camera 0 (auto): repeated frames (identical to the previous one) 158 of 303
Camera 0 (auto): distinct frames 14.33 fps; interval mean 69.8 ms, p50 65.2, p95 81.6, max 83.7
Camera 0 (auto): failed reads 0; window not shown
Result: OK
exit=0
```

Reading: in the room's light at about 01:00, the camera delivers about 14
distinct frames per second (about 70 ms apart) through both backends. MSMF
reports 30 fps and fills the gaps with repeated frames; DirectShow delivers
only distinct frames and opens in about 1.3 s instead of 11 s. Whether brighter
light raises the rate is not tested yet. The capture does not depend on the
MediaPipe version; section 4 repeats the DirectShow run on 0.10.21.

## 2. Finding: MediaPipe 1.5.0 sends usage data to Google

- `mediapipe-1.5.0.dist-info/licenses/NOTICE` begins with "MediaPipe Tasks
  Privacy Notice", last modified June 5, 2026: input data is processed on the
  device, and "MediaPipe Tasks APIs send metrics about the performance and
  utilization of the APIs in your app to Google".
- `mediapipe/tasks/c/libmediapipe.dll` contains `ClearcutLoggingClient`,
  `PortableClearcutUploader` and the URL `https://play.googleapis.com/log`.
  The Python layer passes it `certifi.where()` as `ca_bundle_path`, with the
  host system and Python version (`tasks/python/core/base_options.py`). The DLL
  exports no switch to disable it; the only logging exports are
  `MpSetLoggingCallback` and `MpRemoveLoggingCallback`.
- The public source at `v1.5.0` builds a `TasksDummyLogger`
  (`mediapipe/tasks/cc/core/logging/factory/logging_factory.cc`). The PyPI
  binary is built with a Google-internal client
  (`third_party/mediapipe/tasks/cc/core/logging/google_internal/clearcut_logging_client.cc`).
  Its interface, `tasks_logger.h`, logs task name, running mode, host
  environment, system and version, input counts, dropped frames, latencies and
  session start and end. No image field appears in it. The traffic itself is
  encrypted, so its content was not observed.
- Network check: the model alone, run on black frames for 25 s with no camera,
  opened a connection to `172.217.115.4:443`, one of the addresses
  `play.googleapis.com` resolves to:

```text
probe pids: 34176, 49180, 22232; exited: True
connections seen (first time):
  01:15:42.593  0.0.0.0:0 Bound
  01:15:42.596  172.217.115.4:443 Established
play.googleapis.com resolves to:
  2001:4860:4843:400::
  2001:4860:4845:400::
  2001:4860:4842:400::
  2001:4860:4846:400::
  2001:4860:4844:400::
  2001:4860:4840:400::
  2001:4860:4841:400::
  2001:4860:4847:400::
  172.217.115.4
  172.217.117.4
  172.217.114.4
  172.217.116.4
  172.217.119.4
  172.217.113.4
  172.217.118.4
  172.217.112.4
```

- Earlier wheels, downloaded to a scratch folder and not installed:

```text
$ python -I scan_wheels.py wheels_inspect
mediapipe-0.10.21-cp312-cp312-win_amd64.whl | privacy notice in NOTICE: False
    mediapipe/python/_framework_bindings.cp312-win_amd64.pyd: ClearcutLoggingClient=0 play.googleapis.com/log=0
    mediapipe/python/opencv_world3410.dll: ClearcutLoggingClient=0 play.googleapis.com/log=0
    mediapipe/tasks/cc/metadata/python/_pywrap_metadata_version.cp312-win_amd64.pyd: ClearcutLoggingClient=0 play.googleapis.com/log=0
    mediapipe/tasks/python/metadata/flatbuffers_lib/_pywrap_flatbuffers.cp312-win_amd64.pyd: ClearcutLoggingClient=0 play.googleapis.com/log=0
mediapipe-0.10.35-py3-none-win_amd64.whl | privacy notice in NOTICE: False
    mediapipe/tasks/c/libmediapipe.dll: ClearcutLoggingClient=3 play.googleapis.com/log=1
mediapipe-1.0.0-py3-none-win_amd64.whl | privacy notice in NOTICE: True
    mediapipe/tasks/c/libmediapipe.dll: ClearcutLoggingClient=3 play.googleapis.com/log=1
mediapipe-1.4.0-py3-none-win_amd64.whl | privacy notice in NOTICE: True
    mediapipe/tasks/c/libmediapipe.dll: ClearcutLoggingClient=3 play.googleapis.com/log=1
    mediapipe/tasks/c/dxcompiler.dll: ClearcutLoggingClient=0 play.googleapis.com/log=0
mediapipe-1.5.0-py3-none-win_amd64.whl | privacy notice in NOTICE: True
    mediapipe/tasks/c/dxcompiler.dll: ClearcutLoggingClient=0 play.googleapis.com/log=0
    mediapipe/tasks/c/libmediapipe.dll: ClearcutLoggingClient=3 play.googleapis.com/log=1
```

  0.10.21 (2025-02-06) is the last release with Windows wheels before the move
  to the C API, and the only one checked without the client. Its Python 3.12
  lock at tag `v0.10.21` has 26 packages, about 228 MB of wheels, including
  jax, jaxlib, scipy, protobuf 4 and sentencepiece.


## 3. Owner decision

On 2026-12-26 the owner chose option 1 of four: use MediaPipe 0.10.21, the
last Windows release without the logger, and reinstall the environment from
its lock. The other options were blocking 1.5.0 in the `hosts` file or the
firewall, blocking it inside the process with an empty certificate bundle, and
accepting the usage data.

## 4. Second install: MediaPipe 0.10.21

`requirements.txt` now pins MediaPipe's own lock for Python 3.12 at tag
`v0.10.21` (commit `cad7f3ab99ebf175947e40c5252c642612aae927`), with wheel
hashes from PyPI. The 1.5.0 environment was deleted first.

```text
$ py -3.12 -m venv .venv
exit=0
$ git check-ignore -v .venv/pyvenv.cfg
.gitignore:18:.venv*/	.venv/pyvenv.cfg
$ .venv\Scripts\python -m pip install --require-hashes --only-binary=:all: --no-cache-dir -r requirements.txt
Collecting mediapipe==0.10.21 (from -r requirements.txt (line 18))
  Downloading mediapipe-0.10.21-cp312-cp312-win_amd64.whl (51.0 MB)
     --------------------------------------- 51.0/51.0 MB 53.2 MB/s eta 0:00:00
Collecting absl-py==2.1.0 (from -r requirements.txt (line 20))
  Downloading absl_py-2.1.0-py3-none-any.whl (133 kB)
Collecting attrs==24.2.0 (from -r requirements.txt (line 22))
  Downloading attrs-24.2.0-py3-none-any.whl (63 kB)
Collecting cffi==1.17.1 (from -r requirements.txt (line 24))
  Downloading cffi-1.17.1-cp312-cp312-win_amd64.whl (181 kB)
Collecting contourpy==1.3.0 (from -r requirements.txt (line 26))
  Downloading contourpy-1.3.0-cp312-cp312-win_amd64.whl (218 kB)
Collecting cycler==0.12.1 (from -r requirements.txt (line 28))
  Downloading cycler-0.12.1-py3-none-any.whl (8.3 kB)
Collecting flatbuffers==24.3.25 (from -r requirements.txt (line 30))
  Downloading flatbuffers-24.3.25-py2.py3-none-any.whl (26 kB)
Collecting fonttools==4.54.1 (from -r requirements.txt (line 32))
  Downloading fonttools-4.54.1-cp312-cp312-win_amd64.whl (2.2 MB)
     ---------------------------------------- 2.2/2.2 MB 8.3 MB/s eta 0:00:00
Collecting jax==0.4.30 (from -r requirements.txt (line 35))
  Downloading jax-0.4.30-py3-none-any.whl (2.0 MB)
     ---------------------------------------- 2.0/2.0 MB 116.5 MB/s eta 0:00:00
Collecting jaxlib==0.4.30 (from -r requirements.txt (line 37))
  Downloading jaxlib-0.4.30-cp312-cp312-win_amd64.whl (52.0 MB)
     ---------------------------------------- 52.0/52.0 MB 6.5 MB/s eta 0:00:00
Collecting kiwisolver==1.4.7 (from -r requirements.txt (line 39))
  Downloading kiwisolver-1.4.7-cp312-cp312-win_amd64.whl (55 kB)
Collecting matplotlib==3.9.2 (from -r requirements.txt (line 41))
  Downloading matplotlib-3.9.2-cp312-cp312-win_amd64.whl (7.8 MB)
     ---------------------------------------- 7.8/7.8 MB 122.1 MB/s eta 0:00:00
Collecting ml-dtypes==0.5.0 (from -r requirements.txt (line 43))
  Downloading ml_dtypes-0.5.0-cp312-cp312-win_amd64.whl (213 kB)
Collecting numpy==1.26.4 (from -r requirements.txt (line 45))
  Downloading numpy-1.26.4-cp312-cp312-win_amd64.whl (15.5 MB)
     -------------------------------------- 15.5/15.5 MB 122.0 MB/s eta 0:00:00
Collecting opencv-contrib-python==4.10.0.84 (from -r requirements.txt (line 47))
  Downloading opencv_contrib_python-4.10.0.84-cp37-abi3-win_amd64.whl (45.5 MB)
     --------------------------------------- 45.5/45.5 MB 54.7 MB/s eta 0:00:00
Collecting opt-einsum==3.4.0 (from -r requirements.txt (line 49))
  Downloading opt_einsum-3.4.0-py3-none-any.whl (71 kB)
Collecting packaging==24.1 (from -r requirements.txt (line 51))
  Downloading packaging-24.1-py3-none-any.whl (53 kB)
Collecting pillow==10.4.0 (from -r requirements.txt (line 53))
  Downloading pillow-10.4.0-cp312-cp312-win_amd64.whl (2.6 MB)
     ---------------------------------------- 2.6/2.6 MB 143.3 MB/s eta 0:00:00
Collecting protobuf==4.25.5 (from -r requirements.txt (line 55))
  Downloading protobuf-4.25.5-cp310-abi3-win_amd64.whl (413 kB)
Collecting pycparser==2.22 (from -r requirements.txt (line 58))
  Downloading pycparser-2.22-py3-none-any.whl (117 kB)
Collecting pyparsing==3.1.4 (from -r requirements.txt (line 60))
  Downloading pyparsing-3.1.4-py3-none-any.whl (104 kB)
Collecting python-dateutil==2.9.0.post0 (from -r requirements.txt (line 62))
  Downloading python_dateutil-2.9.0.post0-py2.py3-none-any.whl (229 kB)
Collecting scipy==1.13.1 (from -r requirements.txt (line 64))
  Downloading scipy-1.13.1-cp312-cp312-win_amd64.whl (45.9 MB)
     --------------------------------------- 45.9/45.9 MB 31.1 MB/s eta 0:00:00
Collecting sentencepiece==0.2.0 (from -r requirements.txt (line 66))
  Downloading sentencepiece-0.2.0-cp312-cp312-win_amd64.whl (991 kB)
     ---------------------------------------- 992.0/992.0 kB ? eta 0:00:00
Collecting six==1.16.0 (from -r requirements.txt (line 68))
  Downloading six-1.16.0-py2.py3-none-any.whl (11 kB)
Collecting sounddevice==0.5.0 (from -r requirements.txt (line 70))
  Downloading sounddevice-0.5.0-py3-none-win_amd64.whl (189 kB)
Installing collected packages: sentencepiece, flatbuffers, six, pyparsing, pycparser, protobuf, pillow, packaging, opt-einsum, numpy, kiwisolver, fonttools, cycler, attrs, absl-py, scipy, python-dateutil, opencv-contrib-python, ml-dtypes, contourpy, cffi, sounddevice, matplotlib, jaxlib, jax, mediapipe
Successfully installed absl-py-2.1.0 attrs-24.2.0 cffi-1.17.1 contourpy-1.3.0 cycler-0.12.1 flatbuffers-24.3.25 fonttools-4.54.1 jax-0.4.30 jaxlib-0.4.30 kiwisolver-1.4.7 matplotlib-3.9.2 mediapipe-0.10.21 ml-dtypes-0.5.0 numpy-1.26.4 opencv-contrib-python-4.10.0.84 opt-einsum-3.4.0 packaging-24.1 pillow-10.4.0 protobuf-4.25.5 pycparser-2.22 pyparsing-3.1.4 python-dateutil-2.9.0.post0 scipy-1.13.1 sentencepiece-0.2.0 six-1.16.0 sounddevice-0.5.0
exit=0
$ .venv\Scripts\python -m pip check
No broken requirements found.
exit=0
$ .venv\Scripts\python -m pip list
Package               Version
--------------------- -----------
absl-py               2.1.0
attrs                 24.2.0
cffi                  1.17.1
contourpy             1.3.0
cycler                0.12.1
flatbuffers           24.3.25
fonttools             4.54.1
jax                   0.4.30
jaxlib                0.4.30
kiwisolver            1.4.7
matplotlib            3.9.2
mediapipe             0.10.21
ml_dtypes             0.5.0
numpy                 1.26.4
opencv-contrib-python 4.10.0.84
opt_einsum            3.4.0
packaging             24.1
pillow                10.4.0
pip                   25.0.1
protobuf              4.25.5
pycparser             2.22
pyparsing             3.1.4
python-dateutil       2.9.0.post0
scipy                 1.13.1
sentencepiece         0.2.0
six                   1.16.0
sounddevice           0.5.0
```

The adapter was still written for 1.5.0, so the tests failed on import before
any MediaPipe task ran:

```text
$ .venv\Scripts\python -m unittest discover -s tests -t .   (adapter still written for 1.5.0)
EE.........
======================================================================
ERROR: tests.test_check_env (unittest.loader._FailedTest.tests.test_check_env)
----------------------------------------------------------------------
ImportError: Failed to import test module: tests.test_check_env
Traceback (most recent call last):
  File "C:\Users\Utente\AppData\Local\Programs\Python\Python312\Lib\unittest\loader.py", line 396, in _find_test_path
    module = self._get_module_from_name(name)
             ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "C:\Users\Utente\AppData\Local\Programs\Python\Python312\Lib\unittest\loader.py", line 339, in _get_module_from_name
    __import__(name)
  File "D:\Repositories\badsworm-workspace\projects\tenmark\tracker\tests\test_check_env.py", line 7, in <module>
    import check_env
  File "D:\Repositories\badsworm-workspace\projects\tenmark\tracker\check_env.py", line 24, in <module>
    from tenmark_tracker.hand_tracker import HandTracker
  File "D:\Repositories\badsworm-workspace\projects\tenmark\tracker\tenmark_tracker\hand_tracker.py", line 15, in <module>
    from mediapipe.tasks.python.vision.core.image import Image, ImageFormat
ModuleNotFoundError: No module named 'mediapipe.tasks.python.vision.core.image'


======================================================================
ERROR: tests.test_hand_tracker (unittest.loader._FailedTest.tests.test_hand_tracker)
----------------------------------------------------------------------
ImportError: Failed to import test module: tests.test_hand_tracker
Traceback (most recent call last):
  File "C:\Users\Utente\AppData\Local\Programs\Python\Python312\Lib\unittest\loader.py", line 396, in _find_test_path
    module = self._get_module_from_name(name)
             ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "C:\Users\Utente\AppData\Local\Programs\Python\Python312\Lib\unittest\loader.py", line 339, in _get_module_from_name
    __import__(name)
  File "D:\Repositories\badsworm-workspace\projects\tenmark\tracker\tests\test_hand_tracker.py", line 9, in <module>
    from tenmark_tracker.hand_tracker import HandTracker
  File "D:\Repositories\badsworm-workspace\projects\tenmark\tracker\tenmark_tracker\hand_tracker.py", line 15, in <module>
    from mediapipe.tasks.python.vision.core.image import Image, ImageFormat
ModuleNotFoundError: No module named 'mediapipe.tasks.python.vision.core.image'


----------------------------------------------------------------------
Ran 11 tests in 0.251s

FAILED (errors=2)
exit=1
```

After changing one import in `hand_tracker.py`, the first MediaPipe run was the
network check: the model on black frames for 25 s, no camera. The watcher polls
the process's TCP connections every 200 ms, so a connection shorter than that
could be missed; the same watcher caught 1.5.0 at once. The list of
`play.googleapis.com` addresses is left out of this copy.

```text
probe pids: 41344, 6488, 51304; exited: True
connections seen (first time):
play.googleapis.com resolves to:
probe ran for 30,7 s; exit code 
probe stdout: probe done 513 frames

probe stderr lines not starting with INFO/WARNING:
```

No connection was opened. Tests:

```text
$ .venv\Scripts\python -m unittest discover -s tests -t . -v
test_reports_failure_for_a_camera_index_that_does_not_exist (tests.test_check_env.CheckCameraTest.test_reports_failure_for_a_camera_index_that_does_not_exist) ... ok
test_an_identical_frame_is_a_repeat (tests.test_check_env.IsRepeatTest.test_an_identical_frame_is_a_repeat) ... ok
test_one_changed_pixel_is_a_new_frame (tests.test_check_env.IsRepeatTest.test_one_changed_pixel_is_a_new_frame) ... ok
test_the_first_frame_is_never_a_repeat (tests.test_check_env.IsRepeatTest.test_the_first_frame_is_never_a_repeat) ... ok
test_loads_the_model_and_finds_no_hands_in_a_black_frame (tests.test_hand_tracker.HandTrackerTest.test_loads_the_model_and_finds_no_hands_in_a_black_frame) ... INFO: Created TensorFlow Lite XNNPACK delegate for CPU.
WARNING: All log messages before absl::InitializeLog() is called are written to STDERR
W0000 00:00:1798267062.427191   49384 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798267062.446462   20312 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798267062.464438   51660 landmark_projection_calculator.cc:186] Using NORM_RECT without IMAGE_DIMENSIONS is only supported for the square ROI. Provide IMAGE_DIMENSIONS or use PROJECTION_MATRIX.
ok
test_refuses_a_missing_model (tests.test_hand_tracker.HandTrackerTest.test_refuses_a_missing_model) ... ok
test_discards_a_download_whose_hash_differs (tests.test_model_file.DownloadModelTest.test_discards_a_download_whose_hash_differs) ... ok
test_keeps_a_download_whose_hash_matches (tests.test_model_file.DownloadModelTest.test_keeps_a_download_whose_hash_matches) ... ok
test_accepts_the_pinned_model (tests.test_model_file.VerifyModelTest.test_accepts_the_pinned_model) ... ok
test_missing_file_names_the_path_and_the_fix (tests.test_model_file.VerifyModelTest.test_missing_file_names_the_path_and_the_fix) ... ok
test_rejects_a_file_with_the_right_size_and_other_content (tests.test_model_file.VerifyModelTest.test_rejects_a_file_with_the_right_size_and_other_content) ... ok
test_rejects_a_file_with_the_wrong_size (tests.test_model_file.VerifyModelTest.test_rejects_a_file_with_the_wrong_size) ... ok
test_needs_two_frames (tests.test_timing.SummarizeIntervalsTest.test_needs_two_frames) ... ok
test_one_long_gap_shows_in_max_and_lowers_fps (tests.test_timing.SummarizeIntervalsTest.test_one_long_gap_shows_in_max_and_lowers_fps) ... ok
test_steady_30_fps (tests.test_timing.SummarizeIntervalsTest.test_steady_30_fps) ... ok

----------------------------------------------------------------------
Ran 15 tests in 0.236s

OK
Camera 9 (dshow): FAILED to open
exit=0
```

A review of `check_env.py` then found that the capture loop would never stop
if the camera failed every read after the first frame. A test with a fake
camera reproduced it (`RuntimeError: check_camera kept reading past its time
limit`); after the fix, the full suite:

```text
$ .venv\Scripts\python -m unittest discover -s tests -t . -v
test_reports_failure_for_a_camera_index_that_does_not_exist (tests.test_check_env.CheckCameraTest.test_reports_failure_for_a_camera_index_that_does_not_exist) ... ok
test_stops_at_the_time_limit_when_reads_fail_after_the_first_frame (tests.test_check_env.CheckCameraTimeLimitTest.test_stops_at_the_time_limit_when_reads_fail_after_the_first_frame) ... ok
test_an_identical_frame_is_a_repeat (tests.test_check_env.IsRepeatTest.test_an_identical_frame_is_a_repeat) ... ok
test_one_changed_pixel_is_a_new_frame (tests.test_check_env.IsRepeatTest.test_one_changed_pixel_is_a_new_frame) ... ok
test_the_first_frame_is_never_a_repeat (tests.test_check_env.IsRepeatTest.test_the_first_frame_is_never_a_repeat) ... ok
test_loads_the_model_and_finds_no_hands_in_a_black_frame (tests.test_hand_tracker.HandTrackerTest.test_loads_the_model_and_finds_no_hands_in_a_black_frame) ... INFO: Created TensorFlow Lite XNNPACK delegate for CPU.
WARNING: All log messages before absl::InitializeLog() is called are written to STDERR
W0000 00:00:1798267800.911921   42000 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798267800.939499   34924 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798267800.962728   48396 landmark_projection_calculator.cc:186] Using NORM_RECT without IMAGE_DIMENSIONS is only supported for the square ROI. Provide IMAGE_DIMENSIONS or use PROJECTION_MATRIX.
ok
test_refuses_a_missing_model (tests.test_hand_tracker.HandTrackerTest.test_refuses_a_missing_model) ... ok
test_discards_a_download_whose_hash_differs (tests.test_model_file.DownloadModelTest.test_discards_a_download_whose_hash_differs) ... ok
test_keeps_a_download_whose_hash_matches (tests.test_model_file.DownloadModelTest.test_keeps_a_download_whose_hash_matches) ... ok
test_accepts_the_pinned_model (tests.test_model_file.VerifyModelTest.test_accepts_the_pinned_model) ... ok
test_missing_file_names_the_path_and_the_fix (tests.test_model_file.VerifyModelTest.test_missing_file_names_the_path_and_the_fix) ... ok
test_rejects_a_file_with_the_right_size_and_other_content (tests.test_model_file.VerifyModelTest.test_rejects_a_file_with_the_right_size_and_other_content) ... ok
test_rejects_a_file_with_the_wrong_size (tests.test_model_file.VerifyModelTest.test_rejects_a_file_with_the_wrong_size) ... ok
test_needs_two_frames (tests.test_timing.SummarizeIntervalsTest.test_needs_two_frames) ... ok
test_one_long_gap_shows_in_max_and_lowers_fps (tests.test_timing.SummarizeIntervalsTest.test_one_long_gap_shows_in_max_and_lowers_fps) ... ok
test_steady_30_fps (tests.test_timing.SummarizeIntervalsTest.test_steady_30_fps) ... ok

----------------------------------------------------------------------
Ran 16 tests in 0.581s

OK
Camera 9 (dshow): FAILED to open
Camera 0 (dshow): backend FAKE; opened in 0 ms
Camera 0 (dshow): first frame 0 ms after opening
Camera 0 (dshow): frame 4x4; reported 0x0 at 0.0 fps, FOURCC 0
Camera 0 (dshow): FAILED: only one frame received
exit=0
```

One-off check that the adapter reads a real hand, on MediaPipe's public test
images `thumb_up.jpg` and `pointing_up.jpg` from
`https://storage.googleapis.com/mediapipe-assets/`. They were kept in a scratch
folder, not in the repository. Log lines were filtered from this output.

```text
$ .venv\Scripts\python <scratch>\hand_sample_check.py <scratch>\hand_sample
thumb_up.jpg: 382x406, hands 1
  handedness Right score 0.984; landmarks (21, 3), world (21, 3)
  highest landmark 4 (THUMB_TIP); expected 4 -> as expected
  wrist to middle fingertip in world landmarks: 7.8 cm
pointing_up.jpg: 358x376, hands 1
  handedness Right score 0.995; landmarks (21, 3), world (21, 3)
  highest landmark 8 (INDEX_FINGER_TIP); expected 8 -> as expected
  wrist to middle fingertip in world landmarks: 8.3 cm
exit=0
```

Webcam without a window, on the final versions and the new default backend
(DirectShow):

```text
$ .venv\Scripts\python check_env.py --no-window --seconds 10
INFO: Created TensorFlow Lite XNNPACK delegate for CPU.
WARNING: All log messages before absl::InitializeLog() is called are written to STDERR
W0000 00:00:1798267131.983661   51744 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798267132.002774   51744 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798267132.020851   25888 landmark_projection_calculator.cc:186] Using NORM_RECT without IMAGE_DIMENSIONS is only supported for the square ROI. Provide IMAGE_DIMENSIONS or use PROJECTION_MATRIX.
Python 3.12.10 (D:\Repositories\badsworm-workspace\projects\tenmark\tracker\.venv\Scripts\python.exe)
Platform Windows-11-10.0.26300-SP0 AMD64
mediapipe 0.10.21
opencv-contrib-python 4.10.0.84
numpy 1.26.4
cv2.__version__ 4.10.0
Model: D:\Repositories\badsworm-workspace\projects\tenmark\tracker\models\hand_landmarker.task
Model: SHA-256 verified (fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1)
Model: loaded and ran once in 88 ms; hands in a black frame: 0
Camera 0 (dshow): backend DSHOW; opened in 1135 ms
Camera 0 (dshow): first frame 582 ms after opening
Camera 0 (dshow): frame 640x480; reported 640x480 at 0.0 fps, FOURCC YUY2
Camera 0 (dshow): measured 14.23 fps over 144 frames in 10.05 s; interval mean 70.3 ms, p50 64.3, p95 80.3, max 80.8
Camera 0 (dshow): repeated frames (identical to the previous one) 0 of 144
Camera 0 (dshow): distinct frames 14.23 fps; interval mean 70.3 ms, p50 64.3, p95 80.3, max 80.8
Camera 0 (dshow): failed reads 0; window not shown
Result: OK
exit=0
```

## 5. Workspace checks

Run from the repository root after the last change to the **M0 plan** tab and
the card. The `console.error` lines come from the preview test's deliberate
failed-module recovery check.

```text
$ node scripts/check-template.mjs
Template passed: 2 personal cards, no samples, 0 images, 0 videos, 20 shared skills, empty connections and account placeholders.
exit=0
```

```text
$ npm run test:preview

> mr-mak-workspace@0.6.6 test:preview
> node scripts/check-preview-ui.mjs

07:48:24 [vite] (client) [console.error] TypeError: Failed to fetch dynamically imported module: http://127.0.0.1:49573/src/components/ReportViewer.tsx

The above error occurred in one of your React components.

React will try to recreate this component tree from scratch using the error boundary you provided, ReportBoundary.

07:48:24 [vite] (client) [console.error] TypeError: Failed to fetch dynamically imported module: http://127.0.0.1:49573/src/components/ReportViewer.tsx

The above error occurred in one of your React components.

React will try to recreate this component tree from scratch using the error boundary you provided, ReportBoundary.

Browser preview passed: 2 Workspace cards plus one fixture, 7 steps and failed-module recovery.
exit=0
```

The preview test opens every tab at one width. The changed tabs (**Research**
and **M0 plan**) were also opened at 1280, 768 and 390 px in the same headless
browser, from a scratch script: no horizontal scroll of the page at any width,
and the new status table fits at 390 px with the menu hidden. At 390 px with
the menu open, the Workspace sidebar leaves about 90 px for any tab's content;
that is the app's layout, not this change. The status table's headings were
shortened after the 390 px view broke words inside them.

## 6. Live check with the window (owner, 2026-12-26)

The owner ran the check with the preview window from this session's prompt
(`!` prefix), seated in the gaming setup:

```text
$ D:/Repositories/badsworm-workspace/projects/tenmark/tracker/.venv/Scripts/python.exe D:/Repositories/badsworm-workspace/projects/tenmark/tracker/check_env.py --seconds 30
INFO: Created TensorFlow Lite XNNPACK delegate for CPU.
WARNING: All log messages before absl::InitializeLog() is called are written to STDERR
W0000 00:00:1798268294.222245   49816 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798268294.249126   49816 inference_feedback_manager.cc:114] Feedback manager requires a model with a single signature inference. Disabling support for feedback tensors.
W0000 00:00:1798268294.272077   22060 landmark_projection_calculator.cc:186] Using NORM_RECT without IMAGE_DIMENSIONS is only supported for the square ROI. Provide IMAGE_DIMENSIONS or use PROJECTION_MATRIX.
Python 3.12.10 (D:\Repositories\badsworm-workspace\projects\tenmark\tracker\.venv\Scripts\python.exe)
Platform Windows-11-10.0.26300-SP0 AMD64
mediapipe 0.10.21
opencv-contrib-python 4.10.0.84
numpy 1.26.4
cv2.__version__ 4.10.0
Model: D:\Repositories\badsworm-workspace\projects\tenmark\tracker\models\hand_landmarker.task
Model: SHA-256 verified (fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1)
Model: loaded and ran once in 117 ms; hands in a black frame: 0
Camera 0 (dshow): backend DSHOW; opened in 1018 ms
Camera 0 (dshow): first frame 598 ms after opening
Camera 0 (dshow): frame 640x480; reported 640x480 at 0.0 fps, FOURCC YUY2
Camera 0 (dshow): measured 14.24 fps over 429 frames in 30.05 s; interval mean 70.2 ms, p50 64.3, p95 80.2, max 112.3
Camera 0 (dshow): repeated frames (identical to the previous one) 0 of 429
Camera 0 (dshow): distinct frames 14.24 fps; interval mean 70.2 ms, p50 64.3, p95 80.2, max 112.3
Camera 0 (dshow): failed reads 0; window shown
Result: OK
```

The window ran for the full 30 s and was not closed early. The frame rate
matches the headless runs (14.2 fps). What the owner saw in the window is
recorded below from the owner's own words.

- **Owner's observation (2026-12-26):** the image was mirrored and moved like
  a mirror, with the green frame-rate label at the top left. The light was the
  owner's usual light for playing.
- **Acceptance of stage 0:** given by the owner on 2026-12-26.

The 14 fps measured at night is therefore also the rate in the owner's usual
playing light.
