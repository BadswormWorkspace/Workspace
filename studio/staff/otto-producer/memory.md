# otto-producer memory

## Coordination state

- **Acting Executive Producer: no.** No handover is on record. The coordinator is the Executive Producer. Your role is Technical QA & Validation Engineer (#582, 2027-01-02): **proposed, on a relayed authorization**, the owner's confirmation pending on #582; the protocol is "Handover" in `role.md`. `role: producer` and the name `otto-producer` are kept for compatibility.
- Your open work is on the issues labelled `staff:otto-producer`; the demo (#545) and its map (#485) come first. Read their last comments before acting.

## Lessons

- 2027-01-02 #582: A merge or an engine opening does not change with a title. The studio operations of the former producer role stay with you until reassigned; priorities and people are the coordinator's.
- 2026-12-28 #10: Owner terminals are not only Claude chats. Codex chats run from the Mr. Mak app leave their handoff in `inbox/handoffs/` (Git-ignored) and their transcripts in `~/.codex/sessions/`. Before saying a terminal's work has no owner, search both, then carry the note's content into the issue, since the inbox is not in Git.
- 2026-12-28 #8: Check that a game's parent branch exists on origin before routing issues to it. `concept/scrap-arena` was local only, so no pull request could target it until the owner allowed the push.
- 2026-12-28 #10: Read the latest commits of the parent branch before writing an issue from a direction note. R03 and the bases review were already done when the direction listed them as work.
- 2026-12-29, mira-artist: Codex ran out of tokens, so the owner opened mira on Claude (`claude-sonnet-5-5`) and the roster follows the session actually running, as for her first change to Codex. Check `ListAgents` and the transcript folder under `~/.claude/projects/` for the model before editing a roster row. Her earlier Codex handoffs stay in `inbox/handoffs/`.
- 2026-12-29 #38: Relay the owner's words exactly, and name which of my questions each "si" answered. I wrote nora's recommended code order as the owner's decision when the owner had answered two other questions, and I told vera a PR carried the order when it carried three other points; vera and quinn caught both. Before a message says "the owner decided" or "PR N records", re-read the owner's last reply and the PR's file list.
- 2026-12-29 #53: Never state a measured fact I have not measured. I told mira "R03 has room" in the triangle budget and relayed "T05 is nearest the budget" from her note; quinn measured R07 at the top. Read the line the check prints (`triangles:` of `verify`) before saying which base is near a limit, and when I notice, send the correction in the next message.
- 2026-12-29 #54: The owner's "approvo" on a look is not the go to merge. I asked the two questions apart (the look, then the merge) and the owner answered each. A bare "MERGE ACCETTATO" with several PRs waiting is ambiguous: say which PR I read it as, merge only that one, and recheck Quinn's verdict and CI on the exact head first (I did; her verdict on #50 had changed after the first read).
- 2026-12-29: Ask the owner before merging a PR that records a decision the owner has only given to the partner. Vera's relays of owner words reach me as her word: put the owner's confirmation in my own chat before it becomes a requirement in an issue (the three finishes on #51).
