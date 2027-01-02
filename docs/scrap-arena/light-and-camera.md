# Scrap Arena: light and camera for a render

Issue #380, astra, 2027-01-02. **Nothing on this page has been rendered as a preset, and
nothing is approved.** The owner chose only the look, quoted in the
[render guide](art-bible-renders.md), whose sections on light and camera this page extends.
Everything is **[Proposed]**. "New" marks a starting value, not tried. "Used" marks a value
from a script rendered for another picture, listed in
[where the used values come from](#where-the-used-values-come-from): not approved either.

The pilot of #380 (its page is in #512) starts in the room built for #386. These two presets
do not change it: they are the next thing to try.

**L** is the longest side of the machine. Directions are seen from above, measured from the
line between the machine and the camera.

## Two presets

Model, materials, camera, picture size and Cycles settings are **identical** in both. Only
light, surroundings and ground change.

| | Neutral studio | Outdoor | From |
| --- | --- | --- | --- |
| For | judging shape and material | judging the same material under sun and sky | |
| Main light | one square area lamp, white | one sun, colour 1, .84, .64 | new; colour used (hero) |
| Direction | 60° to the left, 45° high | 60° to the left, 30° high | new; 30° high used (hero) |
| Size | side 1 L, at 4 L from the centre (14° wide) | 0.5° | new; .69° used (hero, boards) |
| Fill | two pale panels, 2 L by 1 L, equally bright, at 2 L: one above, one on the right | computed sky (Sky Texture) | new |
| Grey card with the main light off | a third of the full reading | a fifth | new |
| Ground | matte grey, reflects .18 | worn asphalt, .08 to .10 | new |
| Behind | floor curving up, reads .12 | low pale ruins far off, sky | new |
| Haze | none | none at first; then .0014 | .0014 used (boards); .0027 used (hero) |

- **Studio, avoid:** an empty grey world (metal looks like plastic), a second lamp with its
  own shadow, a white floor, a lamp from below.
- **A lamp too near** burns the closest faces: in the kit made for #461 it had to be moved
  away.
- **Outdoor place:** the [ruins and motorways](art-bible.md#environments) on Earth. Mars needs
  its own sky and is not covered here.
- **One sun.** The Sky Texture can draw a sun of its own: switch its disc off and turn the sky
  to the same height and direction. The sky is [very bright by default][sky]. The manual
  lowers the exposure; here the sky's strength is lowered, so that exposure stays comparable.
- **Haze** lifts the blacks and adds noise: at .0027, about 5% of the light is lost over 18 m.

## Camera

| | Value | From |
| --- | --- | --- |
| Lens, distance | 50 mm on a 36 mm sensor, 2.5 L from the machine's centre | new; 60 mm at 2.6 L used (sheet) |
| Height | 1.6 m, held level; the picture is moved with vertical shift | new; 1.45 m (boards) and 1.75 m (hero) used |
| Views | front, three quarters (40°), side (90°) | new; 41° used (sheet) |
| Blur | none: soft edges spoil a comparison of outlines | new; f/4 (boards) and f/8 (hero) used |

- **In both presets, and in the comparison, the machine turns on the spot; camera and light
  stay**, as in the pilot. Every view is lit from the same side of the picture, so material can
  be compared between views. In the picture the shadow always falls the same way; on the
  machine it moves: a part may be in the sun in one view and in shade in another. That is not
  a fault of the part. So Outdoor is a sun and sky to judge under, not a scene that is told.
- **The other way is for a scene**, such as a keyframe of the trailer: the machine stands still
  in its place, the light belongs to the place, and the camera moves. That is the render
  guide's rule. Neither preset uses it. Say on the picture which way it was made, and never put
  the two in one set.
- **Sizes agree only at the centre.** At 2.5 L, a face half a length nearer is drawn a quarter
  larger. Measures are compared in plain orthographic views.

## Contact shadows

A path tracer makes them by itself: near a support many directions are blocked, so less light
arrives. An occlusion pass on top would darken the place twice. An **occlusion node that
paints dirt on the floor** does the same: the floor of #386 has one, so its pictures do not
prove contact. Switch it off when contact is judged.

1. On the model, the lowest point of each support is 0 to 5 mm **into** the ground (new). With
   a machine 7 m long, one pixel of a picture 1280 wide is about 1 cm.
2. The main light reaches the ground beside the supports. A machine in the shade of its room
   shows almost no contact.
3. Each support is looked at in full size, in every view that shows it.

| It seems to float because of | How to tell |
| --- | --- |
| a gap | a bright line under the support |
| a lamp that is too large | the dark core comes back with a lamp half as wide |
| the denoiser | the shadow is there without it |
| light from below | take away the fill, or a pale shiny floor, and look again |

## Light that bounces

- **Used in #386:** 10 bounces in all, 5 diffuse, 5 glossy; clamp 8 on indirect light, none on
  direct; 256 samples. Fast GI stays off: it only approximates the bounces.
- **New:** adaptive sampling off in comparisons, so that every picture gets the same samples.
- **Look for** the floor's colour on the underside, and soft light inside the wheel arches.
- **Proof that it is there:** the same picture with diffuse bounces at 0, no denoiser, compared
  in scene-linear values. The underside must get darker.
- **Single bright dots:** more samples first, then a larger or duller source, then the clamp.
  The [clamp dims real highlights too][paths]: compare once without it.

## Exposure

1. **Cards.** Three matte cards, **.18, .80 and .04** in scene-linear values, stand beside the
   machine, facing the main light. A separate camera reads them: they are in no picture.
2. **Light.** In a scene-linear EXR, set main light and fill until the grey card reads .18 and
   the share in the first table holds. Write down the powers.
3. **Exposure.** AgX with `AgX - Medium High Contrast`, exposure 0. From here only the exposure
   moves, one value for the whole set. Earlier scenes used .05 (boards) and .75 (hero, shot 4)
   under other lights: those are not to be copied.
4. **Clipping.** In the 8-bit picture, inside the machine, count the pixels with all channels
   at 255 and those at 0, and name the places. A lamp may clip; a plate may not.

**AgX moves colours.** In full light the ochre `#cf9432` comes out as `#c58d2c`, and at double
light as `#e0b273`. So a palette colour is checked in the material, never in the final picture.
The grey card comes out at 118 of 255, the white at 199, the dark at 42. These figures are
**computed, not rendered**: if the cards disagree, the cards are right. To repeat them, without
starting Blender:

- OpenColorIO 2.5.0 (`PyOpenColorIO`, in Blender 5.3's own Python), with the `config.ocio` in
  Blender's `datafiles/colormanagement`; its AgX view reads the table `AgX_Base_sRGB.cube`;
- a `DisplayViewTransform` from `Linear Rec.709` to display `sRGB`, view `AgX`, with the look
  `AgX - Medium High Contrast` and no exposure;
- the input is the card's value on all three channels, or the colour's sRGB code turned into
  linear values, times 1 or 2.

## Comparing

Three-quarter view; same seed, size and samples; **one change for each picture**.

| Trial | Studio | Outdoor |
| --- | --- | --- |
| 0, with a hidden twin | base | base |
| 1 | lamp twice as wide | sun 45° high |
| 2 | fill halved | sky halved |
| 3 | main light at 30° | haze .0014 |
| Technical, not judged for look | diffuse bounces 0; no denoiser; no clamp | the same |

- When a trial changes the grey card, exposure brings it back and the value is written down.
  Strictly that is a second change; without it the brighter picture tends to win.
- **Blind:** quinn-qa shuffles the files and keeps the key. The judge sees the base beside one
  trial and writes better, worse or no difference, **with a place in the picture**.
- **Written down**, besides the guide's receipt: card readings, clipped pixels, the change, and
  the judge's words before the key is opened.
- **Stop** at the end of the table. One change at most is kept, then the three views are made
  once. If the judge preferred one twin to the other, small differences do not count.

## Outline, and one machine in every view

The pilot's gate decides outline, parts and colour (#512). Light and camera prepare it:

- **Background between light and dark.** Follow the edge in a grey copy: ochre in shade may
  vanish at .12. Then the background changes, in all views, and never the exposure of one.
- **Nothing busy behind thin parts:** no window bars, pipes or horizon through a chimney.
- **Small, in black.** At 320 pixels wide, put the machine's mask, filled with black, beside
  the render. A part lost only in the render is the fault of light or background; a part lost
  in both, of shape or view.

## Where the used values come from

The scripts and their receipts are astra's private job files, not in this repository. quinn-qa
can read them on the studio's machine.

| Name here | Picture | Script | Values |
| --- | --- | --- | --- |
| hero | main render of the recovery vehicle, #291 | `hero.py` | sun 1, .84, .64, 30° high, .012 rad (.69°); haze .0027; camera 1.75 m high; f/8; exposure .75 |
| sheet | the vehicle's three locomotions, #291 | `look.py` | 60 mm; three-quarter view at 41°, 2.6 L |
| boards | boards of the light modules, #386 | `real.py` | sun .012 rad; haze .0014; camera 1.45 m high; f/4; exposure .05; bounces and clamp |
| shot 4 | keyframe 4 of the trailer, #273 | `scene.py` | exposure .75 |

## Not proven, and needed first

- [ ] Every new value, and each preset as a whole: the used values were never together.
- [ ] Whether panels and a computed sky are enough: the owner's words ask for HDRI light.
- [ ] mira-artist has the scene, the cards and the saved camera; otto-producer opens a window.
- [ ] A judge who neither makes the pictures nor chose these numbers. mira makes them and astra
      chose them, so silas-3d is proposed for the look and contact, quinn-qa for views and
      facts. The result is the owner's to accept.

[sky]: https://docs.blender.org/manual/en/latest/render/shader_nodes/textures/sky.html
[paths]: https://docs.blender.org/manual/en/latest/render/cycles/render_settings/light_paths.html
