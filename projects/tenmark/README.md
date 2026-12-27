# Tenmark

> Working title ("ten fingers, one mark"). It has not been checked for existing
> use; choose a final name before any public material.

Workspace card: `workspace/2026-12-25_ninjutsu-game-ee349b0e/` (the former
"Ninjutsu Game" card). Hand-tracking research, with sources:
`workspace/2026-12-25_ninjutsu-game-ee349b0e/hand-tracking-research.md`.
M0 plan: `workspace/2026-12-25_ninjutsu-game-ee349b0e/m0-plan.md`.

Concept approved by the owner on 2026-12-25 after a brainstorm.

## Pitch

A third-person game of hand-crafted combat rooms. You move with the keyboard
and cast skills with your real hands in front of a webcam, composing seals and
runes drawn in the air. The floor is a grid of tiles with elemental states, and
enemies react to them. Each room is built around a trick: read the enemies and
the room, choose the right skills and execute them cleanly.

**Hook:** the solution to a room is a sequence you perform with your hands.

## Who it is for

The owner, on the owner's own PC, webcam and room. There is no distribution,
installer or support for other players' setups.

## Player experience

Three feelings, in the owner's words from the brainstorm:

- **Choosing the right skill**, judged against the enemy's traits, the
  situation of the player and the environment, and a strategy.
- **Satisfaction at a sequence executed correctly.**
- **The bait and the reserved finisher:** you cast a skill knowing it will be
  countered, because it sets up the final skill you were holding back.

## Core loop

1. Enter a room. Read the enemies, the tile states and the casts available.
2. Move with the keyboard; deflect incoming hits with a hand gesture.
3. Compose skills of two or three symbols with your hands. Each skill changes
   tile states or hits enemies.
4. Clear the room, or fail and retry at once.
5. A clean clear (fewer casts, no damage taken) rates higher.

## Decided by the owner

- Personal game, single owner as player.
- The owner plays **seated**, with the hands **resting on the desk, out of the
  camera's view**. To gesture, the player raises a hand into view and moves it.
- The webcam sits **on top of the monitor**.
- **The hand that normally holds the mouse gestures:** the right by default. A
  left-handed option swaps the roles, so the movement keys move under the right
  hand and the left hand gestures.
- Third-person camera. Isometric or behind the shoulder is still open.
- Movement on the keyboard. Some moves may also sit on keyboard or gamepad.
- Hands attack and defend: they cast skills and deflect hits, with one or two
  hands.
- About two or three skills cast per minute, of two or three symbols each.
- Symbols are both **seals** (hand shapes) and **runes** (strokes drawn in the
  air).
- Genre: **combat puzzle rooms** combined with **elemental shaping of the
  terrain**.
- Room design: each room is built around one intended trick, and the rules stay
  consistent so other solutions also work. The intended solution is the one that
  costs the fewest casts.
- Claude is used **only during development** (code, tests, content design).
  The game runs offline with no per-use cost.
- Platform: Godot 4.8 on desktop (Windows).
- First step: a recognition prototype in Python (route A under Approaches).
- **Deflect** is an open palm to the camera, raised fast into view
  (2026-12-26). The sideways sweep of the open hand is kept for another use.
- The M0 candidate symbols are approved (2026-12-26): the **Symbol
  candidates** tab of the Workspace card.
- Names, techniques and symbol sequences are original. Nothing is taken from
  existing series.

## Agent calls, open to change

Proposed by the agent during the brainstorm. The owner raised no objection,
but did not choose them explicitly.

- **Tile grid with states,** for example dry, wet, burning, frozen and oiled,
  with fixed rules such as water putting out fire, lightning crossing wet tiles
  and frost freezing water. A puzzle needs predictable rules, and a grid costs
  far less than simulated fluids or fire.
- **Enemies react to tile states:** a fire enemy avoids water; an armoured
  enemy that is wetted and then frozen breaks.
- **The alphabet has roles:** a one-hand seal chooses the element; a rune drawn
  with the index finger chooses the shape (line, circle, wall); an optional
  third symbol modifies the skill.
