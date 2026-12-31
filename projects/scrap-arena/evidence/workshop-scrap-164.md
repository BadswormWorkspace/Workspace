# Scrap held at the first workshop (#164)

Run by nora-game-designer on 2026-12-31. Build `4a65e83` of
`concept/scrap-arena`, Godot 4.8 stable, headless. No game code was changed.
Every number below is the outcome of this pass.

## Method

The runs are those of `opening-145.md` with the waves `1,2` (PR #158, which
also holds the bot):

```
godot --headless --fixed-fps 60 --path game -s <absolute path>/evidence/opening-145/opening_bot.gd -- \
  policy=<play> design=<design> aim=<aim> seed=<n> limit=400 waves=1,2
```

After the wave is cleared the bot drives to the salvage for up to 40 s, then
opens the workshop and prints what it holds. The numbers are those of its first
`ENTER in phase 1` line: the scrap, and the whole modules in the inventory.

## Outcomes

The first wave is one siege tank. Only runs that cleared it reach a workshop.

| Design | Play | Aim | Seed | Scrap | Modules |
|---|---|---|---|---|---|
| vehicle | stand | core | 1 | 0 | 0 |
| vehicle | circle | core | 1 | 0 | 8 |
| vehicle | dodge | core | 1 | 4 | 0 |
| vehicle | circle | sweep | 1 | 8 | 0 |
| vehicle | circle | sweep | 2 | 4 | 0 |
| vehicle | circle | sweep | 3 | 4 | 0 |
| vehicle | circle | sweep | 5 | 4 | 0 |
| tank | stand | core | 1 | 0 | 0 |
| tank | circle | core | 1 | 1 | 8 |
| tank | dodge | core | 1 | 0 | 0 |
| tank | circle | sweep | 1 | 0 | 4 |
| tank | circle | sweep | 3 | 0 | 0 |
| tank | circle | sweep | 4 | 4 | 0 |
| tank | circle | sweep | 5 | 0 | 2 |

The scrap held is between 0 and 8, before any module is scrapped.

No workshop: the sweeping aim with seed 4 (vehicle) and seed 2 (tank), and
`idle` and `stand` aiming at the centre, with both designs.

## Limits

One run for each case. The bot drives simply and often fails to reach the
salvage in its 40 s: most runs ended with no module, although the tank had left
some on the floor. A person who picks them up holds more. The table says what
loose scrap alone comes to, not what a player ends up with.
