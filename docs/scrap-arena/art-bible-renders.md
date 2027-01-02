# Scrap Arena: making a photorealistic render

Issue #407, astra, 2027-01-01. A working guide to the [Art Bible](art-bible.md), for
whoever makes renders and for the night shift.

**[Approved]** The owner's render preset of 2027-01-01, recorded in
`projects/scrap-arena/direction.md` (pull request #397):

> Photorealistic industrial hard-surface 3D render, physically based materials,
> realistic HDRI environment lighting, global illumination, soft bounced light, subtle
> ambient occlusion and contact shadows, accurate metallic reflections, varied surface
> roughness, fine micro-scratches, restrained edge wear, realistic exposure, filmic tone
> mapping, natural color grading, believable scale. No plastic toy look, no excessive
> glow, no uniform rust.

The rest of this page is **[Proposed]**: how to get there and how to tell that we did.
Two renders made with it are **accepted by the owner for their look**, both on
2027-01-01: the three light modules (recorded in #386) and keyframe 4 of the trailer
(recorded in #273). That yes is for the two pictures: it does not approve the rules below.
What is not proven is [at the end](#state-on-2027-01-01-and-what-is-not-proven). The
numbers are starting values. What each tool controls, and several of those values, come
from silas's draft for #380.

It covers pictures of materials, light and invented machines. It is not a way to design
or test a real weapon, and it changes nothing in the Godot game, which is frozen (#399).

## Say which kind of picture it is

Each picture carries one of these names in its title and in its file name. Calling a
study a render is the quickest way to approve something nobody can build.

| Name | Made with | What it can decide | What it cannot |
| --- | --- | --- | --- |
| **Sketch** | Pencil, brush, a grey 3D blockout | Outline, proportions, idea | Materials, light |
| **Concept** | Paint-over, or a picture from an image model | Mood, colours, direction | Shape, number of parts, size: another view would not agree |
| **Render study** | An image model imitating a render | The finish to aim for | Anything about a model: there is no model behind it |
| **Render** | A 3D model, its materials, computed light | Shape, materials, light, several views of one object | How it looks or runs in the game |
| **Capture** | The running game | How it looks in play | |

- A render goes back to one scene file. If nobody can open the scene and turn the
  camera, it is not a render.
- A render retouched by an image model becomes a concept, unless a check shows that
  outline and parts did not change (the method is in #380).
- The owner's two reference pictures are a concept and a render study. They set the
  finish. Their shapes are not copied and they are not published.

## Before the render

1. **The shape is coherent and the art director has approved it**, from front, side and
   three-quarter views in plain grey. Nothing floats or crosses, wheels, tracks and limbs
   are counted, the weight rests on the ground. Look at it open and lit as well as closed:
   realistic light showed two crossings that black had hidden on the first boards.
2. **One unit is one metre**, and something of known size is in the scene: a door, a
   drum, a person's height.
3. **Every part has a material** from the table below. No part is left on a default.
4. **There is a window for it.** This page sets no rule on the owner's machine: what
   holds is in `projects/scrap-arena/direction.md`, "the quality of the renders". A
   proposal only: otto-producer opens each window, and one render runs at a time.

## Materials

At any point a surface is metal or it is not. "Half metal" in the Art Bible's
[Surfaces](art-bible.md#surfaces) means that half of the **area** is bare, and that is
drawn with a mask. Gloss is a range, never one number.

| Material | Metal | Roughness, from worn smooth to dull | Tell-tale |
| --- | --- | --- | --- |
| Painted plate | 0 | .35 to .60 | Wide soft highlight; a thin step where the paint ends |
| Bare or rubbed steel | 1 | .25 to .45 | Reflects the room, stretched along the brushing |
| Old iron, oxide | 0 | .60 to .80 | Brown black, no reflection |
| Rust | 0 | .70 to .90 | Rough to the eye; only where water stays |
| The rod of a ram | 1 | .10 to .20 | The only mirror |
| Copper | 1 | .25 to .45 | Warm reflection, dull in the creases |
| Martian ceramic | 0 | .35 to .55 | Narrow highlight along the curve, pale chips, no metal under it |
| Rubber | 0 | .75 to .90 | Almost no highlight, dusty |
| Canvas, hoses | 0 | .60 to .80 | Soft edge between light and shade |
| Glass | 0 | .05 to .20 | Dark, with the surroundings in it |
| Dust, over any of them | 0 | about .90 | On top faces and near the ground |

- The Martian range is glossier than the .62 of the Art Bible, which comes from models
  made for a drawn look. The two accepted renders use .34 and .42 as the middle value.
  Which one the Art Bible takes is still to be settled.
- **Colour comes from the [palette](art-bible.md#colour)** and holds no light or shadow.
  Wear and dust shift it: keep them within the limits the Art Bible gives.
- **Each material is told from the next with the colour removed.** If a grey copy of the
  picture turns paint, iron and rubber into one thing, the gloss is wrong.

## Wear and scale

Small marks tell the size of an object better than anything else. They keep their real
size on a small machine and on a large one.

| Mark | Real size | Where |
| --- | --- | --- |
| Hairline scratch | under 1 mm wide | In patches, along the way a thing slides or is cleaned |
| Paint chip | 2 to 30 mm | Edges, handles, feet, around a hinge |
| Rounding of a sharp edge | 2 to 8 mm | Everywhere: no real edge is perfectly sharp |
| Chamfer of a plate | from 30 mm, for new models | The pale edge that replaces the outline |
| Drip or run | 5 to 20 mm wide | Under a bolt, a chip, a joint |

- **A fracture is fresh on the broken faces only.** The old skin of a block keeps its
  colour and its dirt.
- **Every mark has a cause** that can be named. A mark without one is removed.
- **Most of a plate is calm.** One or two worn places for each machine.
- **Rust is local.** The Martians have none.

## Light

1. **Surroundings first.** An HDRI, or a built room, lights the whole scene and is what
   metal reflects. Against an empty grey world metal looks like plastic.
2. **One main light with a direction**, sun or window, so that the shadow on the ground
   has a side. Lights added only to show a part are kept weak.
3. **The light bounces.** It is computed, so the floor colours the underside. Do not fill
   the shadows with a lamp from below.
4. **Contact shadow under every support.** In a path-traced render the dark in the
   creases comes by itself: do not lay an occlusion pass over it, or it is there twice.
5. **Lamps are small and have depth.** A bulb, a bowl or a throat behind it, glass in
   front; a flat disc of light looks painted. A lamp lights what is beside it and does not
   hide its own shape. No added halo.
6. **The light belongs to a place** of the Art Bible, on Earth or on Mars. All views of a
   set share it.

The environment maps that come with Blender need no download and are CC0 by their licence
file. They are small: good for light and reflections, too soft to be seen as a
background. `interior` is a hotel room, so check what a large smooth plate reflects.

## Camera, exposure, colour

- A lens of 50 to 70 mm, from the height of a person. A wide lens close up makes a machine
  look like a toy; so does a strong blur behind it.
- **Filmic tone mapping**: AgX in Blender. Set the light first, then only the exposure.
  The same exposure for all views of a set.
- No pure white except a lamp or a spark of sun on metal; no pure black except a deep
  opening.
- Natural grading: no tint over the whole picture, no added sharpness, no ink outline.
- **Several views are one scene where only the camera moves.** Same model, materials,
  light and exposure.

## Starting values in Blender

Cycles; 256 samples for a final still and about 64 for a trial; denoised; at least 8
bounces; AgX with the look `AgX - Medium High Contrast`, exposure 0. A denoiser can wipe
out hairline scratches: compare a detail with and without it.

## Image models and the night shift

An image model is steered by words. It does not compute light, does not hold a shape from
one picture to the next, and does not know a size. So:

- The night shift runs image, video and mesh models. What it makes from the preset is a
  **concept** or a **render study**. A Blender render is run by hand, in a window.
- `flux1-schnell` as we run it has no negative text: leave out the sentence that starts
  with "No", and describe what is wanted instead (not tested).
- `wan2.2` takes a negative text: "plastic toy, excessive glow, uniform rust" goes there
  (these words are not tested).
- `trellis2` reads only a picture. Give it one whole object in soft, neutral light: strong
  light is expected to end up painted into the colour (not tested).
- No trailer clip starts from a keyframe the owner has not accepted. Since 2027-01-02 none
  starts at all: the trailer is suspended (#271, as relayed).

## Approval

The maker never approves their own render. Each step starts when the one before has
passed; a "no" sends the picture back with the place marked on it.

| Step | Who | Question |
| --- | --- | --- |
| 1. Shape | astra | Is the grey model coherent in all views, and does it follow its faction? |
| 2. Trial | the maker | Does one small render pass the list below? |
| 3. Physical sense | silas-3d | Do weight, contact, joints, size and materials make sense? |
| 4. Views and facts | quinn-qa | Is it the same object everywhere, and does the receipt match the picture? |
| 5. Art direction | astra | Is it the preset, the place and the faction? |
| 6. Decision | the owner | Yes or no, on one picture before a whole set |

When astra is the maker, mira-artist takes steps 1 and 5. When silas is, mira takes
step 3.

**The list.** Every answer is yes or no, and a "no" names a place in the picture.

- [ ] The title says which kind of picture it is.
- [ ] Every support touches the ground and has its own contact shadow.
- [ ] Nothing floats, crosses or bends that should not; the parts are the ones counted
      on the model.
- [ ] In a grey copy paint, metal, rubber and glass are still told apart.
- [ ] Metal reflects something that is in the surroundings.
- [ ] Gloss changes inside each large plate.
- [ ] Every scratch, chip and rust stain has a cause; most of the surface is calm.
- [ ] The size can be guessed from the picture alone, and the guess is right.
- [ ] Light and shadows come from one direction and agree in all views.
- [ ] No lamp hides a shape; no large area is pure white or pure black.
- [ ] It does not look like a toy, and it was compared with the owner's reference side by
      side.
- [ ] The faction is recognised without its name.
- [ ] No lettering, mark, person or design that belongs to someone else.

A check that was not made is written as "not made". It is never counted as passed.

## Receipt: how someone else repeats it

One text file beside the picture, in the private job folder:

- issue, date, maker, kind of picture, state (trial, in review, accepted, refused);
- scene or script, with its SHA-256, and the exact command;
- version of Blender, or model, seed and text for an image model;
- samples, bounces, size, denoiser, graphics card or processor;
- environment map by name, its strength and turn; the main light; exposure and look;
- camera: position, aim and lens for each view;
- the name of every picture that is handed over, page and small copy included, with its
  SHA-256, and who checked it, with the answers.

The test of a receipt: another person runs the command and sees the same picture. Small
differences of noise between two machines are expected and not measured.

Git carries the recipe, never the picture, the model or a local path. Earlier versions
are kept: a new one gets a new name.

## State on 2027-01-01, and what is not proven

Two subjects were rendered with this guide: the light modules of the three factions
(#386) and keyframe 4 of the trailer (#273). silas-3d and quinn-qa reviewed them and
asked for changes; the pictures were made again. **The owner accepted the look of both**,
in astra's chat, with one «si» to a question on the two; the words are in the comments of
#386 and #273. That decides the look only. Each single idea on the #386 boards, and
keyframes 1 to 3 in this finish, are still to be shown.

Made on the modules, on the version the owner accepted:

- the check for loose parts, with the rounder shapes and the small fittings: it passes,
  and it finds the faults planted to try it;
- the grey copy: ceramic, paint, iron, floor and glass stay apart;
- the comparison side by side with the owner's reference: ours is **still behind** on
  fine wear, floor and room.

Not made, or not tested, so far:

- [ ] the grey copy and the comparison with the reference on the keyframe;
- [ ] reading a module at 25 m in this finish;
- [ ] recognising the faction without its name, by two people who do not know the work;
- [ ] repeating a render from its receipt, by another person or on another machine;
- [ ] the same light and exposure compared over a whole set of views;
- [ ] a photographed HDRI as the main light: the modules stand in a built room with a
      Blender map as a weak fill, the keyframe under a computed sky;
- [ ] every word meant for an image model, and how any of this looks or what it costs in
      a game.

What these renders teach replaces the starting values on this page.
