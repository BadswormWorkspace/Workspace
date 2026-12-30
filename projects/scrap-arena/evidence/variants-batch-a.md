# Machine variants, batch A: R03, T05 and M04 (#111)

The variants are those of `docs/scrap-arena/machine-variants.md`. These are
renders for the owner's choice of road: no game code, no new module, no number
used by the game.

## The command

From `projects/scrap-arena/game/`, with `blender` for Blender 5.3:

```
blender -b --factory-startup -P ../art/variants/build_variants.py -- <out folder>
```

`--only=R03-A1,...` limits the variants, `--check` skips the renders. The
script appends the module rigs of `art/studies/module-catalog/` to the saved
base `.blend` and seats them on the base's ports, the A00 coupling drawn
between a module and its host. Joint limits are the rigs' own animated poses.

## The renders

In `evidence/variants-a/`, PNGs saved as JPEG:

- `lineup-<machine>.jpg` and `lineup-<machine>-side.jpg`: one machine's
  variants together;
- `<variant>-l2-{front,side,three_quarter}.jpg`, and
  `<variant>-l2-limit-three_quarter.jpg` with the joints at their limit;
- `<variant>-{l1,l3}-three_quarter.jpg` for each machine's first variant.

The bar on the ground beside each machine is 1 m long, in two halves.

## The comparison with larger modules

The owner asked to see the modules larger, in mira-artist's chat on 2026-12-30
("si piu grandi", yes, larger). `--larger` scales them
by 2 on T05 and by 1.5 on R03 and M04; a scaled module no longer has the 0.5 m
port's size, so these are not buildable variants. Lineups and `checks.json` are
in `evidence/variants-a-larger/`. The check finds, besides the mounts above:

| Variant | Crossing with larger modules | Poses |
| --- | --- | --- |
| R03-A4 | the mortar crosses the engine | yaw 210 degrees |
| T05-A3 | the two pods cross each other | yaw 150, 180, 210 degrees |
| M04-A2 | J08 crosses the torso, as at their own size | every pose checked |
| M04-A5 | the recoil rail crosses the torso | yaw 60, 90, 120, 240, 270, 300 degrees |
| M04-A6 | the portal crosses the torso, as at their own size | neutral and at the limit; no yaw sweep, as its top chain has no J08 |

## The check

`variants-a/checks.json` lists, for each variant and pose, the modules whose
surface crosses the base or another chain: at neutral, at the limit and, for a
variant with a J08 rotary table in the chain of its `top`, `ring` or `chest`
port, every 30 degrees of yaw. Crossings
within 0.3 m of the chain's own port are the mount and are left out.

| Variant | Result | Limits of the render |
| --- | --- | --- |
| R03-A1 | no crossing | U04 skirts are not modelled. The C01 rig is used at its own height |
| R03-A2 | no crossing | |
| R03-A3 | no crossing | **Mount fails:** J16's socket does not face the prow port; it is seated by its flank |
| R03-A4 | no crossing | |
| R03-A5 | no crossing | **Mount fails:** the recoil rail's socket faces back; it rests on the plinth by its underside |
| T05-A1 | no crossing | As R03-A5, on the ring's table. U04 and U01 are not modelled |
| T05-A2 | no crossing | |
| T05-A3 | no crossing | |
| T05-A4 | no crossing | U02 is not modelled |
| M04-A1 | no crossing | **Mount fails:** J08 on a side port leaves the pod's rear socket facing nothing; each pod is seated by its flank |
| M04-A2 | **J08 crosses the torso**, at every yaw | The rotary table does not clear the chest under J03 |
| M04-A3 | no crossing | **Mount fails:** J15 on J08's side output is seated by its flank |
| M04-A4 | no crossing | |
| M04-A5 | no crossing | As R03-A5 |
| M04-A6 | **the portal crosses the torso** | The U10 gantry does not clear the top deck. **Mount fails:** the hip guns are seated by their flank, as M04-A1's pods |

## For every variant

- **The modules are small on these bases.** The study rigs keep their own
  size, a few tenths of a metre on machines several metres long: on T05 above
  all, the payload does not dominate the silhouette as the document asks. The
  renders do not scale them.

## Not checked

- The legs' stride on M04, the front wheels' steering on R03 and the tracks'
  run on T05: the bases stand still.
- The blade's lowest pose against the ground (R03-A3): the rig's limit raises
  it.
- Back blast and missile paths, centre of mass, load on the ports.
- J09's yaw: its chains are checked at neutral and at its limit only.
