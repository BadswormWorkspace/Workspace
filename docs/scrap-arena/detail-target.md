# Detail target for the bases

What the owner asks of a base model's detail and style, set from the owner's
reference board of mech and war-vehicle images (kept off the repo; the images
are other people's work, so this note names traits, not pictures). Source: the
owner, in conversation with mira-artist, on 2026-12-29, confirmed to the
producer in the producer's own channel the same day. The references that count are the **Tankhead** mech paintings and the **war
vehicles** of the Mad Max kind. Not the Bumblebee scrap sculpture. Other
mech references on the board are good for mechanical logic only.

The bases built so far (R03, R07, M04, and T05's first pass) are plainer than
this and **must be revised to it**: T05 in issue #53 (PR #54), then R03 (#55),
M04 (#56) and R07 (#57), one at a time, R03 first because it calibrates the
others. Ports, anchors and pivots do not move: M04's joint axes and limits
stay, since the walking of the bases-into-game plan is built on them. The rules
of `m2-bases-layout.md` and the checks of `verify_base.py` stay as they are.

## What to build

- **A moving silhouette.** No base is a box. Parts stand off the main mass:
  plates that overlap and tilt, bulges over the engine, spikes, blades, cages
  round the lamps and the cab, a ram or a plough at the front, stacks, tanks,
  stowage. The outline changes from every side.
- **Three levels of detail**, each one visible at its own distance:
  - Large: overlapping armour plates with visible thickness and bevelled
    edges, never one flat slab per face.
  - Medium: parts with a job - hinges, pistons, tanks, vents, winch, hooks,
    lamp guards, hatches with frames, spare wheels, tool racks.
  - Small: pipes, cables, bolts, welds, handles, brackets.
- **Mechanics that read.** A joint has its cylinder, pin and guard; a track
  has its idler, sprocket, rollers and skirts. A viewer should tell how it
  moves.
- **Built from scrap.** Plates of different sizes welded on, repairs, added
  armour. Wear is in the shapes (dents, patched plates, uneven edges), not
  only in the texture.
- **Form carries the look, colour little.** A few slots, many volumes. The
  cel-wasteland rendering keeps this readable.

## What it costs

The triangle budget (`TRIANGLE_BUDGET` in `verify_base.py`) is shared by every
base; changing it changes the contract of all of them. The owner agreed to
raise it if needed, but gave no figure: spend the existing budget first, and if
more is needed propose a figure with what each base then weighs and the effect
on the scale gate of plan 1b; the owner approves the figure before it merges.
On 2026-12-30 the owner set it to 200000, on trial, in these words:
"200000 e vediamo , forse siamo stati conservativi" (200000 and let us see, we
may have been conservative; chat with the producer, whose question offered
135000) and "alziamolo ancora, poniamolo a 200000 e vediamo come va" (raise it
further, set it to 200000 and let us see how it goes; chat with mira-artist).
It is a figure to revisit, not one to fill. Each base's count against it, and
the run that measures its effect, are in
`projects/scrap-arena/evidence/r07-detail.md`, "The triangle budget"; **that
effect is not measured yet**.
Within the budget, detail goes to the hull, and the tracks' and wheels' share
is cut first (bevels off the cleats and horns, fewer shoes, simpler rims)
because they are most of a tracked base's count.

## Checks

A revised base passes `verify` as before, and the pipeline test, and its
renders are put beside the previous ones in its evidence file, so the owner
sees the change.
