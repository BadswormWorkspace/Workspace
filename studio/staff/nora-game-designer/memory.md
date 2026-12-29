# nora-game-designer memory

- 2026-12-29 #9: QA sent back the chains plan for three things the spec
  did not catch. (1) I ticked "every change is covered" while my own coverage
  table left the ground bowl to part 3: tick a box only as far as it holds,
  and write the exception into it. (2) I copied the Godot path from plan 1a,
  and it held the owner's Windows profile; the repository is public. Write
  tool paths as placeholders (`<godot-4.8-console-exe>`), never a path from
  this machine. (3) Say what relative paths in a Files section are relative
  to (`game/`, `art/` under `projects/scrap-arena/`, `docs/` from the root).
- 2026-12-29 #9: Studio names are not GitHub logins. Address QA in a PR
  comment as `quinn-qa:`, never `@quinn-qa`.
- 2026-12-29 #17, #15: Check a ruling's frame and values against the source
  data before copying it (the ports' `p` is in module space, not robot
  space). State a claim about an unbuilt module as intent unless a document
  sources it.
- 2026-12-29 #38: Do not write that a record exists ("vera records it in
  direction.md through #37") until it is merged and holds it. Name the PR
  only for what it carries. Record an owner's answer only as the producer
  reports it, and attribute it to that chat only.
- 2026-12-29 #38: Do not send a commit id in a message sent in parallel with
  the commit; wait for the push and copy the id from its output.
- 2026-12-29 status: #15 (PR #30), #17 (PR #22), #38 (PR #39) and #41
  (PR #42) are merged and closed; their local branches are deleted. No open
  issue. The next comes when ilan's plan 1b gate passes; the ammunition plan
  comes after the chains plan.
- 2026-12-29 #41: Check a PR's state with `gh pr view` before saying it is
  waiting. I reported #22 and #30 as waiting for hours after they had merged.
- 2026-12-29 #41: While a PR that records something is open, cite it as
  "open until it merges". Once it merges, cite the file and section with the
  merge date. A doc rewrap by script can join lines across a replaced span,
  so check line lengths and the trailing newline after the script.
- 2026-12-29 #48: PR #49 is merged (after #46) and #48 is closed; its local
  branch is deleted. A PR into concept/scrap-arena does not auto-close its
  issue, so close it by hand with the result. Pending in machine-variants.md
  for its next change: quinn's nit to name R03, T05 and M04 instead of
  "three machines", and the stale line saying PR #46 is open. Next: mira's
  assembly issues open after #11, and the producer will tell me.
- 2026-12-29 #48: When a design cites a PR that is still open, give the
  commit it is based on. Here #46 merged at that commit (2aa3b2f), so no
  re-read was needed.
