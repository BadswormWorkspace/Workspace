# Scrap Arena: how a run opens

Design for issue #145, 2026-12-31, by nora-game-designer. It changes no code:
the build is proposed at the end.

Each number is marked **data** (read from the game, cited), **measured**
(`projects/scrap-arena/evidence/opening-145.md`), **first value** (the game
designer's call, changed by the play test) or **owner** (decided by the owner,
cited).

## The problem

A run opens with three siege tanks (data, `DistrictLevel.WAVE_1`). A vehicle
that stands still is lost at 16.1 s, before its player has learned to aim
(measured). A bot that fires at random points of the enemy, the nearest one to
a player who does not know the enemies yet, never clears the first wave: 0 runs
of 10 (measured).

## What the owner decided

On 2026-12-31, in nora-game-designer's chat, asked how a run should begin, the
owner chose "1, poi 2, poi il capo" (one, then two, then the leader). The
options refused were "1, poi 3, poi il capo" and leaving the three tanks.

## The rule

A run in the district has three waves (owner):

| Wave | Enemies | What it teaches |
|---|---|---|
| 1 | one siege tank | aiming, the warning before a shot, where the core is |
| 2 | two siege tanks | choosing a target, staying out of two lines of fire |
| Final | the leader and one siege tank, as today | the end of the run |

- **The workshop opens after each of the first two waves,** by the rule the
  game already has: one visit more than today.
- **Nothing else changes:** the tank's shots, health and pauses, one attacker
  at a time (data, `Arena.MAX_ATTACKING_ENEMIES`), the first shot no sooner
  than 2.5 s (data, `EnemyRobot.FIRST_ATTACK_DELAY`), and where enemies appear.
  A run destroys five enemies, as today, so it pays about the same scrap.
- **No tutorial text.** The first wave does the teaching.

## What it does to a run

| | Today | One, two, leader |
|---|---|---|
| A vehicle that stands still is lost at | 16.1 s | 41.8 s |
| Sweeping aim: runs that cleared the first wave | 0 of 10 | 8 of 10 |
| Aim at the core: runs won | 2 of 4 | 4 of 4 |
| Seconds in the arena of those wins | 79 to 148 | 137 to 209 |

All measured, by a bot. It says that a player has more time to learn, and that
the run still ends in a few minutes. It does not say whether the run is fun or
too easy for a person: the owner's play test does.

**The second wave is still hard** for who does not find the core: of the eight
sweeping runs that reached it, one cleared it. #144 answers that by showing
where the core is, and #154 by what a disarmed tank does. The opening should
not be made softer before those two are in.

**One, three, leader** was measured too: no sweeping run cleared the three
tanks. A wave of three can come back as a later wave when a run is longer.

## Build

One issue, small:

- `DistrictLevel.WAVE_1` becomes one siege tank, a new `WAVE_2` has two, and
  `layout.waves` lists both before `FINAL_WAVE`.
- The M1 test bench keeps its own waves, and its tests stay as they are. Tests
  and scripted sessions that expect the district's first wave to have three
  tanks, or its final wave to be the second, change with it.
- The end screen counts "Waves cleared" out of the run's own waves already
  (data, `Arena._end_run`).

**Accepted when** a run in the district plays the three waves in this order,
the workshop opens twice, the headless suite passes, and pip or the owner has
played it once. The owner then says whether the first wave is too easy.
