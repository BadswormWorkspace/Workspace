# Chain Reaction Lab: a first play of the prototype

Issue #450, for the owner's decision on #458. Played on 2027-01-02 at `5e0a5a33` (#480, on top of #458), from a
test copy served on the same machine, by mouse, at 1600×900, in the Chromium of the test tool. The page also
opens from disk in Edge (first screen only). Nothing in the prototype was changed.

**This is not a first-time player.** Before playing I had read the puzzles of #453, the code and the
solutions. So it says nothing about whether somebody new understands; for that there is
`chain-reaction-lab-playtest-checklist.md`.

## In short

All three puzzles can be lost and solved with the mouse. I met no crash, no stuck state and no outcome that
differed from the rules. What I found is about what the screen tells somebody the first time. Whether that is
enough to merge #458 is the owner's call.

## What I played, and what the screen told

| Puzzle | What I did | The screen told me | It did not tell me |
|---|---|---|---|
| 1. The fork | A to B: stalled. A to C: solved at tick 11 | which selectors lack a way; the preview; why it stalled (`G needs 2 pulses, has 1`) | that a node is pressed to choose its way |
| 2. Single file | no token: N jammed. `+1` on S to A and on A to B: solved at tick 9 | that N jams on two at once; where the tokens lie | what `+1` is before it is pressed |
| 3. Meet at the door | nothing chosen: stalled. `+2` on P to M, S2 at 3: stalled. `+2` on S2 to P: solved at tick 12 | the closed gate and what opens it; `P sent nothing`; `got 2 at most` | when each pulse reaches M |

Also tried: Pause with the `Next` list, Reset (choices are kept), Replay, and the S2 dial, which goes from 9
back to 0.

## Where I stopped

Nowhere, because I knew the answers. Where I **guess** a new player would stop:

1. Puzzle 1, the first action: the page asks for a way and does not say to press the node.
2. Puzzle 2: two buttons say `+1` and nothing else, and the page already says `Ready to start`.
3. Puzzle 3: the two other arrival times at M have to be worked out from the lengths and the one-tick wait at
   each node. The run only says that M faded.

## Defects

| Issue | Defect |
|---|---|
| #499 | "How to read it" leaves out signs the puzzles use: the cross of a fired node, the gate, the tokens, the dial, the faded ring |
| #500 | The screen does not say that nodes are pressed, or what the `+1` and `+2` buttons are |
| #501 | N jams at tick 6; the line at the end says `Stalled at tick 8: N is jammed, two or more pulses in one tick`, 8 being when the run ended |
| #502 | Replay runs the earlier choices and nothing says so, even when it ends in `Solved` |

## Noticed, not filed

These may be as intended; they are for the owner or the designer.

- In puzzle 1, pointing at Start shows the ending, so the choices can be tried without running any.
- S2 `start 0` fires at tick 1. It follows the rules (a node fires one tick later), which only "How to read
  it" says.
- In a 1366×657 window, about a small laptop, "How to read it" is below the first screen.

## Not checked

Keyboard, the Step button, a screen reader, a view without colour, Firefox, and any other person.
