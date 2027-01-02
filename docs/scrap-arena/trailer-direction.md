# Scrap Arena: visual direction of the concept trailer

**Suspended since 2027-01-02.** The owner's words, as relayed by the coordinating session
and recorded in #271: «Io mettere in pausa se non anzi proprio cancellerei l'idea del
trailer». Nothing on this page is to be started. It is kept as a record, with the pictures,
models and scripts; what the owner accepted stays accepted. It starts again only on a new
request from the owner.

Issue #272, astra, 2026-12-31. It goes with the storyboard,
`docs/scrap-arena/trailer-30s-storyboard.md` (#271, PR #276), which sets the
shots, the times and the delivery. Status on 2027-01-01: the owner accepted
keyframes 1, 2 and 3, remade in 3D, and then chose a **photorealistic finish for the
trailer too** ([below](#the-finish)). Their models, actions and framings stay; the
finish is made again. Keyframe 4, remade in 3D, is the first in the new finish, and the
owner accepted it. Keyframes 5 and 6 are not valid and are to be redone, one at a time.
The owner's answers are in the comments of #273.

**What is approved and what is not.** Approved by the owner: the photorealistic finish and
keyframes 1 to 4 as pictures, the first three in the earlier finish. Everything else on how to draw, light, build or prompt a
shot is **[Proposed]** by astra, also where it is written as a rule.

A concept, not gameplay. The boards are private and stay out of the repository;
they are named here by file name, with the part to cut out in pixels of the
original (left, top, right, bottom).

## The idea

Three places, three ways of moving. The badlands shake, the outpost glides, the
city stands. A viewer without sound should tell the factions apart by that alone.

| Setting | Light | Colour that leads | Colour that cuts through |
| --- | --- | --- | --- |
| Badlands | Grey morning, mist, wet green | Ochre and red primer | The ivory machine |
| Martian outpost | Storm, almost no colour | Ivory on black | Violet, only from machines and towers |
| Fortress city | Blue dusk, wet street | Blue and cream | Amber lamps |

## The finish

Asked on Discord (question `748d43a2`) whether the owner's photorealistic render
preset of 2027-01-01 holds for the trailer too, the owner answered: «si per favore».
The preset is in `projects/scrap-arena/direction.md` (PR #397) and how to work with it
in the guide of #407 (PR #408).

**[Approved]** by that answer, since the question said so:

- **The drawn outline goes**, and materials, reflections and light are realistic.
- **Models and framings stay** those of the accepted keyframes, and the finish of every
  keyframe is made again.

**[Proposed]** by astra, not approved:

- Edges, gaps, gloss and contact shadows do the work of the outline.
- Ivory reads as ceramic and iron as iron: the Martians' even tan is what looks most like
  a toy today. Violet lamps stay small and do not hide their own shape.
- Keyframes 1, 2 and 3 follow keyframe 4, each shown again beside its earlier version.
- No video starts from a keyframe in the old finish: an earlier yes covers the scene, not
  the new finish.

## What the earlier tests teach

Seen in the faction clips made for #209 with the same model:

- With simple movement (idle, smoke, a slow roll) the machine keeps its shape.
- In `wan-faction-space-01` it turned towards the camera and came out as another
  machine. The later takes kept the angle by asking for it, and by moving little.

So, for every shot:

1. **The keyframe shows the action already begun.** The model continues a
   movement; it is not asked to invent one.
2. **No machine turns relative to the camera.** It crosses, advances or recoils
   at the angle it has.
3. **One main action per shot**, and one camera movement at most.
4. **Nothing important enters from outside the frame.** What must be seen is in
   the keyframe, even if small.

## Casting

The same machine serves both shots of a setting. In shots 1 and 2 it is a 3D
model built after the approved drawing. The cut-outs listed for the other shots
were used for the withdrawn keyframes: they now say which drawing each model
follows.

| Role | Cut out from | Notes |
| --- | --- | --- |
| Scavenger buggy, 1 and 2 | `Comparativa-Famiglie`, scout | 3D model after the drawing. Only the jointed arm with the round blade is added. No skull: that model still waits for the owner |
| Martian machine, 1 and 2 | `Comparativa-Famiglie`, assault | 3D model after the drawing: four legs, plates, violet lights. The links between body and knee are longer than in the first model the owner saw, so that the blade can pass, and the feet are flat |
| Martian column, 3 and 4 | `Comparativa-Famiglie`, heavy: 1065, 575, 1525, 765 | As drawn: it walks to the left. The segmented body reads from far away. One in front, two smaller behind |
| Martian emitter, 3 and 4 | `Tre-Locomozioni-v2`, tracks: 1085, 415, 1515, 660 | One, at the side |
| Martian drones, 3 and 4 | `Comparativa-Famiglie`, support: 1112, 805, 1180, 855 | Three to five, small, against the sky |
| Garrison mech, 5 and 6 | `01-Citta-Fortezza`, large machine: 10, 10, 705, 675 | The only cut-out large enough for the close-up. Mirrored in both shots, so that it faces the attackers on the left. Mask the writing round it, paint out the red box |
| Scavenger attackers, 5 and 6 | `Comparativa-Famiglie`, assault: 195, 330, 585, 535 | As drawn: they face right, towards the garrison. In 6 they are far away and seen from behind or as dark shapes |
| City drones, 5 | None on the boards | Small plain boxes in blue and cream with one amber lamp. A concept: #258 is not designed |

Backgrounds:

| Setting | Cut out from | Take away |
| --- | --- | --- |
| Badlands | Built in 3D after `02-Terre-di-Mezzo` | No people, lorries, castle or title |
| Outpost, 3 | `03-Marziani`: 872, 14, 1522, 372 | Nothing |
| Outpost, 4 | `03-Marziani`: 872, 106, 1522, 464 | The large sign on the ground |
| City | `01-Citta-Fortezza`: 872, 122, 1492, 463 | Every person, the parked machine. Machines and wet road cover the lower third |

**For all keyframes [Proposed]**

- 1280×704. The edit cuts 14 pixels on the left and on the right: nothing
  important there.
- Violet, not magenta: turn the lights of `03-Marziani` to the violet of the
  other two boards.
- No lettering, no title, no logo, no person. **No red-white-red flag:** on
  `02-Terre-di-Mezzo` it is the flag of a real country. A torn red cloth instead.
- One light for the whole picture, in one 3D scene, with a contact shadow under
  every wheel and foot. Nothing is cut out of a board and pasted in.

## The shots

**[Proposed]**, prompts and negative prompt included: none has been tried in this form.
Each prompt describes what moves, then the camera, then the look. They are for
node `6`; the negative prompt is below, common to all.

### 1. The buggy arrives

**Keyframe.** Low camera. Broken road and wet grass in front, arches and mist
behind. The buggy at the left third, three-quarter view, already moving, dust and
spray behind its wheels, blade arm folded over the roof. The Martian machine is
small on the right, on top of the hill, ivory against grey: about a tenth of the
frame's height, whole, all its feet on the ground, not hidden by anything.

> A rusty ochre and red off-road buggy drives fast from left to right along a broken
> wet road, its big wheels spinning, its body shaking on the suspension, dust and
> water thrown up behind it. A folded mechanical arm with a round saw blade is fixed
> on its roof. Far away on the misty hill an ivory four-legged machine takes one
> slow step. Low camera close to the ground, moving smoothly sideways with the
> buggy. The buggy keeps the same three-quarter view, the same shape and four
> wheels. Ruined stone arches, green hills, drifting mist. Photorealistic film shot,
> real materials, natural light, soft contact shadows, natural colours.

Seed 27201.

### 2. The cut

**Keyframe.** About two thirds of a second after the blade went through. The
Martian machine walks off to the right; the buggy, at the left, has caught it from
behind, has braked and has cut its right hind leg. The blade is out of the cut
again, raised, against the trees. **The severed leg is apart: its foot still
stands on the road and the rest has toppled outwards over the ankle.** Background
shows between its end and the stump. Both faces of the cut glow at the edge and
carry copper contacts. The machine sinks at the cut corner, and the foot opposite
has left the ground. Embers bounce on the road under the cut; no jet of sparks,
since the blade is no longer cutting.

Only weight moves the two halves, as computed from the solids. The cut is within
the arm's reach from where the buggy stands.

> A round saw blade on a mechanical arm has just cut the right hind leg off an ivory
> four-legged machine and is now raised above it. The severed mechanical leg topples
> over, hits the wet road, rocks once and lies still. Small orange embers bounce on
> the road and fade, and the glowing edges of the cut grow dark. The ivory machine
> sinks slowly onto its cut corner, its violet light flickering. The rusty buggy on
> the left stays for a moment, then rolls slowly backwards, away from the leg. The
> camera is almost still, with a slight shake at the start. Both machines keep their
> shape and their angle. Misty stone arches behind. Photorealistic film shot, real
> materials, natural light, soft contact shadows, natural colours.

Seed 27202. The leg on the ground is the point of the shot: a take in which it
melts, disappears or grows back is refused, however good the rest.

### 3. The outpost

**Keyframe.** Wide. The base and its ring in the upper half, storm behind. The
column on the platform from the right, the emitter beside it. At the left edge of
the platform, a rough concrete bastion with two pillars, old and human, and behind it
the slim tower it will fall against: both must be recognised in shot 4. Drones in the
sky, dark against the brightest cloud. The tower is not in the accepted version: it
comes with the new finish.

> Wide view of an ivory and black outpost under a dark storm sky, with a tall
> central tower and a large ring around it. A column of long segmented ivory
> machines walks slowly forward on many legs, in step, smooth and precise. Small
> drones glide in a line across the sky. Violet lights pulse along the towers and
> run around the ring. The camera moves forward very slowly. The buildings stay
> still and keep their shape. Wet dark ground with reflections, low clouds moving.
> Photorealistic film shot, real materials, natural light, soft contact shadows,
> natural colours.

Seed 27203.

### 4. The chain

**Keyframe.** The same place, closer, seen from beside the bastion, on the side
opposite to shot 3: so the fall goes **to the left**. Three things in a line, each with
air around it: the bastion, one pillar already broken and its top leaning left; a slim
tower beside it, struck and starting to bend; a walkway that rests on the tower. The
base stays behind, whole. Two drones and one machine in the background, away from the
line. What is still up must be able to stand up: each piece rests on something, with its
weight between its supports.

> A broken concrete bastion leans and falls slowly to the left. Its heavy top block
> hits the slim tower next to it. The tower bends in the middle and falls in turn
> onto the walkway, and the walkway breaks and drops piece by piece. The collapse
> travels from right to left, one structure after the other. Large flat chunks of
> concrete, grey dust close to the ground, a few orange sparks at the breaks. Two
> drones fly away in the background. The camera follows slowly to the left.
> Photorealistic film shot, real materials, natural light, soft contact shadows,
> natural colours.

Seed 27204. This is the shot the model is most likely to get wrong. If the steps
do not read, teo-audio-vfx can hold a frame between them in the edit. A single
explosion is refused.

### 5. The street

**Keyframe.** Street level, wet road. Garrison at the right: two blue and cream
mechs behind a low barrier, turrets forward, lamps lit. Two Scavenger tractors at
the left, facing them, their blades low, the first against the barrier and tilted
back by the blow. Wall, viaduct and lit windows behind. Three small drones above
the garrison, on the side of the brighter sky. No person anywhere.

> Street level in a walled industrial city at dusk. Two heavy blue and cream walking
> machines stand firm behind a low metal barrier and fire short bursts to the left,
> with small square flashes. Two rusty ochre tractors with steel blades are pushed
> back to the left, wheels slipping on the wet road, sparks on their blades. Three
> small box-shaped drones with amber lamps hold their place above. The camera moves
> slowly to the right along the street. All machines keep their shape and their
> angle. Wet reflections, thin smoke, warm windows. Photorealistic film shot, real
> materials, natural light, soft contact shadows, natural colours.

Seed 27205.

### 6. The garrison

**Keyframe.** The large mech of the board, from below, three-quarter view, on the
right half and cut at the knees. Smoke covers its lower part and the left. Lamps
lit, the brightest thing in the picture. Bolted plates, rail and side modules
sharp. Far to the left, small and dark, the backs of the retreating tractors. The
left and the centre stay calm and dark: **the card goes there**.

> A heavy blue and cream walking machine stands in thick grey smoke, seen from
> below. The smoke drifts slowly away to the left and uncovers its armour plates,
> its rails and the equipment modules bolted to its side. Its amber lamps grow
> brighter and hold. The machine lowers its weight once and then stays completely
> still. Far away, small dark vehicles leave. The camera moves in very slowly and
> stops. The machine keeps its shape and its angle. Dark blue dusk, wet metal.
> Photorealistic film shot, real materials, natural light, soft contact shadows,
> natural colours.

Seed 27206. The last 1.5 seconds must be almost still, since the card lies on
them.

### Negative prompt

For node `7`: the text of the template, unchanged, with this after it.

> turning, rotating vehicle, changing angle, morphing, melting, extra legs, extra
> wheels, missing wheels, floating objects, people, person, face, blood, text,
> letters, logo, watermark, flag of a country, plastic toy, illustration, ink
> outlines, flat shading, excessive glow, uniform rust, pink light,
> magenta light

It has not been tried in this form. The part against turning comes from
mira-artist's later faction clips, which held their angle.

## The card

- White-cream letters `#e7d6b8` on the dark of the shot, no box and no glow.
- Name large, payoff at a third of its height, the "concept" line small and
  readable: at least 20 pixels high at 720p.
- It appears on the single hit, in one frame, without a fade.
- A plain, heavy, condensed typeface with a free licence, recorded with its
  source. The lettering on the boards is not an approved logo and is not traced.

## Order of the night

The six first takes go first, in shot order. If the window has time left, second
takes in this order: 2, 4, 5, with the seed increased by 100. By the estimate in
#271, not measured, six takes need well under half of the window.

## Reviewing the keyframes

Each one is looked at before its job is queued. astra makes the pictures, so the
verdict is quinn-qa's, in the comments of #273. The first list asked too little
about how things are built: all six passed it, and the owner then judged the
pictures neither credible nor good enough. A keyframe passes if:

- [ ] shrunk to 320 pixels, the main action is understood without explanation;
- [ ] the faction of each machine is told without colour, by its outline;
- [ ] the machine is the same in the two shots of the setting;
- [ ] every wheel and foot touches the ground, with a contact shadow;
- [ ] every part has a visible mount, and whatever moves has a joint it can move on;
- [ ] nothing floats, nothing cuts through anything else, nothing is stretched;
- [ ] a load, a fall or a blow has a cause in the picture: what holds it, what
      gave way, where the two things touch;
- [ ] no object is copied, mirrored or drawn flat in another style;
- [ ] each effect starts from its source: glow from the lamp, sparks from the cut;
- [ ] light and haze are one, with no paper colour or cut edge left;
- [ ] no letter, person, real flag or magenta;
- [ ] shots 2 and 4 show the action already begun, with air around what falls;
- [ ] shot 6 leaves room for the card.

The strict review of 2026-12-31, made by astra after the owner's feedback,
replaces the earlier "passes". A verdict that withdraws a keyframe can be the
author's; one that lets it through cannot.

The table is about those first six pictures.

| Shot | Verdict | Why |
| --- | --- | --- |
| 1 | withdrawn | the arm stands on a tube with no mount; its light and rust are not the buggy's |
| 2 | withdrawn | the arm would tip the buggy over; the blade does not touch the cut; a foot hangs in the air |
| 3 | withdrawn | the bastion is five blocks without joints, out of scale; the sky is mirrored; one vehicle copied three times |
| 4 | withdrawn | the slab stays whole and nothing makes it turn: the broken pier does not touch it |
| 5 | withdrawn | the muzzle flashes come out of a camera; the feet are lost in the mist; barrier and drones are flat boxes |
| 6 | changes requested by quinn-qa | the vehicle floats: feet lost in the mist, no ground line, no contact shadow |

**No video is made from a withdrawn keyframe.** They are redone from 3D models,
one at a time, and the next one starts when the owner has accepted the one before.

**Keyframes 1 and 2, remade in 3D.** Shown both, with the Martian's changed legs
and the two corrections named, the owner was asked in astra's chat on 2027-01-01:
«I due fotogrammi ti convincono, zampe del marziano comprese, così dopo queste
correzioni passo al terzo, l'avamposto marziano?» The answer: «si». The
corrections to shot 2 are the ram of the saw arm, which did not follow the arm,
and clear air between the severed leg and the buggy's front plate. No video has
been made from either, and the prompts have not been tried.

**Keyframe 3, remade in 3D**, was accepted on Discord on 2027-01-01 (question
`88717844`, quoted in #273): «si vai». All three acceptances came before the new finish.

**Keyframe 4, remade in 3D and in the new finish**, was accepted in astra's chat on
2027-01-01. The question said that the tower falls to the left, where the first direction
said right, that the walker in the background cannot be made out in a small copy, and
that two small defects were still to be mended: a rung in front of the break and dark
steps along the edge of the falling block. The answer, quoted with the question in #273,
was one «si» to this and to the look of the modules of #386. No video has been made from
it, and the prompt has not been tried.

## Points for the owner

- **The look.** Decided: photorealistic, like the renders ([the finish](#the-finish)).
  The cel shading goes from the game too, but the Godot game keeps it while it is frozen
  (#399), so the trailer will look different from the game as it runs today.
- **Not in the game:** the outpost, the city, the Martians, every drone, and a
  Scavenger buggy with this body.
