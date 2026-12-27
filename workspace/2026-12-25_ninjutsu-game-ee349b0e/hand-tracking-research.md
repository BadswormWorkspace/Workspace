# Casting spells with hand signs: research

**Question:** how do we build a game that films the player with a webcam, tracks
both hands and every finger, and casts spells from combinations of hand signs,
using Claude?

**Researched:** 2026-12-25. Sources are linked next to each claim and listed at
the end. Numbers quoted from a source keep that source's device and setup.

## Short answer

1. **Everything that sees the camera runs locally.** Webcam → hand tracker
   (MediaPipe Hand Landmarker, 21 points per hand) → sign classifier → combo
   buffer → spell. The published tracker latency is 12–17 ms per frame on a
   phone; no cloud model can answer within a 33 ms camera frame.
2. **Claude belongs around the loop, not inside it.** It writes and tests the
   recognition code with you (Claude Code), drafts the spell catalogue as
   validated data, and can power slow features between fights: a coach, or
   techniques the player invents. Runtime calls need a server you control,
   because an API key cannot ship inside a game.
3. **The main technical risk is two-hand seals with interlocked fingers.**
   Per-hand landmark models lose fingers when hands overlap. The working seal
   recognizers I found look at the whole image with an object detector. Choose
   signs the tracker can actually see.
4. **The main engine constraint: Godot 4.8 cannot open a webcam on Windows.**
   Its camera server supports Linux, Android, macOS and iOS only, and the Godot
   MediaPipe plugin lists no Windows build. Prototype in the browser, or feed
   Godot from a small tracking process.
5. **Next step:** a browser spike that records landmark data, tests a handful of
   candidate signs and casts a few combos. Choose the engine after it.

| Finding | Confidence | Why |
|---|---|---|
| Tracker API, outputs, options, phone latency | High | Official MediaPipe documentation |
| Godot 4.8 has no Windows camera feed | High | Official Godot 4.8 class reference |
| Interlocked fingers break landmark tracking | Medium | Research papers; no MediaPipe-specific benchmark found |
| Engine routes for Godot | Medium | One published Python→Godot pipeline; Godot web route not demonstrated |
| LLM response time for runtime spell generation | Low–medium | One 2025 paper with older, non-Claude-5 models |

## 1. Pipeline

| Stage | What it does | Suggested tool |
|---|---|---|
| Capture | Reads webcam frames | Browser `getUserMedia`, or OpenCV in a separate process |
| Tracking | 21 landmarks per hand, handedness | MediaPipe Hand Landmarker, `numHands: 2` |
| Smoothing | Removes jitter without adding much lag | One Euro filter per coordinate |
| Features | Pose independent of position, size and rotation | Wrist-relative, palm-scaled landmarks, finger angles, fingertip distances |
| Sign classification | Frame → sign label + confidence | Rules, a small landmark classifier, or an image detector (section 3) |
| Confirmation | Turns noisy frames into one sign event | Hold for N frames, confidence hysteresis |
| Combos | Sign events → spell | Prefix tree with a timeout (section 4) |
| Feedback | Shows each recognized sign and the spells still possible | Icon, sound, partial combo display |

### Hand Landmarker facts

