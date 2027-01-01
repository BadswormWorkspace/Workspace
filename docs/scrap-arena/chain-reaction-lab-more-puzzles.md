# Chain Reaction Lab: three further node puzzles

Issue #450, level and encounter designer (rex), 2027-01-01.
**A proposal, not approved as a rule. A document only.**

Three puzzles that follow the three of `chain-reaction-lab-puzzles.md` (PR #453).
The rules, the node kinds, the state and event names and what the player may do
are the ones of that page: nothing is added here. The nodes pass the same
**imaginary energy**, and nothing in them stands for a real substance, trigger,
structure or weapon.

| Puzzle | New idea |
|---|---|
| 4. First come | a node fires once, so the first pulse to arrive decides when |
| 5. Who can wait | a `collector` keeps its charge and a `meet` does not |
| 6. Break one | jamming a node on purpose |

In the tables, `->` is a flux link and the number its length. A node that is not
called a source, a selector, a collector, a meet or a narrow node is a `relay`.
`S` is the source and starts in tick 0.

## 4. First come: both roads must be slow

**Idea:** `H` has two roads in and fires on whichever pulse comes first. Its way
out is shut until `K` opens it.

```
S ------------> H ==> G   [goal]      (==> is shut at the start)
S --> A ------> H
      A --> K                         K ··> opens H->G
```

| Link | Length |
|---|---|
| S->H | 2 |
| S->A | 1 |
| A->H | 1 |
| A->K | 1 |
| H->G (closed at the start) | 1 |

**The player places:** one token of `+2` and one of `+1`, on two different links.

**Solved by:** `+2` on S->H and `+1` on A->H. Both pulses reach `H` in tick 5,
`K` fires in that tick, `H` in tick 6, and `G` in tick 8.

**Tempting and wrong:** the two tokens the other way round. The short road then
arrives in tick 4 and `H` fires in tick 5, the same tick in which `K` opens the
way: one tick too early, and the pulse does not leave (`pulse_blocked`). A token
on S->A holds `K` back as much as it holds the road, so it gains nothing.

## 5. Who can wait: the keeper holds the key

**Idea:** one goal can wait for its second pulse, the other cannot; and the one
that can wait is the one that opens the other's way out.

```
S --> C                S --> M
S --> X? --> C | M     S --> Y? --> C | M

C: collector, 2          C ··> opens M->G
M: meet, 2  [goal]       M ==> G   [goal]
```

| Link | Length |
|---|---|
| S->C | 2 |
| S->M | 2 |
| S->X | 1 |
| S->Y | 2 |
| X->C | 1 |
| X->M | 3 |
| Y->C | 1 |
| Y->M | 1 |
| M->G (closed at the start) | 1 |

`X` and `Y` are selectors, each with two ways: to `C` or to `M`.

**The player chooses:** the way of `X` and of `Y`, and where to place one token
of `+2`.

**Solved by:** `X` to `C`, `Y` to `M`, the token on S->M. `C` has its two pulses
in ticks 3 and 4 and fires in tick 5; `M` gets its two together in tick 5 and
fires in tick 6, with the way out open.

**Tempting and wrong:**

- both selectors to `C`: `C` fills, and `M` has one pulse that fades;
- both selectors to `M`, with the token on S->M: `M` lights, and nothing leaves,
  because `C` has one pulse of two and has opened nothing;
- `X` to `M` and `Y` to `C`: no placing of the token brings two pulses to `M` in
  the same tick.

## 6. Break one: the node in the way

**Idea:** `J` fires a pulse that lands on the goal together with another and jams
it. The way to save the goal is to jam `J` first.

```
S -------> J --> N
S --> R --> J
S --> A ---------> N
S --> B ---------> N

J: narrow, 1        N: narrow, 2  [goal]
```

| Link | Length |
|---|---|
| S->J | 2 |
| S->R | 1 |
| R->J | 1 |
| J->N | 1 |
| S->A | 2 |
| A->N | 1 |
| S->B | 3 |
| B->N | 1 |

**The player places:** one token of `+1`.

**Solved by:** the token on S->J. The two pulses reach `J` together in tick 4 and
it jams; `N` then takes `A` in tick 5 and `B` in tick 6, and fires in tick 7.

**With no token,** `J` fires and `N` jams in tick 5.

**Tempting and wrong:** the token on J->N, to move the troubling pulse out of the
way, only moves the jam to tick 6. The same happens by holding `A` back, and
holding `B` back changes nothing at tick 5.

## How they were checked

Two throwaway scripts, not committed, ran every choice of the selectors and
every placing of the tokens, including leaving some or all of them unused: one
with its own reading of the rules of the first page, one calling the rules of the
prototype (`core.js` of PR #458 at `53ea25fa`). Both find that **each puzzle has
exactly one choice that solves it,** the one written above; in the prototype's
rules it is solved in tick 8, 8 and 7. These three puzzles are not in the
prototype's page, nothing of them has been drawn or played there, and no person
has tried them.

## Calls made here, open to change

- **No new rule.** The prototype's rules take the three puzzles without a change.
- **One solution a puzzle,** as in the first three.
- **A jam as a tool** (puzzle 6). The overlay has to show the jam of `J` and why
  it happened, as it does for a goal: here it is the step that wins.
- **No order of play is proposed:** how hard each one is cannot be told before
  somebody tries them.
