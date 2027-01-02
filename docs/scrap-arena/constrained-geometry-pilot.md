# Scrap Arena: a pilot with the geometry held fixed

Issue #380, astra, 2027-01-02, led by silas-3d. **Stopped on 2027-01-02:** the gate did
not hold, so B and C never ran. See [the result](#the-result). The rest of the page is the
plan as it was tried, kept as a record.
This page opens no window. Everything is **[Proposed]** unless it says otherwise. A fictional
machine, without its gun; appearance only.

**The question.** When an image model is given our 3D model, does the picture gain enough
over the plain Blender render to be worth it, with every shape and part left as it was?

**What is decided and what is not.** The owner chose the *look*: the words quoted in
[the render guide](art-bible-renders.md). The render settings are **not approved**: silas's
Blender values are a draft, and the values in the guide are starting points.

## The result

**A** is the plain Blender render of our 3D model. **B** and **C** are two ways of giving that
picture to an image model. Before them, the checks that would judge them were tried on A, as
[planned](#the-gate): two batches of mixed pictures, some spoiled on purpose, judged blind.

Check 1 asks whether the machine's edge stays on the line of the model: nowhere more than
3 pixels off it for more than 20 pixels of its length. (The plan below keeps the starting
value, 5; it was set to 3 before the first batch.) **Judged by eye, it held in no view in
either batch.** It had to hold in two, so the pilot stops.

**The eye worked alone.** The plan gives check 1 a measured signal that says where to look
first. In both batches that column was left empty, by astra's decision, to try the eye by
itself. So this does not say how the eye would do with the signal.

| View | First batch: spoiled pictures found | Second batch: spoiled pictures found | Holds |
| --- | --- | --- | --- |
| Front | 0 of 2 | 1 of 2 | no |
| Side | 2 of 5 | 2 of 5 | no |
| Three quarters | 2 of 5 | 1 of 5 | no |

No clean picture was refused, and the equal pairs got equal answers.

- **Between the batches** the sheet changed: the outline was straightened into strips instead
  of cut into tiles, the shadows were lifted in both strips alike, and the wording was widened
  to cases without a clear step. The limit and the least numbers did not change.
- **Five of the faults missed in the second batch are plain to see** on the pages that were
  judged, for silas, who knew where they were. The second batch was read in about seven
  minutes, mostly without enlarging. Whether that is the cause is not known.
- **From the front a wheel 5% shorter is not seen by eye.** This is silas's own look, not the
  blind trial. In the model's mask the outline
  does move past the limit, but the wheel sits behind the rails at the front, dark on dark,
  and the picture shows next to nothing. No picture with that fault was put among the front
  views. Whether a check that measures would find it in a made picture was not tried.
- The other checks were not judged.
- The judge's answers are two files kept outside the repository, SHA-256 beginning
  `e20ee922941cc470` and `59a6260f767969eb`.

**What it says, and what it does not.** With the eye alone we cannot promise that a picture made
by an image model kept the shape of our 3D model. It says nothing about whether B or C are
better or worse than A, nor about how often they would change the shape.

**What should follow.** A proposal by astra, not decided:

- Pictures that must show a given machine should be rendered directly from its 3D model. The
  renderer does not redraw the shape, so this check would not be needed for it.
- Work on A's materials should come next, in Blender, in a window of its own. This comes from
  astra's own look at A, not from the trial, which judged neither contact nor materials: the
  machine sits well on the ground, its materials are too even and reflect too little. The
  trial does not accept A.
- B or C should be tried again only with another way of checking the shape, as a new trial,
  and not with these limits loosened.

## Three ways, one scene

| | How | Needs | State |
| --- | --- | --- | --- |
| **A** | Blender Cycles renders the model directly | nothing new | pictures fixed as the base, not accepted by the owner |
| **B** | SDXL base starts **from A's picture** (image to image), with a ControlNet (union) holding A's depth and edges | 9.45 GB of files: 6.94 + 2.51 | never run |
| **C** | FLUX.2 Klein 4B edits A's picture; from the second view on, the first view that passed is a second reference | 12.45 GB of files: 4.07 + 8.04 + 0.34 | never run |

Depth and edges alone carry no light: without A's picture as the start, B would invent its
own. Sizes, licences and memory were read by silas on the makers' pages, not tried:

- **B** is under [CreativeML Open RAIL++-M][sdxl] (it has use restrictions) and
  [Apache 2.0][union]. Its memory use is not stated for the pair.
- **C** is under [Apache 2.0][klein]. The model page says about 13 GB of memory, the
  [ComfyUI guide][comfy] 8.4 GB on a larger card; ours has 12 GB. The model page names no
  mask. It is **not** FLUX 3 Image Klein, the candidate in the body of #380, whose licence
  differs.

**Order: A, then B, then C.** A alone may be enough. B comes before C because it is the one
with an explicit hold on the shape; that is silas's judgement from the documents, not a
test. The files of B and C were fetched on a yes of the owner that the producer
[relays in #380][state]. That yes is for the files: it accepts no result and no use in
production.

## What stays the same

| Fixed | How |
| --- | --- |
| Model | the locomotive of #77 with its gun taken off; one file, its SHA-256 in the receipt. **Chosen by otto-producer for this trial, not by the owner** |
| Views | front, side, three quarters. Camera and light stay; **the machine turns on the spot**, so every view is lit from the same side. The render guide moves the camera instead: the two are not mixed |
| Camera | one lens, 50 mm, the short end of what the guide asks; one size for A, B and C, both sides a multiple of 16 (1280 by 800 proposed; the multiple is expected, not verified) |
| Light | one room, one main light, one exposure. The main light reaches the ground **under the wheels**, or there is no contact shadow to judge. B and C receive the light in A's picture and must not move it |
| Words | the text below, the same for B and C; A uses none |
| Tries | the same four seeds for B and for C, chosen before. All are kept and counted; no picking the lucky one |

mira-artist prepares, from that one scene and for each view, files that match pixel for pixel:

- the picture;
- **depth** in metres and **normals**, as floating-point EXR (the empty background comes out
  as a huge depth: the mask says where it is);
- an **index for each part** and for each material, with hard edges, for counting and
  sampling;
- **masks** of the whole machine and of each material, from Cryptomatte, whose soft edges
  follow the picture's. Check 1 takes the edge at half cover.

The index is set on the source scene, where parts are separate objects; in an exported model
built from cubes the part is lost. **A part is what a person would name**: a wheel is one,
with its tyre, spokes and bolts. The list groups the objects that way and says how many
pieces a part has. It holds no pixel counts, which change at every render and would change
its hash. silas-3d makes B's depth and edge pictures from the EXR files and writes down the
near and far distance and the edge settings.

**Small first.** A makes all three views, which the gate needs to be tried. B and C start
from the three-quarter view only; the other two follow if it passes.

## The words: finish only

The finish text never names a part, a number, a shape, a pose, a camera or a place: those
come from the model. No artist, brand, film or game is named. Not tested.

> Surface finish only. Worn ochre paint over red primer, bare steel where edges rub, dark
> old iron, dull dusty rubber, clear glass. Uneven gloss inside each plate, fine scratches,
> small paint chips with a cause, rust only in chips and creases. Photorealistic, physically
> based materials, soft bounced light, contact shadows, natural colours.

- **C**, which takes an instruction, has this in front: "Keep every outline, part, position,
  framing, light direction and shadow of the first image. Change only the surface finish."
- **B**, which takes a negative text: "extra parts, missing parts, text, signature, logo,
  plastic toy, strong glow, uniform rust, drawn outline".
- Strength and guidance are set once on the first view, written down, then left alone.

## The gate

In this order; the first "no" stops the picture. **A goes through it too.** quinn-qa
decides 1 to 5, astra 6 and 7. silas-3d runs the tries and mira-artist makes the scene, so
neither of them judges. silas also runs the scripts that measure and keeps their record:
script and its SHA-256, pictures and their SHA-256, numbers, limits. quinn-qa reads that
record and looks at the pictures, and runs no model. **Where a number is called a signal, it
only says where to look first: a person decides.** Quiet signal and the eye says no: it is a
no. Loud signal and the eye says yes: it passes, and the sheet says what was seen there.

1, 2 and 4 look at the picture **as the model made it**; the others at the **finished** one,
where everything outside the machine's mask has been put back from A.

| # | Check | Kind | Passes when |
| --- | --- | --- | --- |
| 1 | **Outline** | by eye, with a measured signal | the machine's edge stays on the line of the model's mask, in every tile: nowhere more than 5 pixels off it for more than 20 pixels of its length |
| 2 | **Parts** | by eye, with a count | every part on the list is seen inside its own outline, and nowhere else; the count is written for each part and view |
| 3 | **The join** | by eye, after a script | along the machine's edge there is no halo, cut, doubled line or jump in light |
| 4 | **Nothing invented** | by eye | no tile has lettering, a signature, a mark, a person or an object that A does not have |
| 5 | **Same machine** | brightness measured; colour and marks by eye, with a measured signal | the views agree in brightness; each part has the same colour in two views; marks: see below |
| 6 | **Contact** | by eye | every support meets the ground, and its underside and dark side agree with the shadow it stands on |
| 7 | **Materials** | by eye | the list of the [render guide](art-bible-renders.md#approval), reflections included |

- **1, how to look.** The outline of the model's mask is drawn as a thin line over the
  picture, and followed at full size in the tiles of a 4 by 4 grid, in all three views.
  Where the edge leaves the line, the distance is measured on the picture. Gaps between
  parts count as edges.
- **1, the signal.** In the side and the three-quarter view only. A script cuts the machine
  out of the picture and out of A. In each tile, the largest distance between the two
  outlines, both ways and at half cover, is compared with A's own error there plus 2 pixels.
  Where it is larger, quinn-qa looks at the place again and writes what is there. A quiet
  signal proves nothing: many tiles cannot be measured.
- **1, which tiles have a signal.** Those whose limit is smaller than the shift a 5% shorter
  support makes there, measured the same way. A tile without a support takes the smallest
  shift of its view, counted only where a perfect cut-out would move. The others are written
  as "by eye only" before the first try.
- **2, the list.** Written from the model before any try, with its SHA-256 in the sheet. A
  part counts in a view when its index covers at least 100 pixels there. The outline of each
  part, from its index, is drawn over the picture: the sheet says for each part and view
  "inside", "moved" or "missing", and only "inside" passes. A part that no view shows is
  "not made", by name.
- **3, how to look.** First a script confirms that the finished picture is equal to A beyond
  2 pixels from the mask. That only proves that our script put the background back: it says
  nothing about the model, and a difference is mended, not judged. Then the edge is followed
  at full size, tile by tile as in 4.
- **4, how to look.** The same tiles, each seen at full size beside the same tile of A. The
  sheet has one answer for each tile, and the place of every "yes".
- **5, brightness, measured.** One factor for each view brings the machine to A's
  brightness, in linear values, from the median of the pixels that A's part index gives to
  any part, less the lamps and their glass. The factors of two views may differ by a tenth
  at most. A smaller change of a whole view passes, on purpose: it is not hidden, because the
  factors are written in the sheet.
- **5, colour, by eye.** For each part seen in two views, its two patches are put above the
  same two patches of A, after that factor. The question is one: **between the two views,
  does this part change as it does in A?** "Same": any change of hue, or from light to
  shade, is also there in A, in the same direction. "Different": one patch has another hue,
  or is clearly lighter or darker, and A has no such change. One "different" is a "no". The
  signal: each part's middle colour in CIELAB, minus the same in A; where two views differ
  by more than 5 (ΔE76), the part is looked at first.
- **5, marks.** By eye, on the tiles of 4. A model makes its own marks at every try, so what
  is fixed beforehand is **where to look**: up to three places for each part, each in sight
  in two views, written and hashed with the list of parts. A place is a point on the surface
  of the model, in the **machine's own** coordinates; the turn and place of the machine in
  each view, with the camera, make it a pixel, so it is the same point everywhere. For each
  place the sheet says what is seen in one view and "same", "different" or "out of sight"
  for the other. One "different" is a "no".
- **5, what cannot be compared.** A part with no place in sight in two views is written as
  "not made", by name. With one view only, the whole of 5 is "not made".
- **6, whose shadow it is.** In the finished picture the ground, and the shadow on it, are
  A's. So 6 judges whether the machine sits on that shadow, and gives B and C no credit for
  it. The shadow a model draws by itself is looked at on its own picture and written down.

**The gate is tried before it is used.** Pictures spoiled on purpose must fail:

- 1: a support shortened by 5%, and, in another picture, a part of the body moved sideways by
  as much;
- 2: a lamp removed, and, in another picture, a part of the body;
- 3: on the finished picture, the 1 to 2 pixels around the mask made paler, which putting the
  background back does not reach; and, for the script, one patch changed farther out;
- 4: a signature added, and, in another picture, an object that A does not have;
- 5: a part recoloured in one view, twice, on two parts; and a mark wiped from one of the
  places.

mira-artist makes those of 1 and 2 in the scene: a retouched picture has faults of its own.
Each fault must first be visible at full size to silas-3d; if not, it is made stronger, and the
sheet says how strong.

**The trial is blind.** silas mixes the pictures, once, with clean copies of A, and keeps
the key. One picture may hold the faults of several checks, and counts as clean for the
others. quinn-qa is not told which are spoiled or how many, only the least numbers below,
and answers every check for each picture by its number.

**The least numbers, for each view and each check**, with the real ones written by silas in the
key before mixing:

- two pictures with its fault, in sight in that view;
- four without it, and two of these are the same file, as an equal pair.

For the colour of 5, the unit is a pair of views and not a picture: two pairs with a recoloured
part, four without, and two of these equal. A pair is refused when one of its parts is
"different".

**When a check may be used**, for each view (for 5, each pair of views), fixed before the
trial:

- every picture with its fault is found;
- of those without it, at most one in four is refused: with four, one;
- the equal pair gets the same answer.

A check that misses this is mended and tried again with a new mix. If it still misses, it is
not used in that view and the sheet says so; check 1 must hold in at least two views, or the
pilot stops here. A result says beside it which checks were not used, and where. quinn-qa
writes the time each try takes: if it is too long, fewer tries are made, never a shorter look.

The 5 and 20 pixels of check 1 and the 2, 5, 100, the tenth and the one in four are starting
values; the first two are set again on the real pictures of the shortened support. Limits,
parts and places are written in the sheet **before the first try of B or C**; if one changes
later, every try is judged again.

**What silas's trial on A showed**, 2027-01-02, and why two numbers became signals:

- **1.** Tiles that could not be measured, among those with an outline: front 7 of 8, side 4
  of 13, three quarters 3 of 12. In the front view the cut-out is not good enough at all.
- **5.** The same change in all views should raise no alarm, and a darker, a lighter or a
  slightly warmer picture did not. A strong warm tint did, on 19 parts of 52. Those alarms
  are false, because the views did agree: the same tint moves a part in full light farther,
  in CIELAB, than the same part in shade. Worked out, not measured, for the ochre of the
  palette (linear .624, .296, .032) with the red times 1.3 and the blue times .6: ΔE76 is
  11.5 at .6 of full light, 7.3 at .15 and 3.9 at .03, with white D65 and no change of
  brightness taken away. One view a fifth or a tenth darker was caught by the factor. **One
  part alone** was often missed: a fifth darker in one view, 4 parts caught of 52.

**How far a model moved the background** is measured on its own picture, before anything is
put back: the middle and the 99th percentile of the difference from A outside the mask, for
each channel. It is recorded and does not stop a picture: that background is thrown away,
and C, which has no mask, would fail before its machine is looked at. Time and peak memory
are recorded too.

**Result.** A way is usable if at least three of its four tries pass on all three views.
Then astra compares it with A without being told which is which; quinn-qa keeps the key and
takes the text that programs write inside the files out of the copies.
**If it is not clearly better than A, A wins**, and nothing is installed for production.
The owner sees one comparison, privately, with the number of failed tries beside it.
**Accepting the result is the owner's decision**: passing the gate only allows the question.

**Video** is outside this pilot. The rule proposed for later: movement is animated in
Blender or Unreal, and generated pictures serve only look and surroundings.

## Night renders not approved

The owner reported many deformed renders from the night queue (relayed in #380 on
2027-01-02). **Which ones is not known yet. The list is empty on purpose: nobody guesses.**

| Job | Defect seen | Said by | Date |
| --- | --- | --- | --- |
| *none identified yet* | | | |

- A row is added only when the owner has pointed at the picture, or a named reviewer has
  written the defect with its place.
- A row means **not approved**: not a reference, not an input for a video or a model. The
  files stay where they are; nothing is deleted.
- An empty list does not mean that the others are approved. A job the queue calls
  `downloaded` has finished: that says nothing about the picture.
- silas's explanation, not tested: no job found gives the model a depth or edge guide, and
  many start from words alone, so nothing holds the shape.

## Before it could start

As it stood when the pilot stopped. What is not ticked was not finished or not confirmed here.

- [x] A is made again with the lens, size and light above, and its parts are listed.
- [ ] The places of the marks are checked by silas-3d; parts and places are hashed.
- [ ] mira-artist makes the spoiled pictures of checks 1 and 2; silas-3d makes the others.
- [ ] otto-producer opens a window. The cut-outs run on the graphics card too (`birefnet`,
      already installed), so trying the gate needs one as well.
- [ ] The gate has failed all the spoiled pictures, which are made from A.
- [x] The files of B and C match the makers' hashes; each has a workflow in writing (silas,
      2027-01-02; no picture was made).

Apart from these, and not a reason to wait: the owner says which renders were deformed.

No picture, model, weight or local path goes to GitHub. Receipts follow the render guide.

[state]: https://github.com/BadswormWorkspace/Workspace/issues/380#issuecomment-8299718431
[sdxl]: https://huggingface.co/stabilityai/stable-diffusion-xl-base-1.0
[union]: https://huggingface.co/xinsir/controlnet-union-sdxl-1.0
[klein]: https://huggingface.co/black-forest-labs/FLUX.2-klein-4B
[comfy]: https://docs.comfy.org/tutorials/flux/flux-2-klein