- **Two-hand seals stop the player** (the keyboard hand must let go). They are
  the strongest skills and the natural finisher. The hands sit side by side or
  touch; fingers never interlock.
- **Raising the hand is the casting stance:** time slows as soon as the
  tracker detects the raised hand, and returns to normal when the hand leaves
  the view. No separate casting zone is needed. The arm is up only while
  casting, which keeps fatigue low.
- **Deflect costs a raise:** because the hand rests out of view, each deflect
  starts with the tracker finding the hand again (MediaPipe's palm detector
  runs until tracking resumes). M0 measures that delay. Enemy hits are announced
  early enough to cover it, and the deflect window is generous.
- **Aiming:** a skill lands relative to the character: in front of it, in the
  direction it faces (the last movement direction). A key under the keyboard
  hand locks the facing while moving sideways. The direction in which the rune
  is drawn sets the shape's orientation: a line drawn horizontally becomes a
  wall across the facing. $Q ignores the position and size of a stroke, and
  precise mid-air aiming is hard, so placement comes from the keyboard.
  Orientation is measured from the raw stroke, separately from $Q.
- **Skills available:** the whole alphabet, always; only the number of casts is
  limited. A skill's effect comes from composition rules (element, shape,
  modifier), not from a list of named techniques. A room may lock some symbols
  when its trick needs it. During development, a small solver tries every short
  sequence in a room, to check that the intended solution is the cheapest.
- **The bait in M1 comes from enemy traits and tile rules,** not from enemies
  that notice casts. Example: water thrown at a fire enemy evaporates in its
  aura, so the cast is countered, but the tiles around it stay wet for a
  lightning finisher. Enemies that actively answer casts come after M1, because
  they cost much more.
- **Time slows** while a hand is raised into view, so two or three symbols can
  be composed under pressure without being rushed, and webcam delay matters
  less.
- **Deflect** is a single quick gesture, always available and separate from the
  composed skills.
- **Limited casts per room,** so choosing matters.
- **Win and loss:** a room is cleared when its enemies are defeated; it is lost
  when the player's health runs out. Running out of casts leaves only a restart.
- **Single player.** Playing against others would need two webcams or a
  network.
- **Debug keyboard input** for every symbol, for development and testing only.

## Technical rules

- **Webcam outside Godot.** Godot 4.8's `CameraServer` is implemented only on
  Linux, Android, macOS and iOS, and the GDMP plugin lists no Windows build. A
  separate Python process reads the webcam with OpenCV, tracks hands with the
  MediaPipe Hand Landmarker (`num_hands` 2), recognizes symbols and sends
  events to Godot over UDP on localhost. Godot receives them with
  `PacketPeerUDP`.
- **No network from the tracker.** MediaPipe is pinned to 0.10.21: Windows
  releases from 0.10.30 onwards send usage data to Google. Reasons, licences
  and the model's hash: `integration-brief.md`.
- **Engine-independent data.** The tracker records timestamped landmark frames
  (both hands, handedness, confidence) to JSON and can replay them. Recognition
  is tested by replaying recordings, without a camera.
- **Seals** are classified from hand landmarks: rules first, then a small
  classifier trained on the owner's recordings, including a `none` class.
- **Runes** are the index fingertip path while the hand is in drawing mode,
  projected to 2D and classified with a Python port of the $Q recognizer
  (New BSD licence). $Q was designed for touch and pen, so mid-air accuracy is
  measured in the prototype.
- **Confirmation:** a symbol counts after a short hold above one confidence and
  ends below a lower one. A neutral state between symbols lets the same symbol
  repeat.
- **Combos** are matched with a prefix tree, so the game can show which skills
  are still possible after each symbol.
- **Smoothing** of displayed landmarks with a One Euro filter. Recognition uses
  lightly smoothed data.
- **Mirroring:** only the preview is mirrored; MediaPipe handedness refers to
  the subject, and a mirrored image inverts it.

## Out of scope for now

