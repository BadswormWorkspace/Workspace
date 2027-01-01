# Chain Reaction Lab: three node puzzles and their states

Issue #450, deliverable 1, level and encounter designer (rex), 2027-01-01.
Comments: nora. **A proposal, not approved as a rule. A document only.**

The puzzles are made of abstract nodes that pass an **imaginary energy**, called
flux here. Nothing in them stands for a real substance, trigger, structure or
weapon. The lab is separate from the game's own chain reactions (#9, #177) and
changes nothing in them.

## Vocabulary of states

Names in `code` are the ones the overlay (#450, deliverable 2), the event graph
(3) and the prototype (6) are asked to use.

### Time

Time is counted in whole **ticks**. There is no chance anywhere. How long a tick
lasts on screen is a matter of presentation and changes no result.

### Node states

A node is in exactly one.

| State | Meaning | What the player must see |
|---|---|---|
| `idle` | empty | nothing pending |
| `charging` | has some of the pulses it needs | how many of how many |
| `primed` | has all it needs; fires in `hold` ticks (1 unless said) | a countdown |
| `firing` | the tick in which it sends | the pulses leaving |
| `spent` | has fired; ignores everything | done, and not in use |
| `jammed` | took more at once than it can; ignores everything | broken until reset, and why |

Each state must be told apart without colour too.

### Node kinds

| Kind | Rule |
|---|---|
| `source` | starts by itself at its start tick (0 unless the player sets it), then behaves as `primed` |
| `relay` | needs one pulse |
| `collector` | needs N and keeps what it has |
| `meet` | needs N **in the same tick**; with fewer, the charge fades and it goes back to `idle` |
| `narrow` | needs N and keeps them, but **two in the same tick jam it** |
| `selector` | a relay that sends on only the one way the player chose |
| `goal` | not a kind of its own: a mark on a node that must fire for the puzzle to be solved |

Every other node sends on all its open ways at once. A node fires once.

### Links

| Kind | Rule |
|---|---|
| `flux` | one way, with a length of 1 tick or more; `open` or `closed`. It carries `pulse`s, each with the ticks it has left |
| `control` | when its node fires, opens one closed flux link. No length, no pulse |

A node that fires sends nothing on a closed link. A link opened in a tick serves
the nodes that fire from the next tick on.

### The order inside a tick

The result does not depend on the order the nodes are looked at.

1. The pulses that arrive in this tick are added up, node by node.
2. Each node that is `idle` or `charging` takes its sum once: it jams, fades,
   charges or becomes `primed`.
3. Every `primed` node whose countdown has ended fires, then is `spent`; the
   others count down.

A pulse that reaches a node in any other state is lost. A pulse sent in tick `t`
arrives in `t + length`. A node that becomes `primed` in tick `t` fires in
`t + hold`, so a relay sends in the tick after it receives.

A fade leaves no state behind (the node is `idle` again), so the player has to
be shown that it happened.

### What the player does

**Everything is chosen before the start**, then the reaction runs by itself. A
puzzle offers some of:

- set a `selector`'s way (it has none until the player chooses, and the reaction
  does not start until each has one; the player is told which is missing);
- place **delay tokens** on flux links, one token a link: `+1` or `+2` ticks of
  length;
- set a source's start tick on a dial.

### The puzzle's states

| State | Meaning |
|---|---|
| `setup` | the player is choosing |
| `running` | ticks advance |
| `solved` | every goal has fired |
| `stalled` | not solved, and nothing can happen any more: no pulse on its way, no node `primed`, no source still to start |

`reset` goes back to `setup` with the player's choices kept, and every node,
link and pulse as at the start.

### Events

`source_started`, `pulse_sent`, `pulse_blocked`, `pulse_arrived`,
`pulse_wasted`, `node_charged`, `node_primed`, `node_faded`, `node_jammed`,
`node_fired`, `link_opened`, `puzzle_solved`, `puzzle_stalled`, `puzzle_reset`.

`puzzle_reset` is a name without an event: a reset throws the list away with the run.

`pulse_blocked`: a node fires and a way it would send on is closed, so nothing
leaves. A `selector`'s unchosen ways are not blocked. `pulse_wasted`: a pulse
reaches a node that can no longer use it.

### Cases at the edges

