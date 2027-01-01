# Footprints of an explosion, a simplified model (issue #258)

2026-12-31. **Not a measurement of the game:** a model that says whether three
shapes of explosion would leave three different holes, before anyone builds
them. The numbers are for `docs/scrap-arena/weapon-system-design.md`,
section 2.

```
python projects/scrap-arena/evidence/footprints-258/footprints.py
```

The wall is 4 m thick and struck square on. The hit's leftover damage goes only
deeper, where the game's hole rule also spreads it, so the counts can differ from
the game's by a few cubes.

**Brought up to date on 2027-01-01** for `brick-and-sheet-metal-design.md`: brick
takes the blast twice and lets 0.9 of it through, whatever the footprint, and
sheet metal is a material of its own. For comparison, the game's own shells, with
that rule in a script, opened 2.5 m in a brick wall one cube thick
(`brick-and-sheet-336.md`); here the round one opens 2.5 m too.

**Which rows are the game of today.** None for brick and sheet metal: all their
rows use the values of #337, not built yet. In today's game a round shell opens
1.2 m in a brick wall, 4.2 cubes on average, and one cube of a container
(`brick-and-sheet-336.md`). The concrete and steel rows use today's values, and
the round shape is today's; wide and deep are in no weapon yet. "A cube lets half
through" and, in the other rows, 0.9 are the footprint's own pass. Brick lets 0.9
through in every row.

| Footprint | Material | Cubes gone | Across, m | Deep, m |
|---|---|---|---|---|
| round, a cube lets half through | brick | 31 | 2.5 | 1.5 |
| round, a cube lets half through | sheet metal | 6 | 1.5 | 1.0 |
| round, a cube lets half through | concrete | 1 | 0.5 | 0.5 |
| round, a cube lets half through | steel | 1 | 0.5 | 0.5 |
| wide, a cube lets half through | brick | 37 | 3.5 | 0.5 |
| wide, a cube lets half through | sheet metal | 1 | 0.5 | 0.5 |
| wide, a cube lets half through | concrete | 1 | 0.5 | 0.5 |
| wide, a cube lets half through | steel | 0 | - | - |
| wide | brick | 37 | 3.5 | 0.5 |
| wide | sheet metal | 13 | 2.5 | 0.5 |
| wide | concrete | 1 | 0.5 | 0.5 |
| wide | steel | 0 | - | - |
| deep, a cube lets half through | brick | 17 | 1.5 | 2.5 |
| deep, a cube lets half through | sheet metal | 1 | 0.5 | 0.5 |
| deep, a cube lets half through | concrete | 1 | 0.5 | 0.5 |
| deep, a cube lets half through | steel | 1 | 0.5 | 0.5 |
| deep | brick | 17 | 1.5 | 2.5 |
| deep | sheet metal | 3 | 0.5 | 1.5 |
| deep | concrete | 2 | 0.5 | 1.0 |
| deep | steel | 1 | 0.5 | 0.5 |

What it says:

- In brick the three shapes read on the wall: 3.5 m across and 0.5 m deep for the
  wide, 2.5 m and 1.5 m for the round, 1.5 m and 2.5 m for the deep.
- In brick the footprint's own pass changes nothing, because brick's is as high.
- In sheet metal it does. Where each cube lets half of the blast through, the wide
  and the deep shot dig one cube, and the round one 6. With 0.9 the wide opens
  2.5 m and the deep goes 1.5 m in.
- Against concrete and steel no footprint opens a large hole with 45 damage. The
  wide one does nothing to steel.
