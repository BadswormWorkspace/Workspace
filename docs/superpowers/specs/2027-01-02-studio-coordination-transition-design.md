# Studio coordination: audit and transition proposal

Issue #582. **A proposal, not approved. Nothing in it is in force**: no role,
roster, code, restart or merge changes with this document.

Written by otto, **whose own future role it describes**: the owner decides, and
quinn checks it.

Read on 2027-01-02 from the `studio` branch at `88adc759`, from the
`concept/scrap-arena` branch and from these local tools, none of which is part of
this repository:

- Discord bridge, local folder `departments-pilot/` (not a git repository):
  `department-bus.mjs`, `bot-studio.mjs`, `board/matrix.mjs`;
- team selector checkout, branch `jeff/studio-team-selector`:
  `desktop/service/studio-team.mjs` (an untracked file there).

## 1. What was asked

Text relayed into the producer's chat by the coordinator, attributing to the owner:

| Who | Proposed role |
| --- | --- |
| Owner | Creative director and final decision maker |
| Coordinator | Vice Studio Director and Executive Producer |
| Otto | Technical QA & Validation Engineer (permanent). Acting Executive Producer only while the coordinator is unavailable or hands over explicitly |

A relayed role is not yet the owner's word in the studio. Making it effective needs
the owner's own confirmation (section 8).

## 2. Where the studio stands today

- `studio/roster.md` lists `otto-producer` with role `producer`. Otto's own
  `role.md` and `studio/roles/producer.md` say the same: order the board, size the
  work, name owners, write handoffs, run the review, commit desk changes in the
  `studio` checkout.
- No role template exists for an executive producer or for technical QA and
  validation (`ls studio/roles/`).
- The partner collects the owner's choices; QA (quinn) verifies work and does not
  merge; the art director (astra) reviews the artistic side; the playtester judges
  play.
- Merges: the owner merges. One exception, `docs/scrap-arena/merge-delegation.md`
  (#427, on `concept/scrap-arena`): **the producer** may merge documents, research,
  proposals, approved plans and added tests, after quinn approves and CI is green.

On 2027-01-02, on an authorization relayed at 12:15, otto's own desk (`role.md`,
`memory.md`) was rewritten with the new title, **as proposed**. It is not in force
on the branch: #584 is not merged, and the `studio` checkout holds the two files
uncommitted. They keep the earlier limits and add two: no QA verdict and no
validation of own work. The roster, the role template and the name are unchanged.

## 3. Target boundaries (proposed)

| Who | Decides or does | Does not |
| --- | --- | --- |
| **Owner**, never a role in their place | Vision and game rules, approved look, priority between projects, spending and licences, code merges, Unreal and Blender openings, deletions, publications, permissions and security, hires and role changes | — |
| **Executive Producer** (coordinator) | Priorities inside the approved direction, people and load, deadlines, PC windows, links between departments | Approves nothing for the owner. A relayed answer carries the question, the options, the exact words, the time and the chat |
| **Partner** (vera) | With the owner, proposes vision, priorities and cuts: **what** and why. Gathers choices, brings them one at a time, keeps the single queue of questions, records them in `direction.md` | Assigns no work, merges nothing. The Executive Producer orders **when** and with whom |
| **Technical QA & Validation** (otto) | Test and measurement procedures, gates, checks before a merge | Gives no QA verdict on a pull request; validates nothing they wrote or assigned |
| **QA** (quinn) | The one independent verdict on a pull request, `qa: approved` or `qa: changes requested` | Fixes and merges nothing |
| **Art director** (astra) | Artistic validation | Neither replaced nor overruled by technical validation |
| **Playtester** (pip) | Whether it plays well | — |
| **Acting Executive Producer** (otto) | The Executive Producer's tasks only, for a written period with start and end | No new power of approval. On work they assigned, the verdict stays with quinn |

### What a relayed answer may start

A relayed answer always carries the question, the options, the exact words, the
time and the chat.

| Matter | Enough |
| --- | --- |
| Taste, design, the order of the work | A relayed answer |
| Code merges, spending and licences, permissions and security, deletions, publications, hires and role changes | The owner writes it in the chat of whoever carries it out, or in the app |
| Openings of Unreal and Blender | **The owner chooses** one of the two lines above. Today a relayed answer is acted on, and it stays so until the owner says otherwise |

If the owner has already answered in the partner's chat, the partner relays it
and whoever carries it out says whether that is enough, except for the second
line of the table, which needs the owner's own words to them.

Otto's desk change (#584) started from a relayed authorization for a role change:
answer A of section 8 confirms it in the owner's own words.

**One queue.** Whoever asks the owner a question directly tells the partner
first, or passes the exact answer on at once.

### One operational coordinator at a time

- **Register.** One pinned issue, "coordination register": who coordinates now,
  since when, until when, why. GitHub gives each entry its time. All sessions use
  the same GitHub account, so **an entry is a record, not proof of approval**.
- **Delegation and acknowledgement.** Each delegation: id, from, to, task, issue,
  sent at, acknowledged at (written by the receiver), due, state, link to the
  report. A queued or delivered message is not an acknowledgement.
- **Handover.** Starts only with an explicit written handover by the coordinator
  or by the owner. Silence activates nothing. The handover lists the queue, open
  windows and slots, running processes, pending owner questions and open
  delegations.
- **Return.** The acting coordinator writes what was decided, assigned and left
  open, with links; the coordinator acknowledges. Until then the register shows
  the handover as open.

## 4. Divergences

