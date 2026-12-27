# Symbol candidates (M0 stage 2)

**Status:** approved by the owner on 2026-12-26, with deflect as an open palm
raised fast. The owner keeps the sideways sweep of the open hand for another
use, still to be decided, so no symbol here uses it. Recording waits for
stage 1 to be accepted.

The list proposes more symbols than M1 needs, so that some can fail:

- one-hand seals: Fork, Trident, Anchor, Claw, Loop, Pinch;
- two-hand seals: Anvil, Pillar, Crown;
- runes: Line, Ring, Wedge, Zigzag, Box, Lasso;
- two reserved poses: the pen for drawing runes, and deflect.

Each candidate must pass the tracking test and the accuracy rules in the
[M0 plan](m0-plan.md). The plan's pass rules are unchanged.

**How to read the drawings.** Hands face the camera palm first and appear as
in the mirrored preview: the right hand has its thumb on the left. The
left-handed option mirrors every seal. Runes appear as the player sees them in
the preview: a green dot marks the start and an arrow marks the end.

## Design rules

1. **Fingertips stay visible.** Every hand faces the camera palm first. No seal
   interlocks fingers, and two-hand seals keep the hands side by side or
   touching ([research, section 2](hand-tracking-research.md)).
2. **Two shapes are reserved.** Only deflect uses the open palm with all five
   fingers out. Only rune drawing uses the pen pose, with the index finger
   alone out. No seal uses either shape.
3. **A two-hand seal never uses a one-hand seal's shape.** The keyboard hand
   comes up later than the gesture hand. A first hand already in a one-hand
   seal shape would confirm that seal before the second hand arrived.
4. **The symbols are ours.** The shapes are ordinary hand shapes; the names, the
   roles and the sequences are original, and none comes from a series. Fork is
   a spread V, not two fingers held together. No candidate crosses fingers.

## Reserved poses

![Reserved poses: the pen pose with the index finger out and the deflect pose with an open palm raised fast](candidates/reserved-poses.svg)

| Pose | Shape | How it is used |
|---|---|---|
| Pen | Index finger out; the thumb holds the other fingers folded. | A rune is the index fingertip's path while the pen pose is held. The stroke ends when the pose changes or the hand leaves the view. |
| Deflect | Open palm to the camera, all five fingers out, raised fast into view as if to block. | Recognized in the hand's first frames from the open palm, the palm facing the camera and the upward speed. It does not wait for the Left or Right label, which was wrong for 1–5 frames at entry in stage 1. |

## One-hand seals

![One-hand seal candidates: Fork, Trident, Anchor, Claw, Loop and Pinch](candidates/one-hand-seals.svg)

| Seal | Shape | What to watch |
|---|---|---|
| Fork | Index and middle fingers out in a V; the thumb holds the ring and little fingers. | One finger from Trident (the ring finger) and one from the pen (the middle finger). |
| Trident | Index, middle and ring fingers out; the thumb holds the little finger. | Close to Fork. |
| Anchor | Thumb and little finger out; the other fingers folded. | The thumb is extended here; research found that a hidden thumb hurts tracking most. |
| Claw | All fingers bent halfway, the fingertips toward the camera. | Half-bent fingers are the hardest to tell from straight or folded ones; this seal may fail. |
| Loop | The thumb tip touches the middle fingertip; index, ring and little fingers out. | Touching fingertips sit close in the image, and their landmarks can merge. |
| Pinch | The thumb tip touches the index fingertip; the other fingers folded. | Opening the pinch passes through the pen pose. |

## Two-hand seals

![Two-hand seal candidates: Anvil, Pillar and Crown](candidates/two-hand-seals.svg)

| Seal | Shape | What to watch |
|---|---|---|
| Anvil | Two fists side by side, touching. | Fists hide the fingertips; the tracking test decides whether the landmarks stay plausible. |
| Pillar | One fist resting on top of the other. | Only the hands' relative position separates it from Anvil, which tests that feature. The upper fist may cover the lower thumb. |
| Crown | Both hands with the index and little fingers out, side by side. | The hands should not touch at the index fingers. |

## Runes

![Rune candidates: Line, Ring, Wedge, Zigzag, Box and Lasso](candidates/runes.svg)

$Q compares point clouds. It ignores where a stroke is drawn, how large it is,
and in which direction it is drawn. Orientation is therefore measured
separately, from the raw stroke. Stage 4 fixes how.

| Rune | Stroke | Orientation | What to watch |
|---|---|---|---|
| Line | One straight stroke. | The stroke's direction. | Any stray movement while the pen pose is held looks like a line. |
| Ring | A closed loop, in either direction. | None. | Close to Box. |
| Wedge | Two straight strokes meeting at a point. | Where the point faces. | Close to Zigzag. |
| Zigzag | Three straight strokes, like a Z. | From start to end. | Close to Wedge. |
| Box | A closed square in one stroke. | None. | Drawn in the air, the corners round off and it can read as a Ring. |
| Lasso | A straight tail ending in a small loop. | The tail's direction. | The longest stroke; it tests $Q on a compound shape. |

## After approval

1. Stage 1 acceptance, then the stage 2 recording protocol: about 30 takes per
   symbol over at least three sessions and in at least two lighting conditions,
   plus "none" sessions of ordinary movement.
2. The tracking test runs on every candidate. Candidates that fail are
   dropped, with a report.
3. M1 needs a few seals, a few runes, one two-hand finisher and deflect. The
   game's roles, such as which seal chooses which element, are decided later
   from the symbols that pass.

The drawings are generated by `projects/tenmark/design/make_symbol_sheets.py`.
