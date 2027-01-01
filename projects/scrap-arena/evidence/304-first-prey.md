# The first prey (#304)

Design: `docs/scrap-arena/first-prey-design.md`. Checks:
`game/tests/test_first_prey.gd`, headless at 1600x900.

| The design's check | Result |
|---|---|
| Brackets only on the enemy aimed at, and never behind a building | passes |
| Only until the first part comes off an enemy | passes; kept on disk with the unlocks, so they do not come back in a later run |
| The neck, then the core | cannon and turret collected and unlocked, at most 63 scrap, one pick |
| The core only | 84 scrap, one pick, no part, and the panel says "Break what holds a part to use it now" |
| Ring and brackets apart at 10, 25 and 45 m, aiming at the neck and at the core | passes, with their words, which also keep off the crosshair |
| Text of at least 16 px at 900 lines that grows with the window (U7) | passes for the words, the line, the panel, the line on unlocked parts and the messages: 18 to 26 px at 900 lines, twice as large at 1800. Not asserted: the contrast, and the name over a diamond, about 20 px by its size in the scene |

Also checked: no brackets on the leader; they close by a quarter when the neck is
hit, and not for a hit elsewhere; the line waits for messages and for the warning
of a shot; Enter asks once with salvage on the floor, and again for a piece that
comes after the floor was clear; the panel adds up the
pickups and starts again with each wave; the cannon is in hand in the workshop,
marked NEW, with what changes; the line on its shells comes once, and only for a
machine that did not start with such a gun.

## Where it differs from the design

- **From afar the brackets sit higher than the ring.** At 45 m the two marks would
  overlap, so the brackets stop just above the circle on the core. The neck is
  still inside them.
- **The name of the part is over its diamond,** not beside it: near the player the
  diamond grows and would cover a name at its side.
- **"Take parts off first to keep them"** (#320) is no longer said to who has taken
  a part.
- **The workshop's text has a dark backing,** or what changes with the cannon could
  not be read against the sky.

## Seen in the captures

The panel of a cleared wave is over the middle of the screen's top, so a diamond
straight ahead shows through it, dimmed.

## Not here

- Starting a run with the unlocked parts: it moved to #368.
- Lena's lines on driving and firing.
- A workshop text that grows with the window: it stays at 16 px, as it was.
- The brick wall between the player and a tank in the second fight, which is for
  the level.

## Captures

1600x900, `game/tests/capture_first_prey.gd`:

![Brackets on the neck at 25 m](../../../workspace/2026-12-25_scrap-arena/captures/first-prey-neck.png)
![The neck broken](../../../workspace/2026-12-25_scrap-arena/captures/first-prey-broken.png)
![The panel of a cleared wave](../../../workspace/2026-12-25_scrap-arena/captures/first-prey-panel.png)
![The workshop after it](../../../workspace/2026-12-25_scrap-arena/captures/first-prey-workshop.png)
