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
the game's by a few cubes. For comparison, the game's own round shell opened 4 or
5 cubes in a one-cube brick wall and 7 with the damage kinds
(`explosive-shell-235.md`).

| Footprint | Material | Cubes gone | Across, m | Deep, m |
|---|---|---|---|---|
| round, today's rule | brick | 6 | 1.5 | 1.0 |
| round, today's rule | brick, with the damage kinds | 10 | 1.5 | 1.0 |
| round, today's rule | concrete | 1 | 0.5 | 0.5 |
| round, today's rule | steel | 1 | 0.5 | 0.5 |
| wide, a cube lets half through | brick | 1 | 0.5 | 0.5 |
| wide, a cube lets half through | brick, with the damage kinds | 9 | 1.5 | 0.5 |
| wide, a cube lets half through | concrete | 1 | 0.5 | 0.5 |
| wide, a cube lets half through | steel | 0 | - | - |
| wide | brick | 13 | 2.5 | 0.5 |
| wide | brick, with the damage kinds | 37 | 3.5 | 0.5 |
| wide | concrete | 1 | 0.5 | 0.5 |
| wide | steel | 0 | - | - |
| deep, a cube lets half through | brick | 1 | 0.5 | 0.5 |
| deep, a cube lets half through | brick, with the damage kinds | 2 | 0.5 | 1.0 |
| deep, a cube lets half through | concrete | 1 | 0.5 | 0.5 |
| deep, a cube lets half through | steel | 1 | 0.5 | 0.5 |
| deep | brick | 3 | 0.5 | 1.5 |
| deep | brick, with the damage kinds | 17 | 1.5 | 2.5 |
| deep | concrete | 2 | 0.5 | 1.0 |
| deep | steel | 1 | 0.5 | 0.5 |

What it says:

- Changing the shape alone is not enough: where each cube lets half of the blast
  through, the wide and the deep shot dig no more cubes than the round one in
  any material tried, and fewer in brick.
- With 0.9 the shapes read on the wall: in brick with the damage kinds, 3.5 m
  across and 0.5 m deep against 1.5 m across and 2.5 m deep.
- Against concrete and steel no footprint opens a large hole with 45 damage. The
  wide one does nothing to steel.
