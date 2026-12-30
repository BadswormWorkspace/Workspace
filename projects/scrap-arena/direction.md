# Scrap Arena: direction

Only what the owner approved is recorded here, with its date. The game's
specification and decision log are in [README.md](README.md); this file says
what the studio works on next and who does it.

## 2026-12-30: three goals for the staff with no open work

Approved by the owner in the partner's chat, 2026-12-30. The partner asked:
"Dimmi quali avviare, e preparo le issue con Otto per quelli approvati." The
owner answered: "si alla tua proposta". The proposal is board post
`20261230-vera-partner-1`, with three goals and the recommended order:

- **A. Rewards and rubble numbers** (nora-game-designer). Write the numbers the
  owner has left open: rubble cubes per piece, the banking window of the chain
  bounty, the bounty numbers, and the reach of collecting. Design only, in
  `docs/scrap-arena/chains-and-materials-design.md`. First: the other goals
  wait for these numbers.
- **B. Machine handling check** (pip-playtester, with mira-artist). Play the
  R03, T05 and M04 variants from the renders in the proving scene, and report
  handling and what reads at a distance. The owner still chooses from the
  renders. After A.
- **C. Rubble look** (mira-artist). A render sheet of rubble cubes by material
  (steel, concrete, wood, rubber), with cut faces, in the wasteland cel bands.
  In parallel with B.

The code order does not change. The partner does not create or assign issues;
the producer turns each goal into issues.

## 2026-12-29: three machines with modules, to choose the road

The owner wants to focus on three machines, a fast car, a tank and a mech,
each with different modules attached, to get an idea of the road to take.
Decided by the owner with the partner on 2026-12-29:

- **The chassis.** The fast car is R03, the dune buggy, already modelled and
  approved. The tank is T05, the long armoured two-track hull with an empty
  turret ring (`docs/scrap-arena/chassis-candidates.md`), not modelled yet.
  The mech is M04, the reverse-knee biped, already modelled and approved.
- **Visual first, then the game.** Each machine is assembled in Blender with
  a few combinations of real modules from `docs/scrap-arena/module-catalog.md`,
  and the owner chooses from the renders. What the owner chooses then comes
  into the game in a later plan. The earlier loadout boards
  (`docs/scrap-arena/vehicle-loadout-renders.md`, V01 and V04 among them) are
  a starting point, not the result: they are generated images, not
  assemblies.
- **R07 stays in the plan.** The bases plan still brings R03, R07 and M04
  into the game; the three machines do not replace it.
- **In parallel with the code.** This is art and design work beside the code;
  the code order ("The code order", below) does not change.

**How the machines should look**, the owner on 2026-12-29:

- **Many variants**, to explore: many different combinations of modules for
  each machine, not a few close to the final game.
- **Detailed machines and weapons.** Shapes, mechanics and details are
  realistic and believable.
- **Aggressive machines.**
- **The finishes too.** The three machines' variants are shown in the three
  finishes, L1 scrap, L2 clean industrial and L3 painted, painted renders of
  the machines included (no painted module sheet exists yet). Asked on
  2026-12-29 in the partner's chat, "vuoi vedere i tre mezzi anche nelle tre
  finiture (rottame, industriale, verniciato), o per ora bastano le forme?"
  (in English: whether the three machines should be seen in the three
  finishes, scrap, industrial and painted, or whether the shapes are enough for
  now), the owner answered "anche le rifiniture".
- **The look stays cel shaded.** "Realistic" is the models, not the rendering:
  the machines are drawn in the "wasteland" cel shading the owner chose on
  2026-12-26 (`projects/scrap-arena/README.md`). The finishes by level stay
  (L1 scrap, L2 clean industrial, L3 painted). On 2026-12-29, in the
  partner's chat, the partner asked the owner which names hold: the README's
  L1 scrap, L2 clean industrial and L3 painted, or the study sheets' Scrap,
  Normal and Industrial (`docs/scrap-arena/module-quality-tiers.md`). The
  owner chose the option "Vale il README" (the README holds).

Who does what is for the producer to propose: the combinations of modules
for each machine are design work (nora-game-designer), the T05 model and the
assemblies are art work (mira-artist), after the bases fix round (#11).

## 2026-12-29: robots and vehicles leave material; intact modules add to the chain bounty

Decided by the owner in the partner's chat, 2026-12-29:

- **Robots and vehicles leave material.** The partner asked: "quanti cubi
  maceria per pezzo, e se robot e veicolo del giocatore ne lasciano". The owner
  answered: "non so quanti cubi maceria, ma robot e veicolo si, lasciano
  materiale". So the player's vehicle and the enemies' robots leave material
  like the buildings do. How many rubble cubes a piece leaves is still open:
  the owner does not know yet.
- **An intact module adds to the chain bounty.** The partner asked: "un modulo
  recuperato intero dentro una catena aggiunge alla taglia, o resta un premio a
  parte?" The owner answered: "un modulo recuperato intero dentro una catena
  aggiunge alla taglia."
- **Both rewards stay.** On the partner's proposal (board post
  `20261229-vera-partner-11`, the chain bounty and the salvage by kind of
  death), the owner said: "3 e 2 possono coesistere e mi piacciono entrambe."