- The survivor mode (dropped by the owner).
- Multiplayer of any kind.
- Claude calls inside the game.
- Installer, distribution and other players' webcams or rooms.
- Procedurally generated rooms.
- Physics-based water, fire or smoke.
- Seals with interlocked fingers.
- A browser version.
- Story, final art direction and audio.

## Anti-goals

A version that technically works still fails if:

- the player's arms stay raised for most of a room;
- missed symbols feel like the game's fault rather than the player's;
- a room can only be solved one way and its rules are unclear;
- names, techniques or seal sequences come from an existing franchise.

## Before the first playable: M0, recognition prototype

Goal: find out whether the owner's webcam and room can recognize the candidate
symbols reliably and quickly enough, before building any room.

A Python program with a video window and skeleton overlay that:

- measures the delay from a hand entering the view to its first tracked
  landmarks, and to a confirmed deflect;
- recognizes a few candidate one-hand seals, a few runes, one two-hand seal and
  the deflect gesture;
- measures the drawn direction of runes (orientation), separately from their
  shape;
- records and replays landmark sessions;
- reports per-symbol accuracy on recordings it was not tuned on (confusion
  matrix) and the delay from camera frame to confirmed symbol on the owner's PC;
- applies a tracking test: a candidate symbol enters the game only if both
  hands keep plausible landmarks for the whole hold in the owner's room.

The plan, with the pass rules the owner confirmed on 2026-12-26, is the
**M0 plan** tab of the Workspace card
(`workspace/2026-12-25_ninjutsu-game-ee349b0e/m0-plan.md`). M0 becomes the base
of the tracker process for Godot.

## First playable milestone: M1, three rooms

Goal: find out whether reading a room, choosing skills and casting them by hand
is fun.

Contents:

- Three small rooms, each built around a different trick.
- A tile grid with a few states and fixed rules between them.
- Two enemy types, each reacting to tile states differently.
- The symbol set that passed M0: a few seals and runes, one two-hand finisher
  and deflect.
- Keyboard movement with a facing lock, slowed time while casting, limited
  casts, health, win, loss and instant restart.
- At least one room whose trick is a bait: a countered cast that leaves the
  tiles ready for the finisher.
- The development solver for checking each room's cheapest solution.
- The Godot game receiving symbol events from the M0 tracker.

**Costs to watch:** M0 is the main technical risk. In M1, the grid rules and
the room design take the most time; enemy behaviour stays simple.

## Approaches considered

**Game direction.** During the brainstorm the agent proposed, and the owner
did not choose:

- a duel of seals: crowded, and the seals felt like buttons;
- turn-based infiltration;
- a commander giving orders with hand signals;
- living shadow puppets;
- a survivor with waves of monsters: proposed by the owner as a first mode,
  then dropped;
- boss hunts, a spirit exorcist and a lone defender of a pass, from a later list
  of five.

The owner chose combat puzzle rooms combined with elemental terrain shaping.
Combining elements into spells is the core of Magicka (2011), and terrain
states are a trademark of the Divinity games. Tenmark differs in its
hand-crafted puzzle rooms, its rune-drawn shapes and its physical input.

**Room design.** A fixed solution per room is easiest to design but plays well
once; open fights give emergent play but are hard to keep interesting. The
owner chose the middle: one intended trick per room, consistent rules, the
intended solution the cheapest.

**How to start.**

- **A.** Recognition prototype in Python, then Godot. Chosen: it isolates the
  biggest risk and becomes the final tracker.
- **B.** Recognition prototype in the browser, then Godot. No installs, but the
  recognition would be rewritten in Python later.
- **C.** Godot and the Python tracker together from the start. You feel the real
  game sooner, but recognition and game problems mix.

## Open questions

- Camera: isometric or behind the shoulder? The agent recommends isometric,
  so the tile grid stays readable.
- The element set and tile rules for M1.
- The exact symbols, chosen from what passes M0.
- Does the player have a basic attack, or only skills?
- How many casts a room allows, and how health and damage work.
- How generous the deflect timing window is.
- How much time slows while casting.
