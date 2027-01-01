# Scrap Arena: proposed audit of the assets

Issue #215, astra, 2026-12-31. **Status: proposed, but for the label of three
studies, decided by the owner (#375).** Nothing else in it has been carried out,
and nothing will be before the owner approves it: no asset was changed, moved,
renamed or deleted. It follows [the Art Bible](art-bible.md).

## How to read it

The audit is a table, `projects/scrap-arena/art/audit/audit.tsv`: a rule for each
group of files, with its class, its faction and the work proposed. This page
gives the reasons.

| To see | Run |
| --- | --- |
| The table with its counts | `python projects/scrap-arena/art/audit/check_audit.py` |
| Every file with its class | the same with `--files` |
| Files with the same content | the same with `--copies` |

The script compares the table with `assets.manifest`: it fails if a file has no
rule or a rule has no file. A pull request that adds an asset adds its rule.

This page gives no totals, because they change with each asset. The snapshot in
the direction handed over on 2026-12-31 is exact for the manifest before the
skull buggy was merged (#207), which accounts for the difference from today's.

| Class | Meaning | What happens to the file |
| --- | --- | --- |
| `keep` | Right as it is | Nothing |
| `adapt` | The shape is right, the colours are not | A new version beside it, or a palette applied by the game |
| `rework` | The shape does not serve | A new version beside it |
| `reclassify` | Useful as a reference or as history, not as a final asset | A label. It is not moved or deleted |

Vehicles and studies were judged by looking at their renders, the rest by group,
from names and documents. The sounds were judged by their documents: I did not
listen to them.

## Step 1: what the game loads

| Asset | Class | Faction | Why |
| --- | --- | --- | --- |
| Vehicle | `adapt` | Fortress shape; in the player's hands it wears the player's greys (Art Bible) | Boxy, equal wheels, plain faces. Its amber is near the warning colour |
| Tank | `adapt` | Fortress | Same reasons. One shape serves the player, the siege tank and the leader |
| District kit | `keep` | None | Ruins of human industry fit the wild lands. Other places need new pieces |
| Sounds | `keep` | None | Physical sounds of metal and blast, common to all. Faction layers would come on top |

The M1 arena draws its robots with plain boxes, which are not files: they are
outside this audit and stay as a test bench.

**First piece of work proposed:** the vehicle and the tank in the palettes, as the
visual benchmark of the Art Bible, with no change to a file.

## Step 2: vehicles built and not in the game

All `adapt`, none `rework`. The owner has approved the look of all of them but
two, with the date and the evidence of each in
`projects/scrap-arena/gallery/gallery.json`, and their shapes already belong to a
faction. The skull buggy and the finishes of the
spider walker still wait for the owner, and this audit does not answer for them.

| Vehicle | Faction | Locomotion | Note |
| --- | --- | --- | --- |
| R03 | Scavengers | Wheels | Unequal wheels, broken outline |
| Spiked coupe | Scavengers | Wheels | The cream finish looks Martian |
| Fang truck | Scavengers | Wheels | Fanged snout, bare drums and hoses (#202) |
| Manta | Martians | Wheels | The space faction's first machine (#321) |
| Skull buggy | Scavengers | Wheels | Waits for the owner (#76) |
| Turbine truck | Scavengers | Wheels | The green finish belongs to nobody |
| R07 | Scavengers | Wheels | Or fortress: decision 6 |
| T05 | Scavengers | Tracks | From the front at 54 m, told from R03 only by size |
| Roller tank | Scavengers | Tracks | The blue-grey finish looks like the fortress |
| Siege artillery | Scavengers | Tracks | The green finish belongs to nobody |
| Twin-track mech | Scavengers | Tracks | Its ochre finish is the closest to the palette |
| M04 | Scavengers | Limbs | A lorry cab on legs. Or fortress: decision 6 |
| Spider walker | Scavengers | Limbs | Six legs do not make it Martian: teeth, stacks and a truck's hull |
| M31 | Fortress | Limbs | The most orderly of the walkers. Its green finish belongs to nobody |

R03 and T05 are the two shapes to watch. They are tested with the palette and
with a payload first: in batch A, the payloads of R03-A5 and T05-A1 already
can be read at 54 m from the side and the front (`variants-readability.md`).
Reworking an approved shape before that test would be waste.

## What is missing

- **Martians:** one machine, the manta, on wheels. Nothing on tracks or limbs, and
  no piece of an outpost. The script prints the count of their files.
- **Fortress:** with M31 it has one machine for each locomotion, and the game
  shows two of them.
- **Scavengers:** they have several, on every locomotion. The vehicles queued as
  issues (#77 to #83, #202 to #205) were chosen before this direction. Proposed:
  otto-producer asks the owner whether one Martian machine goes first.
- **Places:** only the industrial ruins exist.
- **Effects and sounds by faction:** none.

## Step 3: the catalogue

| Group | Class | Why |
| --- | --- | --- |
| Module sheets, plain, and combinations | `keep` | They tell function and mount, valid for all |
| Module sheets, scrap | `reclassify` | Reference for the Scavengers |
| Module sheets, industrial | `reclassify` | Reference for the fortress |
| Weapon and payload blockouts | `rework` | They proved size and mount and were never final. A final shape is made only when the module enters the game, on the same mount |
| Carriage, suspension, gimbal and assembly blockouts | `reclassify` | Mechanical reference |
| Chassis candidates | `keep` | A faction is given when one is chosen |
| Iena, Portaferro, Telaio Nove: the three `*-module-variants-realistic.png` | `reclassify` | **Historical reference, not for production.** Decided by the owner, 2027-01-01 |
| Iena, Portaferro, Telaio Nove: every other study | `reclassify` | Reference for the Scavengers. Proposed |
| First line-ups and loadouts | `reclassify` | Studies made before the factions |

**The three historical studies** (#375). The producer relayed, through the
coordinator session, that the owner approved the three pictures shown to them,
the previews of 26 December, as historical references and not as assets for
production. The label covers those three files and no other variant. It moves
and deletes nothing: removing their row from `audit.tsv` undoes it.

There is no Martian sheet of modules. Proposed: one is drawn before any Martian
weapon is modelled, on the same mounts.

## Step 4: pictures kept as evidence

- **Current captures, readability sheets and evidence:** `keep`.
- **Captures of superseded stages:** `reclassify`, label "history".
- **L1 and L3 finish captures:** `reclassify`, but only if the owner approves the
  finish table. Until then they are the approved record.
- **Copies for the review pages:** `reclassify`, label "copy". The originals are
  in the studies. They stay where they are: the pages use them.

## If the owner approves

Each is an issue of its own, sized by the producer. The order is a proposal.

| Work | Who | Needs |
| --- | --- | --- |
| Labels in the gallery (`gallery/gallery.json`) | mira-artist | The classes |
| Palette by slot and visual benchmark | ilan-gameplay-programmer, silas | Decisions 1 and 8 taken on 2026-12-31; decision 2 only for the finishes |
| Finishes by the new table, on one vehicle first | mira-artist | Decision 2 |
| Emblems, three sketches each | astra, mira-artist | The Art Bible |
| First Martian machine, from sketch to model | mira-artist | Decisions 4 and 9 |
| Effects and sound layers, one faction first | teo-audio-vfx | The benchmark, the budget of #219 |
| Enemy with a shape of its own | nora-game-designer, then mira-artist | Decision 5, and the plan for the bases |

Rules for all of them: the original stays, with its hash in the manifest; a
change is a new version; models, pictures and sounds do not go to GitHub; no paid
service; a look is approved by the owner on the result, not on this page.