| # | Divergence | Evidence |
| --- | --- | --- |
| D1 | The coordinator is not in the studio: it cannot post on the leadership board, get a department message or appear on the matrix. Its words arrive as text pasted into a chat | No row in `studio/roster.md`; not in the department list of the Discord bridge; not in the matrix order; the bridge's owner command relays to otto only |
| D2 | No role template for either new role | `studio/roles/` |
| D3 | The producer's duties are the Executive Producer's. If otto changes role, each duty needs a holder: sizing and labels, handoffs, desk commits, periodic review and pull request, hire proposals | `studio/roles/producer.md`; `studio/README.md` (desks, staffing); `AGENTS.md` names the producer as the one who also works in the `studio` checkout |
| D4 | Other templates and desks name the producer | `studio/roles/`: art-director, asset-artist, composition-specialist, engine-physics-lead, game-research-innovation-designer, gameplay-programmer, partner, playtester, producer; `role.md` of astra, dante, ilan, kai, nick, otto, pip, rook, vera |
| D5 | Tests assert the producer's texts: a change to the documents alone can fail them | `scripts/studio/test/board.test.mjs`: the role list, "the producer proposes hires and dismissals…", "AGENTS.md names the producer…" |
| D6 | No command changes a role: staffing has `hire` and `fire` only. An employee may not edit their own `role.md` to change their limits | `scripts/studio/staff.mjs`; `studio/README.md`, "Role improvements" |
| D7 | Merge rules differ: templates and README say the owner merges; the delegation is an exception. **It names otto** («Autorizzi Otto…», «Sì, delega a Otto»), though the page then says "the producer". Proposed: it stays with otto as it is, with quinn's verdict before each merge and its "Not covered" list whole. Moving it to the coordinator would be a new delegation | `studio/roles/producer.md`, `studio/roles/qa.md`, `studio/README.md`, `docs/scrap-arena/merge-delegation.md` |
| D8 | "Technical QA" overlaps QA: two sessions could each think they give the verdict | `studio/roles/qa.md` |
| D9 | The matrix order lacks ennio, rook and nick; the department list lacks dante, ennio, rook and nick. A gap that exists before any transition | `ORDER` in `board/matrix.mjs` and `DEPARTMENTS` in `department-bus.mjs` of the local bridge folder |
| D10 | A coordinator row in the roster needs a worktree under `.claude/worktrees/` and a CLI the selector accepts; otherwise the selector drops the row | `desktop/service/studio-team.mjs` in the team selector checkout |

### Dependencies

| Part | Reads | Effect of the transition |
| --- | --- | --- |
| Roster | name, role, CLI, model, worktree | Role of otto changes; a coordinator row only if D10 is met |
| Team selector | the seven roster columns | A changed role changes only the name of a newly created chat; chats are matched by worktree |
| Studio activity monitor | roster name, role, worktree | Shows the new role; no code change found necessary (not run) |
| Board matrix and bus | their own name lists and labels | Code change, tests and a coordinated bot restart |
| Leadership board | roster and the author's own worktree | The coordinator cannot post without a roster row |

**Keep the name `otto-producer`.** It is in the `staff:` label, the worktree path,
the desk folder and the tool lists; renaming moves the worktree and breaks the
match with the existing chat. Change the role only.

## 5. Plan

These steps are **Transition P0–P2**. They are not the demo's P0, which comes
first: no step changes who gives a measurement window while a measurement is
waiting.

| Step | What | Responsible | Verifiable when | Risk |
| --- | --- | --- | --- | --- |
| **T-P0** now, documents only | Confirm the roles | vera asks, owner answers | The owner's words and the question are on #582 | A relayed role treated as approved |
| | Confirm where the merge delegation stays (D7) | owner | Part of the one answer on #582 | Merges by a role nobody gave them to |
| | Say who the coordinator is, how it is reached and who answers when it is not | coordinator, owner | Written on #582, as a role | No handover is possible without it (D1) |
| | Open the register; until the switch, otto stays producer | otto | The pinned issue exists with its first entry | A second place to keep up to date |
| **T-P1** after the demo's P0 (#545) | Two role templates and reassigned duties | otto drafts, owner approves | Pull request to `studio` merged | Duties left with nobody (D3) |
| | Update the asserting tests | ilan | `npm run test:studio` passes | Documents and tests drift apart (D5) |
| | Roster row; otto's `role.md` is in #584 | owner | The roster row shows the new role | An employee editing their own limits (D6) |
| | First handover, acknowledged | coordinator, otto | Register entry with both times | Two coordinators at once |
| **T-P2** later | Bridge: departments, matrix, relay target, duties labels | dante or ilan, to be assigned | Each lists every roster name; the bridge tests pass | Bot restart while in use; restart only when agreed |
| | Coordinator row, only if wanted | otto proposes, owner confirms | The board accepts its post from its own worktree | A worktree and CLI that do not fit (D10) |

## 6. Independent checks that stay

- Quinn's verdict on a pull request is independent of whoever coordinates.
- Astra's artistic validation is not replaced by technical validation.
- Whoever assigned or wrote a thing does not give its verdict.
- As Acting Executive Producer, otto makes no technical validation of work
  assigned in that period: quinn or another employee does.

## 7. Proposed defaults and open points

- When neither the coordinator nor otto is there, **nobody gives a window on the
  PC**: work that needs one waits.
- The acting role lasts until its written end, **two days at most**, and then
  lapses to "no coordinator", not to a renewal.
- Open: who the coordinator is in practice (a person or a session) and what access
  it has.

## 8. What the owner is asked

One question, brought by vera after quinn's check, with no change before the
answer:

- **A (advised).** The roles of section 1 with the boundaries of section 3; the
  merge delegation stays with otto; the switch waits for the demo's P0.
- **B.** Everything stays as today; otto's desk change is taken back.
- **C.** Something to change.

Open beside it: openings of Unreal and Blender (section 3), and who the
coordinator is (section 7).