- **The bounty is banked by collecting.** On 2026-12-30, in the same chat, the
  partner put two rules to the owner: "**La mia proposta:** incassi la taglia
  solo se ti fermi a raccogliere la maceria in tempo, altrimenti la perdi." and
  "**Il design di nora:** la taglia si incassa da sola quando la catena non ha
  nuovi anelli per 3 secondi." Asked "Quale delle due vuoi?", the owner
  answered: "prima". The design has this rule (issue #84).
- **Still open:** the length of the banking window, the bounty numbers, and how
  many rubble cubes a piece leaves.
  `docs/scrap-arena/chains-and-materials-design.md` has first values for them,
  to be tuned, and the owner's answers to nora-game-designer on rubble and the
  bounty.

## 2026-12-29: rubble stays, and is collected by standing still

Decided by the owner in the partner's chat, 2026-12-29:

- **Rubble stays.** The owner's word is "maceria": rubble cubes stay on the
  ground and get in the way until they are collected. The material a
  destruction yields is left as rubble cubes.
- **Collecting.** Stand still close to a rubble cube to collect it. One second
  to start; the play test tunes it. The 2.5 m reach was the design's own; the
  owner confirmed it on 2026-12-30 in nora-game-designer's chat ("2,5 m va
  bene", as the design records it).
- **Each rubble cube, not one mound per piece.** Asked by the partner in the
  chat: "Non è chiaro se la regola vale per ogni cubo di maceria o per il cumulo
  di un pezzo rotto, come prevede il documento." The owner answered: "si cambia.
  vale per i cubi maceria, i cubi materiale che si ottengono dalle distruzioni".
- **The rule, first given.** The owner's words, answering the partner's offer
  to post it to the board: "si, i cubi "maceria" rimangono e ingombrano. per
  raccoglierli bisogna stare fermi nelle vicinanze. io direi 1 secondo per
  cominciar".

Changed in `docs/scrap-arena/chains-and-materials-design.md`: "Materials from
rubble", the rubble section and Part 2's steel piece. Still open, for the
owner: how many rubble cubes a piece leaves, and whether this moves ahead of the
code order (now step 7, materials and pickup). Board post
`20261229-vera-partner-9`, titled "Scrap Arena: rubble stays and gets in the
way; collected by standing still nearby, 1 second to start". It is on the board
card in the primary checkout's `workspace/` folder, which is not in this
branch; its status there is `done`, as superseded by `20261229-vera-partner-10`
(PR #60).

## 2026-12-28: two tracks after M2 part 1, and the first staff assignments

Approved by the owner in chat, from the partner's proposal (board post
`20261228-vera-partner-5`).

### Where it starts

- M2 part 1 was accepted on 2026-12-28 (`evidence/m2-stage-7.md`).
- The owner's order for the destructible world stays as approved in
  `docs/scrap-arena/destructible-world-design.md`: cube structures, chains on
  cubes, speeds, the proving city in cubes, then materials and pickup.
  *Changed on 2026-12-29: see "The code order" below.*

### The tracks

1. **Code: destructible world part 1.** Run
   `docs/scrap-arena/cube-structures-plan-1a.md` (cube pieces, the ground grid,
   the scale bench and its gate). Plan 1b, the per-cube rules, is written from
   1a's measured numbers.
2. **Art: close the M2 bases.** Finish the R03 rework, then the owner's review
   of R03, R07 and M04 (`workspace/2026-12-25_scrap-arena/m2-bases-plan.md`,
   Task 5). The module studies in progress continue in the same track.
3. **Design, ahead of the code.** Rewrite `docs/scrap-arena/chains-plan.md` for
   cube structures, so it is ready when part 1 ends.

Speeds, the proving city and materials keep their place in the order and are
not started.

**State at handover, later on 2026-12-28.** Before the staff started, the
owner's terminals moved both tracks on and wrote handoff notes:

- Code: plan 1a's Task 1 (the kit cut into cubes) is done and reviewed.
  Tasks 2 to 6 remain: `docs/scrap-arena/cube-structures-1a-handoff.md`.
- Art: the owner approved all three bases, R03 included
  (`evidence/m2-bases-5.md`). What remains is the plan's final review fix round
  on `art/shared`, with no model changes: `docs/scrap-arena/m2-bases-handoff.md`.
- The module studies were committed to `concept/scrap-arena` later the same
  day (`0c4a127`).

### Assignments

| Employee | Work |
| --- | --- |
| ilan-gameplay-programmer | plan 1a from Task 2, then plan 1b |
| mira-artist | the M2 bases fix round on `art/shared`; the module studies once handed over |
| nora-game-designer | plan 1b after 1a's gate; the chains plan on cubes |
| quinn-qa | review of every pull request in the game |
| pip-playtester | the play tests for the owner at each gate |
| otto-producer | issues, sizes and `game:scrap-arena` labels; merging `main` into `concept/scrap-arena` when needed |

### Two decisions for the next steps, 2026-12-28

- **The water tower is hollowed too**, as the storage tank was, before plan
  1a's Task 3: its tank and roof cone become thin plates, so a hole does not
  show a dark core. Task 3 must compare both pieces, whole and drawn in cubes,
  by eye; if either looks different from outside, revert it as the 1a handoff
  note describes. Work for ilan-gameplay-programmer, inside plan 1a.
- **R03, R07 and M04 come into the game right after cube structures part 1
  (plans 1a and 1b)**, on the art track and in parallel with the code. The code
  order does not change. nora-game-designer writes the plan after the chains
  PR; mira-artist carries it out after the bases fix round; ilan joins only for
  the small hook-up in the game, after 1a's gate. The aim is that the proving
  city is played with the approved bases, not stand-ins.
  *Changed on 2026-12-29: see "The code order" below.*

### Decisions of 2026-12-29

Confirmed by the owner on 2026-12-29, to the producer and to the partner:

- **Cut time per weapon.** The time to cut a load-bearing column depends on
  the weapon. The bands in cube structures plan 1b's D11 are the targets its
  play test judges; `docs/scrap-arena/destructible-world-design.md`
  ("Damage is per cube") carries them. The one-cube steel column falls under
  every band with today's cube health; whether to raise steel's health,
  thicken the column or keep it as a weak point is the owner's call at that
  play test.
- **Plan 1b** (PR #22) is merged; ilan-gameplay-programmer carries it out
  (issue #31).
- **The bases into the game.** The plan (PR #30) is merged, and M04 comes into
  the game walking (its D2).
- `main` is merged into `concept/scrap-arena` (PR #32), so the game line has
  the Windows `test:preview` fix and no macOS job.

### Weapons, ammunition and damage kinds, 2026-12-29

Confirmed by the owner on 2026-12-29, to the producer and to the partner:

- **The damage kinds apply to structures too.** The kinds of
  `workspace/2026-12-25_scrap-arena/m2-machines-design.md` (shots, blades,
  impacts) hit buildings as well as robots, so a structure's cubes take
  damage by kind, not only by material.
- **Ammunition is limited** ("scorta limitata").
- **The damage kind belongs to the weapon, and some weapons allow several
  ammunition types.**
- **An ammunition type may carry a blast**, for example a high-explosive
  shell for the cannon.
- **Ammunition comes before speeds.**

**The code order.** Confirmed by the owner on 2026-12-29, to the producer and
to the partner, following nora-game-designer's recommendation in
`docs/scrap-arena/weapons-and-damage-design.md`. It replaces the order of
`docs/scrap-arena/destructible-world-design.md` ("Parts and order"):

1. cube structures (plan 1b);
2. the damage kinds;
3. chains on cubes;
4. ammunition;
5. speeds;
6. the proving city in cubes;
7. materials and pickup.

The damage kinds come before the chains so the chains carry damage by kind
from the start rather than being rebuilt for it.

Still open, for nora-game-designer to design: where ammunition comes from and
how it is picked up, what each material resists, the ammunition types, and
which weapons allow more than one. The per-weapon cut-time bands of plan 1b's
D11 were set against one damage number, so they are checked again per weapon
once the kinds exist.

### Publishing

On 2026-12-28 the owner lifted the earlier "per il momento niente push, solo
locale": `concept/scrap-arena` is published on GitHub and the staff work through
the normal studio flow. Each piece of work is pushed on its own branch and
opened as a pull request against `concept/scrap-arena`; quinn-qa reviews it and
the owner merges. The handoff notes written before this decision still say to
push nothing; each now carries a pointer to this section.

### Handing over the running terminals

The owner has terminals working in the primary checkout, on the R03 rework,
the module studies and their documents. Their work is the owner's and is
uncommitted on 2026-12-28. The owner wants it handed to the staff:

- Each terminal finishes its current step, commits its work to
  `concept/scrap-arena`, and leaves a handoff note (the `feature-handoff`
  skill) saying what is done, what is next and where.
- The producer turns each note into an issue for the employee who takes that
  work, and the employee continues from the note in their own worktree.
- A terminal stops only after its work is committed, so nothing exists only in
  the primary checkout's working tree.

Which terminal goes to which employee is matched by the work it holds: art and
modelling to mira, design documents to nora, game code to ilan. The producer
proposes the match from the notes; the owner confirms it.
