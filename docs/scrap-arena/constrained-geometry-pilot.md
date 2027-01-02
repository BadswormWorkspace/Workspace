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
  mask. It is **not** FLUX 3 Image Klein, the candidate in the body of #380, whose licence differs.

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

mira-artist prepares, from that one scene and for each view: the picture, **depth, normals,
an index for each part**, a mask of the whole machine and one for each material. In models
built from cubes the objects are the cubes: the index must be set by part, or the count
below means nothing.

**Small first.** The three-quarter view only. The other two start if it passes the gate.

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
neither of them judges.

| # | Check | Passes when |
| --- | --- | --- |
| 1 | **Outline** | laid over the model's mask, no piece is added, lost or moved. The limit in pixels is set on the first day, from A against its own mask and from a picture spoiled on purpose; until then the eye decides and the sheet says so |
| 2 | **Parts** | wheels, arms, lamps, hooks and openings match a list written *before* from the model |
| 3 | **Outside the mask** | the change is no larger than the model's own noise, checked before the background is put back |
| 4 | **Nothing invented** | no lettering, signature, mark, person or extra object |
| 5 | **Same machine** | each part has the same colour, wear and marks in all views |
| 6 | **Contact** | every support touches the ground with its own shadow, on the side the light asks for |
| 7 | **Materials** | the list of the [render guide](art-bible-renders.md#approval), reflections included |

**The noise for check 3.** B and C encode and decode the whole picture, which is expected to
move every pixel a little even where nothing was asked. So A's picture is first passed
through each model's encoder and decoder alone, and the difference is the limit for that
model. Checking only after the background is put back would hide the change.

Cutting the machine out of a generated picture has an error of its own: it is measured on
A first, where the true mask is known. Time and peak memory are recorded for every try, as
facts and not as a pass.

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
  `downloaded` has finished; nobody has judged it.
- silas's explanation, not tested: no job found gives the model a depth or edge guide, and
  many start from words alone, so nothing holds the shape.

## Before it can start

- [ ] mira-artist has the scene and its passes; the list of parts is written.
- [ ] otto-producer opens a window for A.
- [ ] After A, and only if it is wanted: the owner's yes to the download for B.

Apart from these, and not a reason to wait: the owner says which renders were deformed.

No picture, model, weight or local path goes to GitHub. Receipts follow the render guide.

[sdxl]: https://huggingface.co/stabilityai/stable-diffusion-xl-base-1.0
[union]: https://huggingface.co/xinsir/controlnet-union-sdxl-1.0
[klein]: https://huggingface.co/black-forest-labs/FLUX.2-klein-4B
[comfy]: https://docs.comfy.org/tutorials/flux/flux-2-klein
