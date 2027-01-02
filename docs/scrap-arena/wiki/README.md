# Scrap Arena: rules wiki

An index, not a second source. A rule is decided in
[`direction.md`](../../../projects/scrap-arena/direction.md) (what the owner
approved, with the words and the date) and specified in the project
[`README.md`](../../../projects/scrap-arena/README.md). Each row here says it in
one line and points there. If a row and its source disagree, the source wins.

What the game does today, with its numbers, is in
[the baseline's rules and numbers](../baseline-rules.md); how to start and play it,
in [its manual](../baseline-manual.md).

## States

| State | Meaning |
|---|---|
| PROPOSED | Written down or asked; the owner has not approved it. |
| APPROVED | The owner's words are recorded, in `direction.md` or on the issue named. |
| IMPLEMENTED | In `concept/scrap-arena` through a merged pull request. |
| VERIFIED | Also checked in the running game: by the owner's trial, or by quinn-qa against this row and its tests. |

A date in "Source" is the heading of `direction.md`. A merged pull request with
`qa: approved` makes a row IMPLEMENTED, not VERIFIED. "Not merged" beside a state
means that the rule is built on the open pull request named, and is not in
`concept/scrap-arena`.

## Rules of a match

| Rule | State | Source | Work |
|---|---|---|---|
| Single player first, and fun; multiplayer later, when some bots become players | APPROVED, the bots as a direction (relayed answer) | 2026-12-30; 2027-01-02, single player | |
| The loop: free roaming from the garage, optional encounters, cash in or go on | APPROVED as a direction, rules to define (relayed answer) | 2027-01-02, core loop | #383, #463 |
| Fights happen while roaming or in an instanced area (an arena, a city, other scenarios) | APPROVED, not designed | 2027-01-02, two ways | #383, #463 |
| Waves are today's test; whether the game has them is not decided | APPROVED | 2026-12-31, demolition | |
| A run opens with one tank, then two, then the leader | IMPLEMENTED | 2026-12-31, collapses | #178 |
| Bringing buildings down is a bonus; it could become a way to win | APPROVED | 2026-12-31, demolition | |
| Bonuses are pickups and chain rewards; a chain multiplies; a score rises | APPROVED, not designed | 2026-12-30, single player | |
| A tank whose cannon and both tracks stop stays alive: wait for the enemies, or press R | IMPLEMENTED | 2027-01-01, other chats | #354 |
| A tank that loses one track drags on that side and pulls round | APPROVED, not merged | 2027-01-01, other chats | #365, PR #377 |

## Mechanics

| Rule | State | Source | Work |
|---|---|---|---|
| The game starts muted; M and a button switch the sound | VERIFIED | 2027-01-01, muted | #266 |
| The camera is centred and can look round without moving the aim | IMPLEMENTED | 2026-12-31, demolition | #341 |
| First person is one more view: gunner's seat first, cabin decided after | APPROVED, seat not merged | 2026-12-31, demolition | #338, PR #362 |
| The gun follows the aim up and down; the crosshair warns when it cannot reach | APPROVED, not merged | #351, not yet in `direction.md` | #351, PR #364 |
| The fight HUD sits on a backing, core bar first | IMPLEMENTED, approved for now on captures | 2027-01-01, other chats | #331 |
| Every shot of the tank's cannon is explosive, whoever fires it | IMPLEMENTED | 2026-12-31, demolition | #254 |
| A blast's shape belongs to the projectile; the cannon's is round | IMPLEMENTED | 2026-12-31, demolition | #254 |
| A module below 60% of its cubes stops, for player and enemies | IMPLEMENTED | 2026-12-31, demolition | #354 |
| The shown core: a mark and a line on the enemy aimed at | IMPLEMENTED | 2026-12-31, collapses | #182 |
| An enemy with no weapons rams; one that cannot move either is defeated | IMPLEMENTED | 2026-12-31, collapses | #183 |
| A falling part can break on landing; its glass breaks; no bounce | IMPLEMENTED | 2026-12-31, collapses | #184, #185 |
| Damage kinds hit structures too | APPROVED | 2026-12-28, its 2026-12-29 weapons part | |
| Ammunition is limited, refilled in the workshop, from enemies and from crates | APPROVED | 2026-12-28, its 2026-12-29 weapons and 2026-12-30 ammunition parts | #94 plan |
| Energy is a fourth damage kind, strong on electronics, weak on heavy armour | APPROVED | 2026-12-31, demolition | #299 design |
| Drones and their defences come after ammunition | APPROVED | 2026-12-31, demolition | #299 design |
| The saw cuts limbs and buildings, on its own key; shots can cut limbs too | APPROVED | 2027-01-01, other chats | #342 design |
| A mech with one leg of two falls, drags itself and shoots | APPROVED | 2027-01-01, other chats | #342 design |

## Progression

| Rule | State | Source | Work |
|---|---|---|---|
| Blocks for the starting configuration stay between runs; no stat bonuses | APPROVED; they are kept, choosing them is not built | 2026-12-31, demolition | #320, #368 |
| A block still working is recovered and unlocked; stopped, only unlocked; destroyed, scrap | IMPLEMENTED | 2026-12-31, demolition | #367 |
| After a core kill, the player picks one of the blocks left on the wreck to unlock | IMPLEMENTED | 2026-12-31, demolition | #367 |
| The reward shows every module that can be recovered, and on which vehicles each mounts | APPROVED to try, not final (relayed answer) | 2027-01-02, three trial rules | #383 |
| A run starts with one unlocked module in one compatible place | APPROVED to try, not final (relayed answer) | 2027-01-02, three trial rules | #383, #368 |
| A lost run keeps its unlocks | IMPLEMENTED | 2026-12-31, demolition | #367 |
| The first prey is the cannon with its turret, marked on the neck | IMPLEMENTED | 2026-12-31, demolition | #390 |
| A lost wheel is bought back with scrap | IMPLEMENTED | 2026-12-31, collapses | #188 |
| A wanted board to hunt a module not yet unlocked | PROPOSED | | #306 |

## Vehicles

| Rule | State | Source | Work |
|---|---|---|---|
| Three machines with modules: fast car R03, tank T05, mech M04 | APPROVED | 2026-12-29, three machines | |
| R03, R07 and M04 come into the game; M04 walks | APPROVED | 2026-12-28 | #30 plan |
| The sheet's vehicles become cube bases, in addition | APPROVED | 2026-12-28, its 2026-12-30 ammunition part | #76-#83, #203-#205 |
| Robots and vehicles leave material | APPROVED | 2026-12-29, material | |

## Materials

| Rule | State | Source | Work |
|---|---|---|---|
| A shell opens about 2.5 m in brick and 1 m in sheet metal; steel beams unchanged | IMPLEMENTED, the owner tried it | 2027-01-01, explosive shell; the wider holes | #337, #345 |
| The tank's cannon is the medium calibre; smaller ones open smaller holes, larger ones larger | APPROVED | 2027-01-01, the wider holes | |
| Rubble stays and is collected by standing still close to it | APPROVED | 2026-12-29, rubble | |
| A chain's bounty is banked by collecting; a working module adds to it | APPROVED | 2026-12-29, material | |
| Brick rubble stays red | APPROVED | 2026-12-31, collapses | |
| The time to cut a column depends on the weapon | APPROVED | 2026-12-28, its 2026-12-29 decisions part | |

## Factions

| Rule | State | Source | Work |
|---|---|---|---|
| Three factions, all enemies: outside the cities, fortress cities, space | APPROVED | 2026-12-31, factions | |
| The player has no faction | APPROVED | 2026-12-31, factions | |
| No bullet hell for now | APPROVED | 2026-12-31, factions | #227 |
| One chosen picture per faction as the reference | APPROVED | 2027-01-01, other chats | #314, #321-#323 |

## Art and audio

| Rule | State | Source | Work |
|---|---|---|---|
| Wasteland cel shading; finishes by level: scrap, industrial, painted | APPROVED | 2026-12-29, three machines | |
| Detailed, believable, aggressive machines | APPROVED | 2026-12-29, three machines | |
| The three `module-variants-realistic` studies of Iena, Portaferro and Telaio Nove are historical references, not assets for production; no other variant is covered | APPROVED | #375, 2027-01-01, not in `direction.md` | #375 |
| The tank's shot and blast sound outdoors; versions are chosen in game | APPROVED, not merged | 2027-01-01, sounds | #347, PR #353 |
| Engine and tracks are heard, enemies' too | APPROVED, not merged | 2027-01-01, sounds | #348, PR #361 |

## Not decided

The genre; how the overworld is played; whether demolition can win a run; how
much scrap a destroyed or a working block leaves; how many rubble cubes a piece
leaves.

## How a proposal becomes a rule

1. **Discuss** it in the game-design or direction department. An idea worth
   keeping gets a PROPOSED row, with its issue.
2. **Ask the owner** one yes-or-no question, or options A and B, in a chat or as
   a department question that the owner answers with its code.
3. **Record** the answer word for word with the question, the date and the chat
   or question code. vera-partner adds it to `direction.md` through a pull
   request, and the row becomes APPROVED.
4. **Only then** the producer opens or assigns the issue that builds it.
5. The merged pull request makes the row IMPLEMENTED; quinn-qa's check against
   the row, or the owner's trial, makes it VERIFIED.

A free message in a channel or a name label decides nothing. No answer given
there approves a merge or grants a permission.

## Messages between employees

PR #312 holds the rule for department messages; this page does not repeat it.
Proposed to add there:

- Work addressed to a colleague, and questions for a department, go through the
  department messages; a session message stays for coordination on the same
  computer that cannot wait.
- Nothing about the project goes to a channel everyone can read.
- An employee on another computer goes through the producer until a safe link
  exists.
- A message counts as adoption only if it is about real work: tests of the link
  do not.
