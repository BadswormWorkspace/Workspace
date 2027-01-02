# Scrap Arena: a pilot with the geometry held fixed

Issue #380, astra, 2027-01-02, led by silas-3d. **A plan on paper: nothing here has been
rendered, downloaded or run, and this page opens no window.** Everything is
**[Proposed]** unless it says otherwise. A fictional, unarmed machine; appearance only.

**The question.** When an image model is given our 3D model, does the picture gain enough
over the plain Blender render to be worth it, with every shape and part left as it was?

**What is decided and what is not.** The owner chose the *look*: the words quoted in
[the render guide](art-bible-renders.md). The render settings are **not approved**: silas's
Blender values are a draft, and the values in the guide are starting points.

## Three ways, one scene

| | How | Needs | State |
| --- | --- | --- | --- |
| **A** | Blender Cycles renders the model directly | nothing new | can run in a window |
| **B** | SDXL base with a ControlNet (union) guided by A's depth and edges | 9.45 GB to download: 6.94 + 2.51 | proposal |
| **C** | FLUX.2 Klein 4B, edits A's picture from several references | 12.45 GB to download: 4.07 + 8.04 + 0.34 | proposal |

Sizes, licences and memory were read by silas on the makers' pages, not tried:

- **B** is under [CreativeML Open RAIL++-M][sdxl] (it has use restrictions) and
  [Apache 2.0][union]. Its memory use is not stated for the pair.
- **C** is under [Apache 2.0][klein]. The model page says about 13 GB of memory, the
  [ComfyUI guide][comfy] 8.4 GB on a larger card; ours has 12 GB. The model page names no
  mask. It is **not** FLUX 3 Image Klein, the candidate in the body of #380, whose licence
  differs.

**Order: A, then B, then C.** A alone may be enough. B comes before C because it is the one
with an explicit hold on the shape; that is silas's judgement from the documents, not a
test. Each download is the owner's decision, asked one at a time.

## What stays the same

| Fixed | How |
| --- | --- |
| Model | the recovery vehicle of #291, wheeled version; one file, its SHA-256 in the receipt |
| Camera | front, side, three quarters: saved in the scene, same lens, same picture size for A, B and C |
| Light | one scene for all views: surroundings, one main light, exposure. B and C do not compute light; they receive it in A's picture and must not move it |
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

The index is set on the source scene, where parts are separate objects. In an exported model
built from cubes the part is lost, and the count below would mean nothing. One object may
hold several pieces, such as a row of drums: the list says how many.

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
record and looks at the pictures, and runs no model.

1, 2 and 4 look at the picture **as the model made it**; the others at the **finished** one,
where everything outside the machine's mask has been put back from A.

| # | Check | Kind | Passes when |
| --- | --- | --- | --- |
| 1 | **Outline** | measured | the largest distance between the outline cut from the picture and the model's mask is within the limit below |
| 2 | **Parts** | by eye, with a count | every part on the list is seen inside its own outline, and nowhere else; the count is written for each part and view |
| 3 | **The join** | by eye, after a script | along the machine's edge there is no halo, cut, doubled line or jump in light |
| 4 | **Nothing invented** | by eye | no tile has lettering, a signature, a mark, a person or an object that A does not have |
| 5 | **Same machine** | measured, then by eye | colour: each part's shift agrees between views, within 5; marks: see below |
| 6 | **Contact** | by eye | every support touches the ground with its own shadow, on the side the light asks for |
| 7 | **Materials** | by eye | the list of the [render guide](art-bible-renders.md#approval), reflections included |

- **1, the distance.** Both outlines are taken at half cover, holes included. For every pixel
  of each one, the distance to the nearest pixel of the other; the largest of all, in both
  directions, is the number.
- **1, the limit.** The same cut-out is made on A, where the true mask is known. Its largest
  error plus 2 pixels is the limit, one for each view. A thin part that the cut-out loses on
  A, such as a cable, is left out of 1 and named in the sheet, or the limit would grow too
  wide; it is looked at in 2.
- **2, the list.** Written from the model before any try, with its SHA-256 in the sheet. A
  part counts in a view when its index covers at least 100 pixels there. The outline of each
  part, from its index, is drawn over the picture: the sheet says for each part and view
  "inside", "moved" or "missing", and only "inside" passes.
- **3, how to look.** First a script confirms that the finished picture is equal to A beyond
  2 pixels from the mask. That only proves that our script put the background back: it says
  nothing about the model, and a difference is mended, not judged. Then the edge is followed
  at full size, tile by tile as in 4.
- **4, how to look.** The picture is cut in 4 by 4 tiles, each seen at full size beside the
  same tile of A. The sheet has one answer for each tile, and the place of every "yes".
- **5, colour.** For each part seen in two views: the middle (median) colour over its index,
  in CIELAB, minus the same in A. The distance between the shifts of two views (ΔE76) is 5
  at most. Taking A away removes the light, which changes from view to view.
- **5, marks.** By eye, on the tiles of 4. A model makes its own marks at every try, so what
  is fixed beforehand is **where to look**: up to three places for each part, each in sight in
  two views, written and hashed with the list of parts. A place is a point on the surface of
  the model, in the scene's coordinates; the saved camera of each view turns it into a pixel,
  so it is the same point everywhere. For each place the sheet says what is seen in one view
  and "same", "different" or "out of sight" for the other. One "different" is a "no".
- **5, what cannot be compared.** A part with no place in sight in two views is written as
  "not made", by name. With one view only, the whole of 5 is "not made".

**The gate is tried before it is used.** Pictures spoiled on purpose must fail:

- 1: a support shortened by 5%;
- 2: a lamp removed;
- 3: on the finished picture, the 1 to 2 pixels around the mask made paler, which putting the
  background back does not reach; and, for the script, one patch changed farther out;
- 4: a signature added;
- 5: a part recoloured in one view, and a mark wiped from one of the places in another.

Each is first looked at in full size: if the fault cannot be seen, it is made stronger, and
the sheet says how strong. If a spoiled picture passes, that check is mended first. The 2, 5
and 100 are starting values. Limits, parts and places are then written in the sheet **before
the first try of B or C**; if one changes later, every try is judged again.

**How far a model moved the background** is measured on its own picture, before anything is
put back: the middle and the 99th percentile of the difference from A outside the mask, for
each channel. It is recorded and does not stop a picture: that background is thrown away,
and C, which has no mask, would fail before its machine is looked at. Time and peak memory
are recorded too.

**Result.** A way is usable if at least three of its four tries pass on all three views.
Then astra compares it with A without being told which is which; quinn-qa keeps the key.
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

## Before it can start

- [ ] mira-artist has the scene and its passes; the list of parts is written and hashed.
- [ ] otto-producer opens a window for A. The cut-outs run on the graphics card too
      (`birefnet`, already installed), so trying the gate needs a window as well.
- [ ] The gate has failed all the spoiled pictures, which are made from A.
- [ ] After A, and only if it is wanted: the owner's yes to the download for B.

Apart from these, and not a reason to wait: the owner says which renders were deformed.

No picture, model, weight or local path goes to GitHub. Receipts follow the render guide.

[sdxl]: https://huggingface.co/stabilityai/stable-diffusion-xl-base-1.0
[union]: https://huggingface.co/xinsir/controlnet-union-sdxl-1.0
[klein]: https://huggingface.co/black-forest-labs/FLUX.2-klein-4B
[comfy]: https://docs.comfy.org/tutorials/flux/flux-2-klein
