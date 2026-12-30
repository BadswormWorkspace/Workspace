# M31's cells and joints, checked before the model

Issue #104, 2026-12-30. The check of the cells and joint ranges in
`docs/scrap-arena/mech-m31-design.md`, on whole 0.5 m cells. No model exists
yet: once it does, its parts are checked at the joints' limits in its own
build script, as `art/m04/build_m04.py` does for M04's legs. From the
repository root:

```text
$ python projects/scrap-arena/evidence/m31_layout_check.py
PASS  cells: none owned twice
PASS  carried: every type touches the one that carries it
PASS  waist: nothing else joins what is above it to what is below
PASS  core: no bare face
PASS  shin against the hips, knee -35 to 15: stays out of them
PASS  foot against the hips: stays out of them
PASS  foot: reaches y 2.40 at most, under 3.0
m31 layout: PASS
```

The same check with the knee allowed one and two degrees more, which is why
the design stops it at -35°:

```text
$ python projects/scrap-arena/evidence/m31_layout_check.py -36
PASS  shin against the hips, knee -36 to 15: stays out of them
m31 layout: PASS
$ python projects/scrap-arena/evidence/m31_layout_check.py -37
FAIL  shin against the hips, knee -37 to 15: meets them at 1 poses, first (hip, knee) (0, -37)
m31 layout: FAIL
```

The last two outputs are cut to the shin's line and the result; the other
checks pass in both, and the run at -37° exits 1.