From the [official guide](https://developers.google.com/edge/mediapipe/solutions/vision/hand_landmarker)
and the [web guide](https://developers.google.com/edge/mediapipe/solutions/vision/hand_landmarker/web_js):

- **Output per hand:** 21 landmarks with `x`, `y` normalized to the image and
  `z` relative to the wrist; 21 world landmarks in metres around the hand's
  centre; handedness `Left`/`Right` with a score.
- **Handedness and mirroring:** labels describe the subject's hands. A
  mirrored image inverts them, so mirror only the preview you display.
- **Options:** `numHands` defaults to **1** (set 2); detection, presence and
  tracking confidence default to 0.5. The web supports `IMAGE` and `VIDEO`
  modes, not `LIVE_STREAM`.
- **Speed:** in video mode the task reuses the previous frame's hand box and
  skips palm detection while tracking holds. `detect()` calls block the
  thread, so the guide suggests a web worker.
- **Published latency:** 17.12 ms CPU / 12.27 ms GPU (full model, Pixel 6). No
  desktop browser figure is published; measure on the target PC.
- **Training data:** about 30K real images plus rendered synthetic hands.
- **Package:** `@mediapipe/tasks-vision` 1.5.0, Apache-2.0
  ([npm registry](https://registry.npmjs.org/@mediapipe/tasks-vision/latest),
  read on 2026-12-25).

### Gesture Recognizer

The [Gesture Recognizer](https://developers.google.com/edge/mediapipe/solutions/vision/gesture_recognizer)
adds a per-hand classifier on top of the landmarks. Built-in labels: `None`,
`Closed_Fist`, `Open_Palm`, `Pointing_Up`, `Thumb_Down`, `Thumb_Up`, `Victory`,
`ILoveYou`. Pixel 6 latency: 16.76 ms CPU / 20.87 ms GPU.

Custom signs can be trained with
[Model Maker](https://developers.google.com/edge/mediapipe/solutions/customization/gesture_recognizer):
one folder of images per label, plus a required `none` folder. It extracts the
landmarks itself and uses an 80/10/10 split, learning rate 0.001 and 10 epochs
by default. A custom label wins when both classifiers fire. Each hand is
classified alone, so a two-hand seal still needs its own logic.

## 2. Which signs the tracker can read

Interlocked fingers are the weak point.

- [Two Hands Are Better Than One (2024)](https://arxiv.org/html/2404.05414v1)
  finds that per-hand models estimate poorly when the hands interact, "especially
  in subtle cases such as interlocking fingers".
- A [metamorphic robustness study](https://arxiv.org/pdf/2303.04566) found that
  MediaPipe Hands' recall dropped by about half under heavy synthetic
  occlusion, and that covering the thumb hurt most.
- The [MediaPipe Hands paper](https://ar5iv.labs.arxiv.org/html/2006.10214)
  covers overlapping palms, such as a handshake, at detection level only. It
  makes no claim about accurate fingers when they cross.

**Design rule:** add a sign to the game only after it passes a tracking test.
Record it in the target room, replay it, and check that both hands keep
plausible landmarks for the whole hold. Signs that tend to pass:

- single-hand poses with distinct finger states (fist, open palm, two fingers,
  pinch);
- two hands side by side, or one hand touching the other's palm or wrist,
  rather than fingers woven together;
- the hand turned so most fingertips face the camera.

For classic interlocked seals, use an image detector instead (approach C in
section 3).

## 3. Three ways to classify a sign

| Approach | Good for | Cost | Evidence |
|---|---|---|---|
| **A. Rules** on finger states (extended or curled, pinch distance, hand orientation) | A first prototype with clearly different single-hand poses | No training; tuning thresholds | Standard technique; MediaPipe's built-in gestures are a model, not rules |
| **B. Landmark classifier** (k-nearest neighbours, small neural network, or Model Maker) | Many signs, two hands as one input (both hands' features ordered by handedness, plus their relative offset) | Record your own samples, including a `none` class | [ben-tiki/naruto-handseal-recognition](https://github.com/ben-tiki/naruto-handseal-recognition) uses MediaPipe and a Teachable Machine model in TensorFlow.js |
| **C. Image detector** on the whole frame | Interlocked two-hand seals | Large labelled image set; heavier model | [Kazuhito00/NARUTO-HandSignDetection](https://raw.githubusercontent.com/Kazuhito00/NARUTO-HandSignDetection/main/README_EN.md): YOLOX-Nano, 14 classes, 10,026 images, 416×416 input; [Lucas Fernando](https://www.hackster.io/news/lucas-fernando-builds-a-computer-vision-model-for-one-task-spotting-naruto-hand-signs-933eb0829d76): about 1,200 images, 100 webcam photos per seal |

Recommendation: start with A to learn the feel, move to B once you have
recordings, and keep C for interlocked seals that the game really needs.
Landmark data (about 126 numbers per frame for two hands) is small and easy to
record, replay and test. Video is not.

## 4. Combos

The Kazuhito00 demo shows a working baseline: it records detected signs in
order, clears the history **2.0 s** after the last sign, and compares the list
with a table of techniques. It also takes a minimum number of consecutive
detections and a 0.7 score threshold
([README](https://raw.githubusercontent.com/Kazuhito00/NARUTO-HandSignDetection/main/README_EN.md)).

Improvements for a game:

- **Confirmation with hysteresis:** start a sign above one confidence, end it
  below a lower one, and require a short hold. Insert a neutral `none` state
  between signs, so repeating the same sign counts twice.
- **Prefix tree instead of a flat list:** after each sign, show which spells are
  still possible. Cast on a complete unique match, or require a release
  gesture when one spell's sequence starts another. Fighting-game input
  buffers work the same way.
- **Forgiving timing:** a per-step window rather than one global timeout. Let a
  wrong sign cancel the combo visibly, not silently.
- **Optional drawn runes:** while the player pinches, trace the index fingertip,
  project it to 2D and classify the stroke with the
  [$Q recognizer](https://depts.washington.edu/acelab/proj/dollar/qdollar.html)
  (JavaScript and C#, New BSD licence; 142 times faster than $P). The
  $-family was designed for touch and pen
  ([MobileHCI 2018 paper](https://mintviz.usv.ro/publications/MobileHCI2018_1.pdf)),
  so test mid-air accuracy yourself.

## 5. Smoothing

The [One Euro filter](https://cristal.univ-lille.fr/~casiez/1euro) adapts its
cutoff to speed: heavy smoothing when the hand moves slowly, little lag when it
moves fast. Lower minimum cutoff means less jitter and more lag. It also
removes small intentional movements: a
[2026 MDPI study](https://www.mdpi.com/1424-8220/26/12/3730) measured strong
motion attenuation on MediaPipe hand paths. Smooth what you display. Give the
classifier lightly smoothed data and measure whether more helps.

## 6. Engine routes

The project's engine is Godot 4.8 on Windows. Its
[CameraServer](https://docs.godotengine.org/en/4.8/classes/class_cameraserver.html)
is "currently only implemented on Linux, Android, macOS, and iOS. On other
platforms no CameraFeeds will be available."

| Route | Works on Windows | Pros | Cons |
|---|---|---|---|
| **1. Browser game**: TypeScript, `@mediapipe/tasks-vision`, canvas, PixiJS or Three.js | Yes | Shortest iteration loop; no install; existing examples ([I-Wizard](https://devpost.com/software/i_wizard): both hands, 30+ fps; [Spirit Hands](https://graphific.itch.io/spirit-hands): tracking on device) | Not Godot; needs HTTPS or localhost for the camera |
| **2. Godot + tracking process**: Python with OpenCV and MediaPipe sends JSON over UDP; Godot reads it with `PacketPeerUDP` | Yes | Proven ([Trautweiler](https://d34kmbgkaszffl.cloudfront.net/blog/creating-real-time-hand-tracking-in-godot-using-python)); Godot code stays normal | Ship and supervise a second program |
| **3. Godot web export**: tracking in page JavaScript, data passed via `JavaScriptBridge` | Yes, in a browser | One engine, browser distribution | Compatibility renderer only, cross-origin isolation headers ([export docs](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_web.html)); I found no example that passes landmarks at frame rate |
| **4. GDMP plugin** ([j20001970/GDMP](https://github.com/j20001970/GDMP), MIT) | Not listed | MediaPipe inside Godot | [Releases](https://github.com/j20001970/GDMP/releases) list Android, iOS, Linux, macOS and Web; latest notes mention godot-cpp 4.4 |
| **5. Own GDExtension**: C++ capture plus a hand model | Yes, once built | Full control | Most work: camera, model runtime and build |

Recommendation: use route 1 for the recognition spike, with an
engine-independent data format (timestamped JSON landmark frames). Then use
route 2 for a desktop Godot game, or route 3 for a browser release. Recorded
frames make recognition testable without a camera: replay a file and assert
the spells cast.

## 7. Where Claude fits

| Role | When | How | Limits |
|---|---|---|---|
| **Development partner** (Claude Code) | Building | Writes the tracker adapter, recorder tool, feature extraction, classifier training script, debug overlay and replay tests; reads confusion matrices with you and proposes fixes | You judge the feel; the agent's tests are not a play test |
| **Content designer** (API or chat) | Before release | Drafts the spell catalogue as JSON against a schema (sequence, element, effect, cost, cooldown) with [structured outputs](https://platform.claude.com/docs/en/build-with-claude/structured-outputs). A person reviews it, code checks for prefix conflicts, and it is stored as game data | Balance still needs play tests |
| **Coach** (runtime, optional) | After a failed cast | Sends a text summary (recognized signs, confidences, timing), never video, for one line of advice; for speed use Claude Haiku 5.5 (`claude-haiku-5-5`) at low effort ([latency guide](https://platform.claude.com/docs/en/test-and-evaluate/strengthen-guardrails/reduce-latency)) | Needs a backend; cost per call |
| **Player-invented techniques** (runtime, optional) | Between fights | Player picks a new sequence and describes the effect; Claude returns a small effect language in JSON; the engine validates and balances it, and falls back to a harmless fizzle | Seconds, not milliseconds: [Latent Space (2025)](https://arxiv.org/html/2510.16952v1) reports 3.35 s and 12.2 s mean generation for two other models; measure your own prompts |

**Why Claude cannot recognize frames live:** one 640×480 frame costs
⌈640/28⌉ × ⌈480/28⌉ = 23 × 18 = 414 visual tokens
([vision docs](https://platform.claude.com/docs/en/build-with-claude/vision)).
At 30 fps that is 745,200 input tokens a minute. On Claude Haiku 5.5 at $0.10
per million input tokens, that comes to about $0.075 a minute. Money is not the
blocker. Every request is a network round trip plus model time, against a 33 ms
frame budget. It would also send the player's face and room off the machine.

**API key:** a key inside a shipped client can be extracted. Runtime Claude
features need a small server that holds the key, limits use per player and
forwards only text. If the game should work offline, keep Claude to
development and content.

## 8. Player experience

- **Arming:** start casting with a stance or a screen zone, so ordinary hand
  movement does not cast.
- **Feedback:** confirm each sign at once with an icon and sound, and show the
  combo so far.
- **Calibration:** check light, distance and framing; show the skeleton over a
  small mirrored preview.
- **Fatigue ("gorilla arm"):** keep hands low near the chest, keep casting
  bursts short and add rest phases. See
  [Consumed Endurance](https://www.lri.fr/~anab/teaching/evaluation/papers/consumed-endurance.pdf),
  [Gunslinger](https://www.lri.fr/~anab/teaching/evaluation/papers/gunslinger.pdf)
  and [Meta's hand gesture guidance](https://developers.meta.com/vr/design/hands-gesture-design/),
  which also notes that a smaller movement area tracks better.
- **Accessibility:** a keyboard or gamepad equivalent for every sign, mirrored
  sign sets for left-handed players, seated play.
- **Privacy:** frames stay on the device; say so on the camera prompt.
- **Performance:** tracking competes with rendering and physics
  ([Smashing Magazine](https://www.smashingmagazine.com/2022/10/motion-controls-browser)
  reports slowdowns with both). Run tracking in a worker and measure.

## 9. Names and licences

The working title refers to ninja hand seals. The twelve zodiac seals are a
tradition, but a franchise's technique names, seal sequences, characters and
look are not ours to reuse. Invent the techniques and their sequences. The
Kazuhito00 code and models are MIT-licensed; its dataset is private and
includes anime images, so check the model's suitability before any commercial
use.

## 10. Proposed first spike

Pass rules marked *(owner)* are for the owner to set.

- **Recorder:** saves timestamped two-hand landmark frames with handedness to
  JSON, plus a replay viewer.
- **Tracking test:** each candidate sign is recorded several times in the
  target room. A sign passes if both hands keep landmarks for the whole hold
  *(owner: allowed dropout)*.
- **Classifier:** trained on one set of recordings, tested on another, with a
  confusion matrix *(owner: minimum accuracy per sign)*.
- **Latency:** time from camera frame to confirmed sign, measured on the
  target PC.
- **Combos:** a few spells cast from replayed files in an automated test, and
  live by the owner.
- **Decision:** engine route (section 6) and whether Claude has a runtime role
  (section 7).

## Owner decisions

Decided on 2026-12-25, in the brainstorm that defined the game. The game is
Tenmark; its sheet is `projects/tenmark/README.md`. These decisions replace an
earlier draft of this section.

- **Platform:** desktop game in Godot 4.8. A separate Python process reads the
  webcam (route 2, section 6), because Godot 4.8 has no Windows camera feed.
- **Symbols:** both seals and runes drawn in the air. Fingers never interlock
  (section 2), so landmark tracking suffices.
- **Claude:** development only (code, tests, content design). The game runs
  offline with no per-use cost, so section 7's runtime roles and server do not
  apply.
- **Players:** single player. This was the agent's proposal; the game is for the
  owner.
- **First step:** a recognition prototype in Python (M0 in the game sheet). It
  replaces the browser spike of section 10.

## Sources

- MediaPipe Hand Landmarker guide — https://developers.google.com/edge/mediapipe/solutions/vision/hand_landmarker
- MediaPipe Hand Landmarker web guide — https://developers.google.com/edge/mediapipe/solutions/vision/hand_landmarker/web_js
- MediaPipe Gesture Recognizer — https://developers.google.com/edge/mediapipe/solutions/vision/gesture_recognizer
- Gesture Recognizer customization (Model Maker) — https://developers.google.com/edge/mediapipe/solutions/customization/gesture_recognizer
- `@mediapipe/tasks-vision` on npm — https://registry.npmjs.org/@mediapipe/tasks-vision/latest
- MediaPipe Hands paper — https://ar5iv.labs.arxiv.org/html/2006.10214
- Two Hands Are Better Than One — https://arxiv.org/html/2404.05414v1
- Robustness evaluation with metamorphic testing — https://arxiv.org/pdf/2303.04566
- Kazuhito00/NARUTO-HandSignDetection — https://raw.githubusercontent.com/Kazuhito00/NARUTO-HandSignDetection/main/README_EN.md
- Lucas Fernando's hand seal model (Hackster) — https://www.hackster.io/news/lucas-fernando-builds-a-computer-vision-model-for-one-task-spotting-naruto-hand-signs-933eb0829d76
- ben-tiki/naruto-handseal-recognition — https://github.com/ben-tiki/naruto-handseal-recognition
- $Q recognizer — https://depts.washington.edu/acelab/proj/dollar/qdollar.html
- $Q paper (MobileHCI 2018) — https://mintviz.usv.ro/publications/MobileHCI2018_1.pdf
- $P recognizer family — https://depts.washington.edu/acelab/proj/dollar/pdollar.html
- One Euro filter — https://cristal.univ-lille.fr/~casiez/1euro
- MediaPipe hand path smoothing study (MDPI Sensors 2026) — https://www.mdpi.com/1424-8220/26/12/3730
- Godot 4.8 CameraServer — https://docs.godotengine.org/en/4.8/classes/class_cameraserver.html
- Godot exporting for the web — https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_web.html
- Real-time hand tracking in Godot using Python — https://d34kmbgkaszffl.cloudfront.net/blog/creating-real-time-hand-tracking-in-godot-using-python
- GDMP — https://github.com/j20001970/GDMP and https://github.com/j20001970/GDMP/releases
- I-Wizard — https://devpost.com/software/i_wizard
- Spirit Hands — https://graphific.itch.io/spirit-hands
- Motion Controls in the Browser (Smashing Magazine) — https://www.smashingmagazine.com/2022/10/motion-controls-browser
- Latent Space: Real-Time World Crafting with LLMs — https://arxiv.org/html/2510.16952v1
- Claude vision — https://platform.claude.com/docs/en/build-with-claude/vision
- Claude reducing latency — https://platform.claude.com/docs/en/test-and-evaluate/strengthen-guardrails/reduce-latency
- Claude structured outputs — https://platform.claude.com/docs/en/build-with-claude/structured-outputs
- Consumed Endurance (CHI 2014) — https://www.lri.fr/~anab/teaching/evaluation/papers/consumed-endurance.pdf
- Gunslinger — https://www.lri.fr/~anab/teaching/evaluation/papers/gunslinger.pdf
- Meta hand gesture design — https://developers.meta.com/vr/design/hands-gesture-design/
