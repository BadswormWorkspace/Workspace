# Chain Reaction Lab: playtest checklist

For the owner, and for people who do not know puzzles. Issue #450, prototype of PR #458, written against
commit `53ea25fa`, from its code and the pages of #452 and #453. **Nobody has tried yet whether the puzzles
are clear or fun**; this sheet is how to find out. It is not a pass or fail test and approves nothing.
The sentences in «» are said aloud, in Italian.

## Before

- Open it from the repository: `git fetch origin`, `git worktree add ../chain-lab 53ea25fa`, then open
  `../chain-lab/projects/scrap-arena/chain-reaction-lab/index.html` in Edge (the only browser it was tried
  in). A computer with a mouse and a large window. It has no sound and was not made for a phone.
- One person at a time, who has not seen the puzzles. They do not see this sheet. **If you play alone,
  read only this section, play, and then fill in the rest.**
- Say only: «Prova a risolverlo, e pensa ad alta voce.» Do not explain and do not point. If they ask,
  answer «Tu cosa pensi?». If they are about to give up, give one hint and write it down.
- The page is in English: note whether the person reads English.

## While they play

**Every puzzle**

- [ ] What do they press first? Do they open "How to read it" by themselves?
- [ ] Do they understand that they choose first, press Start, and then watch?
- [ ] Once during a run, ask them to press Pause: «Cosa succede al passo dopo?»
- [ ] When it stops unsolved: «Perché si è fermato?» Do they read the line under the board?
- [ ] After Reset, are their choices where they expected?

**1. The fork**

- [ ] Do they find that A and H need a way (a `?` on each, and Start looks off)?
- [ ] As soon as both have one, before they go near Start: «Quale nodo scatta per primo e quale per
  ultimo? Come va a finire?» Write the answer before any run.
- [ ] Do they notice the preview that appears when the mouse is on Start?
- [ ] Do they understand that G needs two pulses?

**2. Single file**

- [ ] Do they find how to place a token (press it, then a link) and take it back (press the link)?
- [ ] Do they read the short marks on a link as time?
- [ ] After a jam, do they say why it jammed?

**3. Meet at the door**

- [ ] Do they find that pressing S2 changes when it starts (up to 9, then 0 again)?
- [ ] Do they understand the closed gate, and what opens it?
- [ ] Do they understand "all at the same moment"? Do they notice a charge that faded?

## After

- «Spiegalo a qualcuno che non l'ha visto.»
- Show a node of each shape: «Cosa fa questo?»
- «Quale ti è piaciuto di più, e quale di meno? Ne faresti un altro?»

## How to note

One row for each person and puzzle.

| Person | Does puzzles? | Reads English? | Puzzle | Solved: alone / with a hint / no | Understood: yes / partly / no | Where they stopped, in their words | Minutes |
|---|---|---|---|---|---|---|---|
| | | | | | | | |

**Solved is not understood.** *Yes*: they say in their own words why it stopped or why it worked.
*Partly*: they do the right thing but cannot say why. *No*: they press at random.

Put the notes in a comment on #450, without the person's name. Each problem then gets its own issue.

<details>
<summary>Answers, for the observer only (spoilers)</summary>

Each puzzle has one solution.

| Puzzle | Solution | A likely wrong try, and what the page then says |
|---|---|---|
| 1 | A to C, H to G (solved at tick 11) | A to B: "Stalled at tick 6: G needs 2 pulses, has 1" |
| 2 | +1 on S to A, and +1 on A to B (tick 9) | No token: "Stalled at tick 8: N jammed at tick 6, two or more pulses in one tick" (since #504; at `53ea25fa` the page still says "N is jammed") |
| 3 | S2 starts at 3, the +2 on S2 to P (tick 12) | The +2 on P to M, S2 at 3: "Stalled at tick 11: M needs 3 pulses in one tick, got 2 at most" |

</details>
