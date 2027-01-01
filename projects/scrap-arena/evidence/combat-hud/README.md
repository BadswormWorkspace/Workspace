# Fight HUD, captures of the build (#324)

Native captures of the game (Godot 4.8), district level, player's vehicle,
2026-12-31, on the HUD code of branch `324-combat-hud`. Made by
[`capture_hud.gd`](capture_hud.gd), which places the robot and the enemies to
reach each state and deals the hit on the core itself; no person played. Each
state at 1600x900 (`-900`) and 1280x720 (`-720`).

| Capture | State |
|---|---|
| `01-fight` | wave 1, the enemy's warning shown |
| `02-core-hit` | a few frames after 8 damage to the core: the bar is red |
| `03-cleared-collected` | wave cleared, salvage collected |
| `04-final-wave` | the final wave, with the leader's line |

The HUD before the change, in the same level:
[`02-fight-today.jpg`](../first-ten-minutes/captures/02-fight-today.jpg).

Seen in them:

- The panel reads over the robot and the ground, and covers part of the back of
  the player's own vehicle.
- At 720 lines the smallest text is 13 px (16 px at 900, scaled as designed).
- The banner, the pickup message and the enemies' lines have no backing: they
  are not part of this HUD and did not change.

Not shown: the flash ending (checked by `test_combat_hud.gd`), and nothing here
says a person can read it in a fight.