None of them arises in a way that changes the three puzzles. They were raised by
ilan, building the event graph (#454).

- The last goal fires while other pulses travel: the puzzle is `solved` at the
  end of that tick, and the rest stops.
- More than N pulses at once on a `collector` or a `meet`: it is complete. The
  extra ones have no `pulse_wasted`: the list shows every arrival and then the
  node, and that is enough.
- A link that enters a `source` is not allowed: such a puzzle is rejected.

## The puzzles

One new idea each. In the tables, `->` is a flux link and the number its length.
A node that is not called a source, a selector, a collector, a meet or a narrow
node is a `relay`.

### 1. The fork: choose the way

**Idea:** a goal that needs two pulses is not reached by the shortest way.

```
S --> A? --> B -----------------------> G   (collector, 2)  [goal]
      |                                  ^        ^
      +--> C --> D ----------------------+        |
           |                                      |
           +--> E --> H? -------------------------+
                      |
                      +--> X
```

`A?` and `H?` are selectors.

| Links | Lengths |
|---|---|
| S->A, A->B, A->C, B->G, C->D, C->E, D->G, E->H, H->G, H->X | 1 each |

**The player chooses:** the way of `A` and of `H`.

**Solved by:** `A` to `C`, `H` to `G`.

**Tempting and wrong:** `A` to `B` goes straight to the goal and brings one pulse
of the two: `G` stays `charging`. `H` to `X` sends the second pulse into a dead end.

### 2. Single file: keep them apart

**Idea:** the same delay that separates two pulses at one place can press them
together at another.

```
S --> A --> N
      A --> B --> N
            B --> M
S --> C --> N
      C --> M

N: narrow, 3  [goal]        M: narrow, 2  [goal]
```

| Link | Length |
|---|---|
| S->A | 1 |
| A->N | 3 |
| A->B | 1 |
| B->N | 1 |
| S->C | 3 |
| C->N | 1 |
| B->M | 1 |
| C->M | 2 |

**The player places:** two tokens of `+1`, on two different links.

**Solved by:** one on S->A and one on A->B. The pulses then reach `N` in ticks 6,
7 and 8, and `M` in 7 and 8.

**With no token,** all three reach `N` in tick 6 and it jams, while `M` lights:
half of the puzzle works and the failing place is plain. **No single token
solves it.**

### 3. Meet at the door: be there together

**Idea:** three pulses must arrive in one tick, and one road is shut until the
reaction itself opens it.

```
S1 --> J --> K              K ··> opens P->M
S1 --> A --> B --> M
S2 --> P ==> M              (==> is shut at the start)
S2 --> Q --> M

M: meet, 3  [goal]
```

| Link | Length |
|---|---|
| S1->J | 2 |
| J->K | 2 |
| S1->A | 2 |
| A->B | 1 |
| B->M | 5 |
| S2->P | 1 |
| P->M (closed at the start) | 3 |
| S2->Q | 2 |
| Q->M | 4 |

`K` has a control link to P->M. `S1` starts in tick 0.

**The player chooses:** the start tick of `S2`, and where to place one token of
`+2`.

**Solved by:** `S2` in tick 3 and the token on S2->P. All three reach `M` in tick
11.

**Tempting and wrong:** the token on P->M makes the three lengths match just as
well, but `P` then fires before `K` has opened the link: its pulse is never
sent, and the two others fade at `M`.

## How they were checked

A throwaway script, not committed, ran the rules above on every choice a player
has in each puzzle (for puzzle 3, every token link with start ticks 0 to 29).
**Each puzzle has exactly one choice that solves it,** the one written above.
This checks the rules on paper: no prototype exists and no person has tried
them.

## Calls made here, open to change

- **Everything chosen before the start.** The other way, starting `S2` with a tap
  while the reaction runs, asks for a reflex of one tick; these are puzzles of
  reasoning. A tap can be added later without changing the states.
- **One solution a puzzle.** It makes them easy to check; a sandbox with several
  would be a different aim.
- **How far ahead the player sees.** While the reaction runs, the next tick,
  exactly. Before the start, the whole chain in the first puzzle only (lena's
  proposal for the overlay): in the others, seeing the end before starting would
  turn the puzzle into trying every choice.
- **`goal` as a mark, not a kind,** so that any kind can be a goal.
- Lengths are meant to be read off the drawing: the overlay has to show them.

## Not here

The look and sound (deliverable 4), the overlay (2), the architecture (3), the
checks (5) and the prototype (6). Nothing of the plan of the move to Unreal.
