# Chain Reaction Lab: the event graph, and where Unreal begins

> **Proposal, on paper** (issue #450, deliverable 3), by ilan-gameplay-programmer, 2027-01-01.
> No code of it exists yet. dante reviews the part on Unreal after trial window 4.
> The names, the rules of a tick and the puzzles are rex's, in `chain-reaction-lab-puzzles.md`
> (pull request #453, read at `94c4128c`), a proposal too. Where the two differ, that page wins.

Video game only. Puzzles of abstract nodes that pass each other **flux**, an imaginary energy.
Nothing here stands for a real substance, device or building.

## In short

- **The puzzle is a small program that knows nothing of pictures, sound, time or engine.** It takes
  a puzzle and the player's choices, and gives a list of events. Same input, same list, always.
- **Everything on screen is drawn from that list.** The browser page and, one day, Unreal are two
  ways to show it. Neither can change it.
- **Reset is a new start, not an undo.** So nothing can be left over from the run before.
- **It shares nothing with the garage,** nor with the chain reactions already in the game (#9, #177).

## The three pieces

| Piece | Knows | Never does |
|---|---|---|
| **Puzzle** (data) | nodes, links, their numbers | change during a run |
| **Core** (rules) | the puzzle, the choices, the state of this run | draw, play a sound, read a clock, draw lots, read a file |
| **View** (page or Unreal) | the events, and a copy of the state to read | decide anything of the puzzle |

Only two things cross the border between core and view:

- **view to core:** start this puzzle with these choices, go on one tick, reset;
- **core to view:** the events of that tick, and a copy of the state.

## The data

| Thing | Fields |
|---|---|
| Node | `id`; `kind`; `goal` or not; `hold`, the ticks from complete to firing, 1 unless said; `need`, for collector, meet and narrow |
| Flux link | `id`, `from`, `to`, `length` in ticks, 1 or more; `closed` at the start or not |
| Control link | the node it starts from, and the flux link it opens |
| What the player may choose | which selectors, which tokens and how many, which sources have a dial and up to which tick |
| The choices of one run | the way of each selector, the link of each token, the start tick of each source |

Kinds: `source`, `relay`, `collector`, `meet`, `narrow`, `selector`. `goal` is a mark that any kind can carry.

**Every choice is made before the start,** so a run has one input and not a stream of them.

**All numbers are whole.** No fractions anywhere, so a browser and a C++ program cannot round
differently.

**A puzzle is checked before it starts** and refused with the reason: two things with the same id, a
link to a node that is not there, a length or hold under 1, a number that is not whole, a field
nobody knows, no goal. The choices are checked too: two tokens on one link, a token the puzzle does not
give, a selector with no way. What is refused does not run halfway.

## One tick

The order is rex's, with the start of the sources, the opening of links and the judgement of the end
written as steps of their own. The order of the nodes in the file never matters.

1. **Sources** whose start tick this is are complete (`primed`).
2. **Arrivals** are added up for each node.
3. **Each node changes once,** with its whole sum: it charges, is complete, fades or jams.
4. **The nodes that were waiting and have reached zero fire:** their pulses leave, they become
   `spent`. The others count down by one.
5. **Links are opened** by the nodes that fired. They count for pulses that leave from the next tick.
6. **The end is judged:** solved, stalled, or go on.

A pulse that leaves at tick *t* arrives at *t* + `length`, tokens included. A node complete at tick *t* fires at
*t* + `hold`. Both are 1 or more, so nothing can cause something else in its own tick, and a tick
cannot go round in circles.

**Every run ends, and we know by when.** A node fires once at most, so a link is used once at most.
Once every source has started, some node is waiting or some pulse is travelling until the end. So a run lasts at most the
last start tick, plus all the holds, plus all the lengths with their tokens. No arbitrary limit is needed. This
holds only while no node can fire twice: a node that recharges would need a limit written in the
puzzle, and a third ending.

## The list of events

rex's events, each with its tick and the id of its node or link. **Their order is part of the rules:**
without it two correct programs would write different lists.

- Inside a tick, the six steps above, one after the other.
- Inside a step, by id: nodes in steps 1, 3 and 4, links in steps 2 and 5. Ids are compared by the code
  of their characters, not by the language of the computer.
- In step 1 a source's `source_started` comes before its `node_primed`. In step 4 each node's
  `node_fired` is followed at once by what its own links do, by the id of the link.

A source S feeds a relay A and a collector C that needs 2, and A feeds C too:

```text
S --1--> A --2--> C --1--> G        S --2--> C        every hold is 1

0 source_started S     3 pulse_arrived S-C      6 node_fired C
0 node_primed S        3 node_charged C 1/2     6 pulse_sent C-G
1 node_fired S         3 node_fired A           7 pulse_arrived C-G
1 pulse_sent S-A       3 pulse_sent A-C         7 node_primed G
1 pulse_sent S-C       5 pulse_arrived A-C      8 node_fired G
2 pulse_arrived S-A    5 node_primed C          8 puzzle_solved
2 node_primed A
```

**Two things happen without an event today,** and the player would see a pulse vanish with no reason:
a pulse that reaches a node that can no longer use it, and one that cannot leave because its link is
closed. I propose `pulse_wasted` and `pulse_blocked`.

`firing` lasts less than a tick: at the end of the tick the node is already `spent`. A view that wants
to show it uses the event `node_fired`, not the state.

## Reset, replay and preview

- **Reset** throws the run away and goes back to choosing, with the player's choices kept, as rex asks.
  The choices are kept by the view. The puzzle is never written to, so there is nothing to clean.
- **Replay** is the puzzle and the choices. That is all a saved run or a report of a fault
  needs.
- **Preview**, for lena's overlay: the same core runs on a copy, ahead of time. There is no second set
  of rules to keep in step. How much of it the player may see is rex's and lena's choice: today the next tick while
  the reaction runs, and the whole chain before the start in the first puzzle only.

## The view, and time

The core counts ticks and does not know how long one lasts. The view decides: one tick at a time on a
button, or several a second.

- **A slow picture never skips a tick.** The view may fall behind and catch up. It may not drop events.
- **Between two ticks the view may move a pulse smoothly.** That is drawing only, and nothing reads it.
- **An effect or a sound starts from an event,** and its end tells the core nothing. A puzzle goes the
  same with every effect turned off.
- **Colors are not enough:** the state must be readable by shape or text too. How is lena's page.

## In Unreal, one day

Nothing of this is asked now: no window, and not part of the plan of the move (#430).

| | |
|---|---|
| **The core** | plain C++ that includes nothing of Unreal, in a folder of its own, tested by a small program outside the engine. The trial already does this for its own rules (`Source/ScrapTrial/Rules/`, #429) |
| **The adapter** | the only part that knows both. It asks for a tick at a steady pace, and turns each event into light, movement or sound |
| **Physics** | never decides. Things may move about for show. Whether a pulse arrives is a number in the core |
| **The same answers** | the prototype's saved runs (puzzle, choices, expected list) are the tests of the C++ core. Both must give the same text |

**Separate from the garage** means that it can be checked:

- neither includes a file or a type of the other, and neither reads the other's data or saves;
- a lab puzzle gives no scrap and no parts;
- deleting the lab's folder leaves the game building and its tests passing.

The same goes for the game's own chain reactions, which work on cubes, health and distance. The lab
has none of the three.

**For dante to judge, after window 4:** whether the core should be a module of its own or a folder
beside the trial's rules; what keeps the steady pace; whether the adapter should get the events
of a tick together or one by one.

## How we know that it holds

| Check | Passes when |
|---|---|
| Same input twice | the two lists are the same text |
| Nodes, links and choices in another order in the file | the same list |
| Reset in the middle, then the same choices | the same list as a fresh run |
| All at once, or one tick at a time with a preview at every tick | the same list |
| The longest run | never over the limit above |
| The puzzle after a run | not changed |
| Each broken puzzle of a small set | refused, with its reason |
| rex's puzzles | the list written by hand beforehand, not copied from the program |
| Every choice a player has in rex's puzzles | one solves each, the one on rex's page |

**Tried already, with throwaway scripts that are not kept.** rex's three puzzles, written again from the
page and not from rex's script: every choice, and up to start tick 29 for the third. Each has one solution,
the one on the page, and the wrong ways I followed step by step fail as the page says.

The first version of rex's rules, on 5,000 random graphs of 3 to 11 nodes, with sources started at
different ticks but no tokens. Order in the file, reset and the longest run: no failure. With the events written in the
order of the file instead of by id, 4,995 of the 5,000 lists changed, though every run ended the same way
and at the same tick: that is why the order is a rule. The preview was tried on an earlier and simpler
set of rules, 2,000 graphs, no failure. This shows that the rules hold together, not that the
puzzles are good, and says nothing of Unreal.

## The prototype (deliverable 6)

After this page and rex's. In `projects/scrap-arena/chain-reaction-lab/`, on its own branch:

- the core, one file of JavaScript that does not know the page;
- the puzzles, as data;
- one page that opens from disk, with no network, no library and nothing to install;
- the checks above, run with `node --test`. The repository's CI does not run them today, so the
  pull request carries their output.

Whether it is merged is the owner's decision (#450).

## To settle with rex

My proposal is what the prototype does until rex says otherwise. None of these changes the three puzzles.

| | Question | Proposal |
|---|---|---|
| 1 | The last goal fires while other pulses still travel. Does the rest run? | No: solved at the end of that tick, and the run stops. In the three puzzles nothing is left by then |
| 2 | More than N pulses together at a collector or a meet | N or more is complete. The extra is lost |
| 3 | A selector with no way chosen | the run does not start, and says which one |
| 4 | Can a link go into a source? | No: the puzzle is refused |
| 5 | `pulse_wasted` and `pulse_blocked` | add both. The third puzzle needs the second: with the token on `P->M` the pulse never leaves, and nothing in the list says so |

## Not checked

- Nothing was run in Unreal, and no page was drawn.
- Whether the puzzles are clear or fun: that is rex's, lena's and quinn's part.
- The speed with many nodes was not measured. The lab is meant for a few dozen at most, and that is an
  assumption.
