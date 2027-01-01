# Scrap Arena: the combat HUD, ready to build

By lena, 2026-12-31. The third improvement of
[`onboarding-salvage-audit.md`](onboarding-salvage-audit.md) (F7 of
[`first-ten-minutes-design.md`](first-ten-minutes-design.md)). **Approved by the
owner**, 2026-12-31, in lena's chat: asked whether to have the combat HUD built,
the owner answered "si". Built in #324 (`combat_hud.gd`), except the stopped
part, which waits for #289. Sizes and positions below are lena's.

Waves are only a test for now: the game may not have them (the owner, relayed by
the producer, 2026-12-31). Only the wave line depends on them. The panel, which
is the rest of this HUD, does not; with no wave to name, that line is hidden.

## Layout

Sizes at 900 lines; every size and margin scales with the window's height. Every
text sits on a black backing at 60%.

```
 [keys, as today]                                      (top right: left free
 [WAVE 1 · enemies 1/1]                                 for the sound button)


 ┌───────────────────────────────────────┐
 │ GUN STOPPED · repaired at the workshop│   only once #289 is in
 │ CORE ██████████████░░░░  64 / 80      │
 │ Weapons 1 · Mobility 100% · Car       │
 │ Parts 8 · Scrap 12                    │
 └───────────────────────────────────────┘
```

| Piece | Size | Shows |
|---|---|---|
| Keys | 16 px | the text of today, unchanged |
| Wave | 18 px | wave or final wave, enemies left; the dummy's line in the M1 bench |
| Core | bar 320 × 20 px, number 22 px | flashes when it loses health |
| State | 18 px | weapons that fire, mobility, how it steers |
| Salvage | 16 px | parts and scrap held, until the collected panel exists |
| Stopped part | 20 px | "Gun stopped", "Track stopped"; stays while it is stopped |

Gone from the fight: the module counts (intact, working, damaged) and the list
of bonuses. The workshop still says which bonus a part has.

The keys stay because nothing else says them yet: they leave the fight when the
pause screen and the lines of approach B are built.

## Checks

| Check | How |
|---|---|
| Contrast (U7) | on the 60% backing, white reads at 5.7:1 and the cream of today at 4.9:1 over pure white (computed); captures against the sky confirm it |
| Size (U7) | nothing under 16 px at 900 lines; twice as large at 1800 |
| No colour alone (U8) | the core has a number; a stopped part is named |
| Nothing covered | captures of the fight, the wave cleared and the end: the panel overlaps no banner, message or enemy line |
| A stopped gun (after #289) | below 60% the line shows within 1 s and "Weapons" goes down by one |
| With a person | after the gun stops, says within 10 s why it no longer fires |

## For the build

- A new control of its own, built by `_build_hud` in `arena.gd`.
- `get_status_text` stays: the autoplay logs and tests use it.
- Tests that read the status label (`test_stage5.gd`, `test_stage6.gd`,
  `test_m2_stage3c.gd`) move to the new control. The key line keeps its text, so
  its tests hold.
- `RobotBody.module_state_changed` exists; no new signal is needed.
- Pull request #254 also changes `arena.gd`.
