# Scrap Arena: the audiovisual direction

Issue #215, astra, 2027-01-02, with teo (sound and effects), lena (screen and settings) and rex (the yard). nick
adds to it once their session is open.

**The direction is the owner's, as relayed on [#215](https://github.com/BadswormWorkspace/Workspace/issues/215#issuecomment-8304985979):**
cinematic action, a sense of mass, a camera shake the player can adjust, readability first, no protected material
and no real-world weapon design. **How it is reached, below, is a proposal:** nothing was rendered, run or listened
to for this page, and every number is a first value to try. It adds nothing to P0.

## In one sentence

**Few big moments, each with a cause, a weight and a silence after it,** and the player never loses sight of what to
do next.

## What "cinematic" means here

| It is | It is not |
| --- | --- |
| a clear order: calm, blow, consequence, calm | explosions all the time |
| light from one side, a dark ground, the target in the light | haze and glow over everything |
| a thing of known size near the camera, to measure the big ones by | a camera that moves by itself |
| one event at a time in front, the rest lower and quieter | cuts, slow motion, black bands |

**The camera stays the player's.** No cut, no slow motion and no forced look while the player has the controls.

## Mass

Mass is made with time, recoil and order, **not with more particles or more volume** (teo).

1. **Before:** a heavy thing starts late.
2. **The blow:** sharp and short.
3. **The answer:** the barrel slides back, the hull tips and swings, by the values already written
   (0.65 m and 3.4°, [script-values](script-values.md#shake-kick-and-recoil)). It is only drawn: the aim and the motion
   are as without it.
4. **After:** it settles slowly. A part falls heavy, and the dust rises after it lands, in a low wide ring.

Each faction keeps its own way of moving, from the [Bible](graphics-and-vfx-bible.md#the-three-factions).

## Sound (teo)

- **A heavy event has three layers:** attack, low body, tail. The body must hold on a laptop's speakers too.
- **Order:** the player's shot, a hit that lands, a part that falls, the engine, the place. At the shot the engine
  drops by about 5 dB for 0.3 s. Today's levels: shot 0 dB, hits −6, engine −12.
- No clipping; a volume the player sets; the game starts muted, as today.
- Takes change in turn. Far away means fewer high notes, with no delay.
- The engine follows load and speed.
- **Missing:** wind and wheels on the ground. After the first demo: a sound for the turret itself.

## Effects (teo)

- Flash under 0.1 s, sparks about 0.3 s, dust about 1 s.
- Smoke that stays means only one thing: a part has stopped.
- Real dust needs a see-through material: today it is grains.

What each effect says, and what goes first when frames are missing, is in the
[Bible](graphics-and-vfx-bible.md#effects).

## Camera shake

It is the last touch, not the source of mass.

- **Only for what has weight:** the player's own shot (small), a blow taken, the turret or a large piece that lands
  near. Never for driving or for the engine. Several at once do not add up beyond the largest (lena).
- **The camera shifts a little and keeps looking at the point aimed at.** The player's machine, near, trembles; the
  target and the crosshair stay where they are. The strongest shift is the one already written, 0.22 m
  ([script-values](script-values.md#shake-kick-and-recoil)); by its rule the player's shot takes about 4.5 cm of it
  (teo). So on 900 lines a machine 7 m from the camera, with the aim 25 m away, moves by
  about 15 pixels at the strongest and 3 at the player's shot. An estimate: 643 × shift × (1/7 − 1/25), where 643 comes
  from a view of 70° from top to bottom, as in the [yard plan](unreal-first-scene-yard.md#three-things-found-while-placing).
- **No roll and no turn of its own** at first, so the horizon stays level (lena). Over within 0.3 s, fading (lena, rex);
  the older value is 0.5 s.
- **It never moves the aim,** which is read from the still camera. If the picture cannot be held on the point, the
  crosshair follows it: never a still crosshair that shows another point (lena). To be checked in the engine by
  dante and ilan.
- **One setting, "Camera shake", 0 to 100% in steps of 25, starting at 50%** (lena, teo). It rules everything that moves
  the view: shake, kick, widening at the shot. 0 means a still view; the machine's own recoil stays, so mass is still
  felt. In first person, half of it.
- **Shake and setting arrive together.** Before there is a menu, a launch option that turns it off is enough.

## The yard (rex)

From still pictures of the scripted run; nothing was seen moving.

**It reads already, and stays:** the warm tank on dark ground is found at once; the two gateway pillars frame it, so
the line between them is kept free; the pillars, 4.5 m high, taller than both machines, give the speed and the size,
with their shadows.

**The moment to keep cleanest is the firing place,** 14 to 22 m from the tank: there the ring is only 12 to 16 pixels high
on 900 lines ([yard plan](unreal-first-scene-yard.md#three-things-found-while-placing)).

**It works against us:**

1. **The big moment does not move.** The turret comes off and stays on the hull. Dust, sound and shake can stress
   that, not replace it. Making it leave the hull changes the scene: the owner chooses.
2. **The shaded side is nearly black:** more light from the sky. rex proposes the sky light from 1 to 2 in this scene; the
   measure of when it is enough is in the
   [criteria for the light](https://github.com/BadswormWorkspace/Workspace/issues/216#issuecomment-8304087743).
3. **Up close, yellow stands on yellow:** the player's recovered cannon in front of the tank. The colour follows from the
   owner's rule that a recovered module keeps its faction's colours, so shape and light have to part them.

**Dust and smoke never cover** the ring from the firing place, the tank from the start to the gateway, the fallen turret
and its mark within 15 m of the tank, the crosshair or the HUD. So they go round and behind what was hit, and the
smoke at the muzzle stays low: no more than about 1 m above the barrel, by rex's sum in a message to astra, to be checked
on a capture. Dust only where something hits or falls.

## Readability comes first

- **Words and marks are drawn after the picture:** no shake, blur, grain or grading touches them (lena). Motion
  blur is off at the start.
- Effects free the crosshair within 0.3 s.
- **In the big moments these stay whole:** the crosshair, also when barred; the cannon's bar and `ready`; the core when it is
  hit; the objective, which changes just as the turret comes off; the turret's mark; the lines of the end. Only the line of
  the keys and the sound's may fade. No words blink or move (lena).
- **Nothing is told by shake, colour or sound alone.**
- When two things compete, the order of the [Bible](graphics-and-vfx-bible.md#visual-direction) decides.

## Limits

- No full white or red screen, and no more than three flashes a second over a large area.
- **Nothing that copies a film or a game:** no shot, sound, machine, name or music that can be recognised. Films may
  be named among us to agree on a feeling; nothing of them is used as a model or as a file.
- Machines and modules are imaginary: no real weapon is the model of a design.
- Sounds are ours, or under a licence that allows it, with the source written down. They may be recordings of real
  machines: the tank's shot is one, chosen by the owner
  ([audio notes](../../projects/scrap-arena/audio/README.md#the-tanks-chosen-sounds), teo).

## How it is judged

With the [critique gate](https://github.com/BadswormWorkspace/Workspace/issues/216#issuecomment-8303664137) and pip's
[plan](https://github.com/BadswormWorkspace/Workspace/issues/215#issuecomment-8302582115): one switch at a time, the
same moments, before and after. Three questions, written before anyone looks:

1. Someone who did not make it is asked: «Cosa è successo?» Is the event in the answer?
2. «Quanto pesava?» Is the turret called heavy, with the sound off, and then with the picture off?
3. With the shake at zero, are both answers the same?

## In which order, after P0

Each step is judged before the next, because the later ones can hide a fault in the earlier.

| | Step | Who |
| --- | --- | --- |
| 1 | the owner chooses whether the turret visibly leaves the hull | vera asks; rex and dante say how |
| 2 | fixed exposure and light in the shade | astra, dante |
| 3 | recoil and settling of the machine | dante, ilan |
| 4 | the three layers of the heavy sounds, and their order | teo |
| 5 | dust after the landing | teo |
| 6 | the shake, with its setting | lena, dante |

## Not known

- How any of this looks, sounds or feels in motion, and what it costs on the RTX 4070.
- Whether a shift alone is felt enough. If not, a roll round the middle of the screen of at most 1° is tried (teo), or a
  turn of at most 0.5° (rex).
- Whether the order of the sounds holds: nobody has judged the mix (teo).
