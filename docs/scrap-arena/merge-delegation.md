# Scrap Arena: standing delegation for documents and tests

Issue #427. A process rule of the studio, given by the owner on 2027-01-01 at
18:47. The owner was asked elsewhere and pasted the question and the answer into
the producer's chat.

**Question:** «Autorizzi Otto da ora a gestire senza chiederti ogni volta commit,
push e merge di documenti/test aggiuntivi sul ramo di sviluppo Scrap Arena, con QA
indipendente, verifiche verdi e nessuna modifica alle regole o ai criteri
esistenti? Per le decisioni creative e tecniche rilevanti continuerà a chiederti.»

**Answer:** «Sì, delega a Otto».

## What the producer may authorize

Commit, push and merge on `concept/scrap-arena`, without asking at each step, of:

- documents and research;
- proposals clearly marked as not approved as rules;
- plans the owner has already approved;
- additional tests.

## Before every merge

1. `quinn-qa`, independently, approves the final commit.
2. CI and the checks that matter are green. CI does not run the game engine: what
   was not run is said, not assumed.
3. The diff is limited, and holds no credential, personal path or material that may
   not be in this public repository.
4. The outcome is recorded on the pull request.

## Not covered: still the owner's

- Changes to gameplay.
- Changes to the criteria or thresholds of existing tests.
- New rules.
- Final art and audio.
- The choice of engine or of a milestone.
- Budget and spending, downloads and licences.
- Conflicts.
- Merges into other branches or into `main`.
- Deletions.
- New engine windows.

## Notes

- Merging a proposal does not approve it.
- The delegation changes no protection and no permission of the platform. An
  employee's session may still have to ask the owner before it pushes.
- The owner's earlier choice for the intermittent test of #413 stays as given: fix
  only the test, not the game, and merge only after QA and CI are green. It does not
  extend to another intermittent check.
- The owner is asked about the creative and technical points that matter, grouped
  where possible.
