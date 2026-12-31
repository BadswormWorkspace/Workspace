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
- 2026-12-30 #66: Plan 1c (distant stand-ins, the scale gate again) is
  merged (PR #67, b4a483f) and #66 is closed; ilan builds it in #65. The
  owner decided that plan 1b's play test waits for 1c's gate, and that the
  cold run's restart is not before 2026-12-31. quinn's nits are in PR #69
  (open). Also ruled on plan 1b Task 6's collapse cut (middle layer and
  below; PR #61).
- 2026-12-30 #66: In a plan, mark every number as data, measured (from an
  evidence file) or first value; a PR comment is not evidence, so link it.
  Say "no X machine is built", not "X is not in the game", when its models
  exist. After each scripted replace, rewrap the whole paragraph: a replaced
  span can leave the line it ends on over 80 characters.
- 2026-12-30 #72: The chains plan carries the damage kinds (PR #74, merged
  as aedc3be; #72 closed). Three QA rounds were only about marks: a
  resistance or multiplier is the game designer's first value, only the
  cube health is data; mark it in every place it appears, test comments
  included, and grep the whole file for the mark before pushing.
- 2026-12-30 #84: PR #89 (base scrap-arena-rubble-collect, PR #60) writes
  the rubble and bounty numbers. The owner said the bounty adds to the
  multiplier ("Si aggiunge"). Vera's option 2 text is missing. A rule that
  a listed question asks must be a first value naming that question.
  Move #89 to concept/scrap-arena once #60 merges.
- 2026-12-30 #65: The owner proposed buildings that turn into cubes only
  when hit, heard the trade-offs, and decided against it: "no non usiamo
  questa idea, meglio com'e'". Plan 1c's stand-ins by distance stay (D3 to
  D6). Do not propose the swap on hit again unless the owner reopens it.
- 2026-12-30 #66: Run every command before writing it in a plan. The
  `Get-Counter` path in D9a failed on the development machine, whose Windows
  translates counter names; the CIM query works in any language.
- 2026-12-30 #65: Before adding a cache for slow code, count what the loop
  does. `CubeContacts.between` did 1600 full contacts to keep 196, so D5a
  skips them instead. Compare old and new results too: it showed a fault.
- 2026-12-30 #104: M31, the biped mech (`docs/scrap-arena/mech-m31-design.md`,
  PR #106). The owner chose: arms hold weapons the player can change, the
  torso turns on the legs, the cannon can be replaced. Put the arms above
  the legs' top so a turning torso never needs a check against the walk.
- 2026-12-30 #65: in a plan with a gate, write the order of every step round
  the captures, the pause and the restart (PR #109 came back for it). A look
  at the build comes before the counted runs. The three runs passed; Task 4b
  is not needed; the cold run is still to be made.
- 2026-12-31 #195: The owner chose about 7 s of the vehicle's gun to set off
  a storage tank, changing with the weapon ("sparando 7", "dipende da con
  cosa si spara"; PR #196). The heavy cannon keeps both types, solid shot and
  the high-explosive shell ("Tutti e due"). When giving a weapon's time, name
  the ammunition: one shell sets the tank off, solid shot takes 8 hits.
- 2026-12-31 #163: The owner saw the tower's collapse with the landing break
  and said "basta cosi." (PR #185): part of the tower may stay up as a ruin.
  Do not propose storeys that crush the ones below unless the owner asks.
  A warning drawn on the ground is hidden from close by the player's own
  vehicle (#168): show it on the enemy too, under three flashes a second.
- 2026-12-31 #198: A stock is set from shots counted, not from seconds of
  fire: a bot aiming at the core used 36 solid shot in a wave, over the
  plan's 24. The bot is `evidence/ammunition-plan-198/ammo_bot.gd` (PR #200).
  Violet means special ammunition; orange stays the enemy's.
- 2026-12-31 #76: The buggy's roof saw is a real weapon, the owner's words by
  way of Mira: "usata per tranciare arti dei mech". Its damage on contact
  needs an issue and a design of mine, after the damage kinds.
- 2026-12-31 #210: Take the bullet hell out of the README once PR #194 is
  merged: name the genre as open, propose nothing in its place.
- 2026-12-31 #201: The owner's answers on the saw (PR #224): limbs and
  buildings too, a key of its own, shots cut limbs off as well, a two-legged
  mech without a leg falls ("e' la fisica che lo determina"), and on the
  ground it drags itself and shoots. The owner passed over my recommended
  option in all five: ask before writing, and check rules that come from
  physics on the real models (`evidence/saw-contact-damage-201/limbs.py`).
- 2026-12-31 #235: The cannon's shell always explodes until there is
  ammunition ("sempre esplosivo"), enemies with that cannon included (PR
  #246, `docs/scrap-arena/explosive-shell-plan.md`). Solid shot returns with
  the ammunition plan ("Tutti e due"). I first removed it for good, from an
  answer relayed without its question: read the question before acting on a
  relayed answer.
- 2026-12-31 #234, #255: An enemy's block gives by its state: working, the
  part and the unlock; incapacitated, the unlock; destroyed, half or less of its
  scrap. After a core kill, scrap and unlock (PR #247, PR #301). This replaced
  "only whole blocks unlock" within hours: check `direction.md` before editing.
- 2026-12-31 #258: Each explosive shot has its own 3D footprint, some deep and
  narrow, some wide and shallow; the tank's cannon has the round one ("Tonda",
  PR #299). Changing the shape alone does not show on a wall: how much each cube
  lets through has to change too (`evidence/footprints-258.md`).
