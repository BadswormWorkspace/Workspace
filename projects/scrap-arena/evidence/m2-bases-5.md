# M2 bases evidence, task 5: the owner's review of R03, R07 and M04

Dates: 2026-12-27 and 2026-12-28. Every verdict below is the owner's own,
given in the chat in Italian and quoted as given. The renders the owner saw
are Blender renders in the cel look, not the game: the game does not read
R03, R07 or M04 yet.

## What the owner saw

- **The lineup.** The vehicle and the tank next to R03, R07 and M04, at one
  scale, from the front three-quarter and from the side:
  - `workspace/2026-12-25_scrap-arena/captures/m2-bases-5-lineup.png`;
  - `m2-bases-5-lineup-side.png`.

  They are re-rendered with each new R03, so the committed files show the
  approved one.
- **Each base's own renders and occupancy overlays:** the `m2-bases-2*`,
  `m2-bases-3-*`, `m2-bases-4-*` and `m2-bases-4b-*` captures.
- **Three blockout studies for R03** (A, B and C), throwaway, made to pick a
  direction before the rebuild:
  - `m2-bases-5-r03-studies.png`;
  - `m2-bases-5-r03-study-{a,b,c}.png`;
  - `m2-bases-5-r03-study-{a,b,c}-side.png`.

## Verdicts

### R07 and M04: approved on 2026-12-27

- R07: "Va bene così".
- M04: "Va bene così".

### R03: changed four times, approved on 2026-12-28

1. **First review, 2026-12-27.**
   - The owner on the first R03: "la jeep non mi piace". Asked what fails:
     "Forma generale, Proporzioni, Troppo squadrato, Dettagli", and "voglio
     che ricordi un mezzo preso da warhammer 40k".
   - Style chosen among the agent's options: "Corazzato gotico".
   - Role: "Resta leggero e veloce".
   - The agent told the owner the base would take the spirit of those
     vehicles, not copy any specific one nor its symbols.
2. **The direction.** The owner picked study C, with its long low hood, big
   rear wheels and low closed helm: "c". The base was rebuilt on the
   pipeline as C (commits `8bc5290` and `0979630`; evidence in
   `m2-bases-2.md`, "Rework").
3. **The hood.** Behind the tall front pods, the hood showed only about
   0.3 m in the side view. The owner chose "Muso più lungo (Consigliato)":
   the core and the helm move back one cell (commit `2c7b0d6`).
4. **The look.** On that build the owner said: "i para ruote sono troppo
   grandi, e pure quei 3 tubi non mi piacciono. qualcosa tra carmageddon e
   mad-max". The base was reworked as a wasteland raider (commit `180125a`;
   evidence in `m2-bases-2.md`, "Rework round 3"):
   - low cycle wings in place of the pods;
   - slimmer rear guards;
   - low side exhausts in place of the stacks;
   - a blower scoop, welded scrap plates, a spiked ram and bull bar.

   It is original: no film or game vehicle is copied, and there are no
   names, logos or emblems.
5. **Approved.** Shown that build, with its limits stated, the owner
   answered "Approvato". The limits:
   - the rear guards stay large, because the 0.70 m rear tyre sets their
     size;
   - there are no hub spikes, as there is no room past the tyres;
   - a small open window remains on the core's side above the rear tyre.

## What stays open

These are recorded in the plan's ledger and left to later work:
- the window above each rear tyre, where the core's back half has no side
  plates (closing it needs a shared-pipeline rule);
- the chassis face anchors, down to six, two of them seated on the raised
  "03";
- R03's top port point, 0.12 m below its cube's top.

The game side of the three bases (reading their module types, occupancy and
attachments) belongs to the machines design's stage plans.
