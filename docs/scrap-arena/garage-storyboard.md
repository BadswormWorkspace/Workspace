# Scrap Arena: storyboard of the garage

Issue #384, 2027-01-01, by astra (the machines and how they look) and lena (the
screens). Words and text sketches only. **Nothing here is built**, no picture was made
for it, and the Godot game is frozen (#399). It is a fictional game: the parts are
shapes on a grid, without a working inside.

**What was asked.** Two machines, one of the Scavengers and one of the fortress cities,
each in a framing that never changes, in four moments: the base; the virtual preview of
an extension, with the slots it opens and its cost; modules and plates mounted; undo of
the whole visit.

Marks: **[Decided]** by the owner, **[Proposed]** by this document.

## What it rests on

- **[Decided]** The frame is fixed and has slots; the base also has slots for extra
  weapons (#217). The machine changes only between fights.
- **[Decided]** One press mounts a part, and Undo reverses it. Two parts that are not
  mounted can be compared (#384).
- **[Decided]** Undo covers everything done in the visit, until the player leaves
  (`projects/scrap-arena/direction.md`, question `48e3af22`, choice A). One
  exception: the unlock chosen as the garage opens (#445).
- **[Decided]** As values to start the playtest from, not final balance (#445): one
  extra weapon slot on each machine, empty at the start; a part fits by its category
  on any machine, and one that cannot be used becomes scrap; buying back costs 12
  scrap, and 36 for the tank's turret or a single track; who cannot pay gets a free
  minimum, paying only for the missing parts; a game closed during a fight reopens
  at the start of that fight; the unlock chosen as the garage opens is permanent.
- **[Decided]** The player spends material to add reinforcing structures, chosen for now
  among designed ones, and can add plates to them (#378).
- **[Decided]** The player's machine is grey, in several shades, without an emblem; a
  recovered module keeps the colours of its faction (Art Bible).
- **Not decided:** which extensions exist, what they cost and weigh, whether the plates
  are bought apart (#378, for nora-game-designer); whether an extra weapon costs
  more than its weight.

So in the garage both machines are grey. **The faction of the machine is told by its
shape, and the faction of a module by its shape and colour.**

## The framing

**[Proposed]** One camera for both machines and for all the moments.

- From the front and to the right of the machine, a little above a person's eyes. The
  nose points to the right of the picture, and the machine's right side is the near one.
- The framing is set on the **largest** state, moment 3 of the carrier, and stays there.
  Nothing added later leaves the picture or goes under a panel.
- The machine keeps the middle of the picture. The two sides belong to the screens.
- Same floor, same light, same time of day in every moment. The floor is darker and
  duller than the machine, and the wall behind is plain where the extensions rise.
- If the player turns the machine to look at it, the moments below are told again from
  this view.

```
+-----------------+--------------------------------+-----------------+
|                 |                                |                 |
|                 |         room to grow           |                 |
|     screens     |   ..........................   |     screens     |
|                 |   rear     machine     nose >  |                 |
|                 |   near side: its right side    |                 |
|                 |  ------------ floor ---------- |                 |
+-----------------+--------------------------------+-----------------+
|                              screens                               |
+--------------------------------------------------------------------+
```

## The two machines

**[Proposed]** Original shapes, for the storyboard only: they add no machine to the
game. Neither shows a weapon at the start, so that the eye goes to what is added.

In the sketches one character is 0.25 m wide and one line is 0.5 m high. They show
masses, not details, and they are **schematic views**, from the front or from the side,
chosen to show where each machine grows. They are not what the one camera above sees.

**How many is only for the drawing.** One free slot on each extension, two plates on the
buggy and four on the carrier are what these sketches need, not values of the game. How
many slots an extension opens, and how many plates it takes, is for nora-game-designer.

| Sign | Meaning | Sign | Meaning |
| --- | --- | --- | --- |
| `#` | solid body | `+` | preview, not bought yet |
| `.` | open frame, one sees through | `S` | free slot |
| `O` | wheel | `G` | gun module |
| `T` | track | `P` | plate |

### Scavenger buggy

It has the character of the buggy accepted for the trailer (#273), without its saw arm:
a cage of tubes on a narrow chassis, two large wheels behind and two smaller ones in
front. One sees through it. It looks light, uneven, mended.

```
 from its right side, nose >          from the front
 2.0       ......                              ......
 1.5  OOOO ......###                         OO......OO
 1.0 OOOOOO######OOOO                        OO######OO
 0.5 OOOOOO......OOOO                        OO##..##OO
```

**Its extension: a side outrigger,** on the right side only, between the two wheels: two
tubes that come out of the chassis and a diagonal brace under them. Lopsided on purpose:
the other side stays bare.

### Fortress carrier

Low, long, closed and symmetrical. Tracks under a straight skirt, chamfered edges, a
wide cabin in front and a flat deck behind it. No hole goes through it. It looks made in
a factory, like the next one in the row.

```
 from its right side, nose >          from the front
 2.0               ######                    ########
 1.5  ######################               ############
 1.0 ########################              ############
 0.5  TTTTTTTTTTTTTTTTTTTTTT               TTT      TTT
```

**Its extension: a raised frame** on the rear deck: four equal posts and a flat top, in
the middle of the width. It turns a low box into a stepped shape, higher than the cabin,
so that what stands on it sees over the cabin.

### Told apart without colour

| | Buggy | Carrier |
| --- | --- | --- |
| Outline | broken, with holes | closed, straight |
| Symmetry | none, and the extension adds to it | full, and the extension respects it |
| Grows | sideways | upwards |
| Joins | tubes, collars, thick weld beads in sight | flanges and bolts in a row, a collar at every foot |
| Plates | cut from something else, no two alike, overlapping | pressed, all alike, one gap between them |

## The four moments

### 1. The base

The machine as it came in, standing on the floor, with contact shadow and dust. It is
the picture that moment 4 must give back.

- Slots that are taken show their part. Free slots show the **mount point**, the same on
  every machine: a square plate of one cube, 0.5 m, with a raised pale rim.
- Places where an extension can go are **not** marked yet: nothing suggests a hole in a
  machine that is whole.

### 2. The preview

The player points at the extension. It appears on the machine where it would be, with
the slot it opens. Nothing has been bought.

```
 buggy, from the front                carrier, from its right side
                                     3.0      SS
 2.0          ......                 2.5    ++++++
 1.5   SS   OO......OO               2.0    +....+      ######
 1.0   +++++OO######OO               1.5  ######################
 0.5        OO##..##OO               1.0 ########################
                                     0.5  TTTTTTTTTTTTTTTTTTTTTT
```

How one sees that it is virtual, in this order, so that colour is never the only sign:

1. **It has no weight.** It casts no shadow, and the machine does not move on its
   suspension.
2. **It is clear,** like thin smoked glass, and the machine behind stays visible.
3. **Its edges are pale and broken,** a dashed line.
4. Its tint is the cold white of the player's lamps. Green and red stay what they are in
   the workshop: it can or it cannot be mounted.

- The free slot on it is the same square plate as in moment 1, also clear, with the slot
  marker of the screens above it.
- **One preview at a time.** Pointing at something else replaces it; pointing at nothing
  takes it away. When two parts are compared, the machine shows the one
  pointed at, and the screens show both.
- **If the scrap is not enough,** the shape is still shown, since one wants to know what
  to save for; the screens say how much is missing. It is not red: red means that it
  does not fit.
- The cost is on the screens, never written on the machine.

### 3. Modules and plates mounted

Three presses, each one a picture of its own:

- **3a, the extension.** It becomes solid: shadow, dust, the same greys as the frame.
  The free slot stays.
- **3b, the module.** A gun taken from the **other** faction, so that one sees at once
  whose it was: blue, grey and square on the buggy; ochre, red primer and patched on the
  carrier.
- **3c, the plates.** They go on the new structure only, in the greys of the machine.

```
 buggy, from the front                carrier, from its right side
                                     3.0    GGGGGG
 2.0          ......                 2.5    ######
 1.5  PGGG  OO......OO               2.0    PPPPPP      ######
 1.0  P#####OO######OO               1.5  ######################
 0.5        OO##..##OO               1.0 ########################
                                     0.5  TTTTTTTTTTTTTTTTTTTTTT
```

| | Buggy | Carrier |
| --- | --- | --- |
| Extension | dark grey tubes, fresh weld at the two joints | dark grey posts, a row of bolts at every foot |
| Plates | two: a bent door and a cut piece of road sign without letters, at the outer end, overlapping | four, one on each side of the posts, alike, with a pale chamfer |
| The open shape | stays open: the plates cover the end, the tubes stay in sight | closes: the frame becomes a block, and the outline is solid again |
| Where the eye goes | the blue gun, out on the side | the ochre gun, on top |

- **The join is always visible,** so that one sees what was added and what was there.
- **The mounted part stays on show.** The preview disappears in the same instant, and
  nothing on the machine turns red after a success.
- **The machine settles only if its real weight makes it.** A side load may make the
  buggy lean; the picture shows what the game computes and never invents it.

### 4. Undo of the whole visit

Everything done in the visit goes back, the unlock aside (#445). The machine is
the one of moment 1: same parts, same places, same dirt, same lean. The sketches
are those of the base.

- **The pictures of moment 3, backwards:** 3c, 3b, 3a, 1, one for each press of Undo
  ([Screens](#screens)). Plates, then module, then extension: nothing
  is ever seen hanging without its support.
- **It does not look like damage.** No sparks, smoke, falling pieces or soot: what was
  added turns clear, as in the preview, and is gone in less than half a second.
- The machine does not say that the scrap and the parts are back: the screens do.

## The storyboard in one table

| Moment | Buggy | Carrier | What the player must understand |
| --- | --- | --- | --- |
| 1 | open cage, bare sides | low closed box, empty deck | this is my machine |
| 2 | clear outrigger on the near side, one free slot | clear frame on the deck, one free slot | what I would get, and that I have not paid |
| 3a | solid outrigger | solid frame | I have paid, and there is a new place |
| 3b | blue gun on the side | ochre gun on top | I took this from them |
| 3c | two odd plates at the end | four equal plates, closed block | my addition is protected |
| 4 | as in 1 | as in 1 | nothing was lost |

## Screens

**[Proposed]** by lena. The panel is the same for both machines; only the names
change. The names of the guns and the slots listed are placeholders for these two
shapes. The owner chose Unreal after the first draft (#399): these screens do not
depend on the engine, and "today" means the Godot game, now the reference.

| On screen | Buggy | Carrier |
| --- | --- | --- |
| Slots listed on entering | Wheels | Tracks |
| Extension | Side outrigger | Raised frame |
| Gun of 3b | Fortress gun | Scavenger gun |
| Plates of 3c, how many | [..] | [..] |

- Two side columns, each at most a quarter of the width, and a bottom bar. The
  lists of slots and of parts are one above the other, in the left column.
- Pointing shows; **one press on the name mounts or builds** (#384). There is no
  separate Mount button, so a preview is never lost on the way to one. This
  replaces that button in the sketch on #384.
- Over the machine there is only the **slot marker**: a small tag on the slot
  picked or previewed, such as `Gun · empty`.
- English, at least 16 px at 900 lines, on a dark backing. Nothing is told by
  colour or sound alone: the game starts muted.
- `[S]`, `[c]`, `[p]` and `[..]` stand for figures nobody has decided: what an
  extension and its plates cost, weights, and how many slots or plates it has
  (nora, #378). Buying back has its playtest values: 12 and 36 (#445).

### 1. The base

```
 WORKSHOP · Buggy                                                   Scrap [S]
+--------------------+                               +-----------------------+
| SLOTS              |                               | MACHINE               |
| > Wheels     [..]  |                               | Mass             [..] |
|   Extra gun  empty |         (the machine)         | Top speed        [..] |
| REINFORCE          |                               | Acceleration     [..] |
|   Side outrigger   |                               | Centre of mass   [..] |
+--------------------+                               +-----------------------+
            [Undo: nothing yet]                          [Start next fight]
```

- Battered parts are already repaired, free, as today.
- A starting part destroyed in the fight leaves its slot saying
  `destroyed · Buy back 12 scrap`, 36 for the tank's turret or a track, as drawn in
  [A destroyed starting part](#a-destroyed-starting-part).

### 2. The preview

```
 WORKSHOP · Buggy                                                   Scrap [S]
+--------------------+                               +-----------------------+
| SLOTS              |                               | Side outrigger        |
|   Wheels     [..]  |                               | PREVIEW · not bought  |
|   Extra gun  empty |   (machine and clear shape,   | Cost: [c] scrap,      |
| REINFORCE          |    tag: Gun · new)            |   [S] -> [S-c]        |
| > Side outrigger   |                               | Opens: [..] gun slot  |
|                    |                               | Mass        [..] more |
|                    |                               | Top speed  [..] worse |
+--------------------+                               +-----------------------+
            [Undo: nothing yet]                          [Start next fight]
```

- Acceleration and centre of mass follow, as in the comparison of #384.
- Without enough scrap the name looks off and the column reads
  `Needs [c] scrap, you have [S]: [n] missing`. The shape is still shown.

### 3. Modules and plates mounted

```
 WORKSHOP · Buggy                                                 Scrap [S-c]
+--------------------+                               +-----------------------+
| SLOTS              |                               | empty -> Fortress gun |
|   Wheels     [..]  |                               | From: Fortress cities |
|   Extra gun  empty |                               |                       |
| SIDE OUTRIGGER NEW |     (machine, outrigger,      | Damage a second  [..] |
| > Gun       empty  |      clear gun on it,         | Arc              [..] |
|   Plates    empty  |      tag: Gun · empty)        | Mass        [..] more |
|--------------------|                               | Cost: none, from your |
| PARTS FOR: GUN     |                               |       inventory       |
| > Fortress gun [pin]                               |                       |
+--------------------+                               +-----------------------+
            [Undo: build Side outrigger]                 [Start next fight]
```

| | Pressed | Left column after it | Scrap | `Undo` reads |
| --- | --- | --- | --- | --- |
| 3a | the extension's name | the extension has its own group, marked `NEW` | `[S] -> [S-c]` | `Undo: build Side outrigger` |
| 3b | the gun | `Gun: Fortress gun` | unchanged | `Undo: mount Fortress gun` |
| 3c | `Plates` | `Plates: mounted` | `[S-c] -> [S-c-p]` | `Undo: build plates` |

- The origin of a gun is written, not left to its colour.
- The comparison is the one of #384: the slot's part against the pointed one, or
  a pinned part against another that is not mounted, as drawn in
  [Two parts that are not mounted](#two-parts-that-are-not-mounted).
- A slot with nothing that fits says `No part for this slot yet`.
- **[Decided]** A part fits by its category, on either machine (#445).
  **[Proposed]** one that has no slot here is not listed: it is scrap, and the
  panel at the end of the wave says so.
- If the plates come with the extension instead of being bought apart, 3c and
  its cost go away.

### 4. Undo of the whole visit

```
 WORKSHOP · Buggy                                                   Scrap [S]
   (both columns as in moment 1)
            [Undo: nothing yet]                          [Start next fight]
 Back to how you came in · Scrap [S-c-p] -> [S] · Fortress gun back in inventory
                                                         Changes become final
```

- `Undo` covers every action of the visit, until the player leaves. It gives back
  machine, inventory and scrap together, and the line says what came back.
- Each press undoes the last action and names the next one, so an extension is
  never removed with something still on it.
- A part bought back is destroyed again and its scrap returned. The free repair
  is not an action and stays.
- `Start next fight` ends the visit; the line under it warns of that.
- **[Decided]** The unlock chosen as the garage opens is permanent: `Undo` does
  not take it back (#445). **[Proposed]** it is chosen before these screens show,
  the card says `Final: Undo leaves it`, and `Undo` then reads `nothing yet`.

### Two parts that are not mounted

**[Decided]** One part can be pinned, and two that are not mounted compared
(#384, question `ed632267`). `Second gun` is a placeholder, as the other names.

```
 WORKSHOP · Buggy                                                 Scrap [S-c]
+--------------------+                               +-----------------------+
| SLOTS              |                               | COMPARE, not mounted  |
|   Wheels     [..]  |                               | Fortress gun (pinned) |
|   Extra gun  empty |                               |                       |
| SIDE OUTRIGGER     |    (machine, outrigger,       |   -> Second gun       |
| > Gun       empty  |     clear Second gun,         | Damage a shot    [..] |
|   Plates    empty  |     tag: Gun · empty)         | Damage a second  [..] |
|--------------------|                               | Arc              [..] |
| PARTS FOR: GUN     |                               | Mass        [..] more |
|   Fortress gun [pinned]                            | Cost: none, from your |
| > Second gun  [pin]|                               |       inventory       |
+--------------------+                               +-----------------------+
            [Undo: build Side outrigger]                 [Start next fight]
```

**[Proposed]**

- `[pin]` beside a part holds it, and `[pinned]` lets it go. Pinning mounts
  nothing, so `Undo` does not count it. Leaving the slot lets the pin go.
- The figures read from the pinned part to the pointed one, each with better,
  worse or more in words.
- The machine shows the part pointed at. Pressing its name mounts it, as always.

### A destroyed starting part

**[Decided]** Every part the machine started with can be bought back with scrap
(`direction.md`, question `f4acf35a`), for 12, or 36 for the tank's turret and each
track (#445, playtest values). For a wheel the approved design
([`buy-back-wheels-design.md`](buy-back-wheels-design.md)) gives the see-through
grey wheel in its place, the price, **U** to buy, and level 1 on return.

```
 WORKSHOP · Buggy                                                   Scrap [S]
+--------------------+                               +-----------------------+
| SLOTS              |                               | Wheel lost            |
| > Wheels     [..]  |                               | U buy back: 12 scrap  |
|     1 lost         |  (machine, see-through grey   |   [S] -> [S-12]       |
|     [Buy back 12]  |   wheel in its place,         | Comes back at level 1 |
|   Extra gun  empty |                               |                       |
| REINFORCE          |   tag: Wheel · lost)          |                       |
|   Side outrigger   |                               |                       |
+--------------------+                               +-----------------------+
            [Undo: nothing yet]                          [Start next fight]
```

- **[Proposed]** one press on `Buy back` does what **U** does; `Undo` then reads
  `Undo: buy back wheel`. The tag, not the clear look, tells a lost part from a
  preview.
- Without enough scrap: `A wheel needs 12 scrap, you have [S]`.
- **[Decided]** Who cannot pay still gets what it takes to move and fire, paying
  only for what is missing (#445, as relayed from the producer's chat). For a
  vehicle with no wheel the owner had already accepted one wheel for the scrap
  there is ([`buy-back-wheels-design.md`](buy-back-wheels-design.md)).
- **[Proposed]** by nora, in the review of #430, first values. The test for
  "cannot pay": no locomotion, or no gun that fires, is mounted or held, and the
  scrap held plus the value of the parts held is under the price. The garage then
  takes the scrap there is and gives one wheel or one track, and the starting gun;
  the gun goes in its own place if that can still hold it, otherwise in the extra
  one. While the machine cannot move or has no gun, scrap pays only for that.
- **[Proposed]** On the screen, the button then reads `Buy back with your [S]`,
  and the other actions that cost look off and say `First: move and fire`.
- The other starting parts get the same row and see-through shape.

### One button

How far `Undo` reaches is decided: everything done in the visit but the unlock
(#445), until the player leaves (`projects/scrap-arena/direction.md`, question
`48e3af22`, choice A).
**[Decided]** Each press undoes one action, and there is no second `Undo all`
button. Lena asked on the department's Discord (question `baefd695`): «Garage:
Annulla torna indietro un'azione per volta, fino a come sei entrato. Vuoi anche
un pulsante «Undo all», che torna all'inizio con una sola pressione? A) no
(consigliato: un tocco sbagliato costa una sola azione, e non c'è un ripeti);
B) sì. A o B?» The owner answered, 2027-01-01: «A ovviamente», as recorded
[on #384](https://github.com/BadswormWorkspace/Workspace/issues/384#issuecomment-8286743899).
One action for each press was stated in the question, and the answer keeps it.

### Not drawn here

Saving a run, which is decided and waits for the plan of the move to Unreal: a
game closed during a fight reopens at the start of that fight (#445). Nor are the
slots the two machines have beyond these. What is heard and outlined for each
press is in `garage-feedback-cues.md` (#421).

## Checks, when pictures exist

None of these has been made. They are for whoever draws or renders it, once it is
allowed.

- [ ] In every moment the camera, the floor and the light are the same: laid one over the
      other, only what was added changes.
- [ ] Moment 4 laid over moment 1 shows no difference on the machine.
- [ ] In black silhouette the two machines are told apart, and so are moments 1 and 3.
- [ ] Without colour, moment 2 is not taken for 3a.
- [ ] The gun's faction is told at the size it has on the screen.
- [ ] No part hangs, crosses another or touches a wheel. The outrigger clears the front
      wheel at full steer and the rear one at full travel; the gun on the carrier clears
      the cabin as it turns. The steering part needs a new model: the front wheels of the
      trailer's buggy do not steer (mira-artist).
- [ ] No letters, marks or emblem; no shape taken from an existing work.
- [ ] Nothing is under a panel, in any moment.
