# Scrap Arena in Unreal: checklist to try the first scene

Issue #485, by pip-playtester, 2027-01-02. **For when the scene can be played: it cannot yet, and nothing was
run, played or measured to write this.** It turns the checks of
[the scene's page](unreal-first-scene.md#when-it-is-right) into a round that can be repeated on each build. It
adds no criterion and approves nothing. Read at `949f37ed`.

**Read the scene's page again before a round.** How the scene goes wrong and a turret that stays on the hull
are on it as proposals (#518), and so is [the budget page](unreal-first-scene-budget.md). Not merged at that
reading, and able to change this sheet: #519 (the HUD sketch of the wrong ends) and #533 (the scene's data).

## Before

- [ ] The owner has said yes to starting Unreal and the producer has said go, as the scene's page asks.
- [ ] **Sending to Epic is off in the project that is packaged and played:** `bSendUnattendedBugReports=False`
  and `bSendUsageData=False` in its `DefaultEditorSettings.ini`, as in #471.
- [ ] **The firewall is read on that PC:** an enabled outbound rule blocks each copy of Epic's sending program,
  `CrashReportClient`, that the engine has. No file of the repository shows that it does:
  [what is recorded](../../projects/scrap-arena/direction.md), "crash reports stay on the PC", is the
  partner's reading of one day.
- [ ] Write down the build's commit, that it is the **packaged** game, the window size (1600 × 900) and the
  date.
- [ ] The game starts as it ships: **muted**, from the beginning of the scene.
- **Who plays:** a person who has not seen the scene, and does not read this sheet or the scene's page. Their
  first play is the one that counts.
- **Say only:** «Gioca fino alla fine e pensa ad alta voce.» Do not explain and do not point. If they ask,
  answer «Tu cosa faresti?». If they are about to give up, give one hint and write it down: the run is then
  not "without help".

## The round

A to E are the scene's checks: the round passes if every box there is ticked. F and G are notes.

### A. Finishes alone

- [ ] The person reaches `Done · Enter to play again` without help.
- [ ] It took about a minute. Write the time: the length is judged when played.
- Write each restart, and what they pressed first. Do they find the fire button, and `M`?
- Too near the tank, do they understand the out-of-reach crosshair and move back?
- Where did the turret end up, and did they collect it at the first try? For one that stays on the hull, see
  [what would make it a good end](unreal-first-scene.md#a-turret-that-stays-on-the-hull), a proposal.

### B. Knows which machine is theirs

Ask after the run, with no picture in front of them and without saying what happened.

- [ ] «Quale dei due mezzi era il tuo?» is answered right.
- [ ] «Hai visto cosa è successo alla torretta? Quando?» is answered right: they say on their own that
  it came off, and describe the moment.
- Watch: the cannon on their vehicle keeps the enemy's colours, ochre with red sleeves. Do they take it for a
  piece of the enemy?

### C. Fluidity, measured

A feeling of smoothness is not a measure. It is read with the method of criterion 8 of the trial (#401).

- [ ] Packaged, 1600 × 900, without waiting for the screen, on a quiet PC, with the final materials, effects
  and sound.
- [ ] Three runs, each written down.
- [ ] At least 95 frames in 100 within 16.7 ms on the PC. The scene's page does not say whether this holds
  for each run or for the three together: write each run's figure apart, and have dante say which reading
  holds before the first round. [The budget page](unreal-first-scene-budget.md#the-limit) proposes each one,
  and also the frames around the shot and the turret written apart, with the worst one.

### D. No event is silent

Press `M` first. Tick a row when the event is **heard, and its effect seen, at the moment it happens**: the
effect is there because step 4 of the scene's order asks that each event be seen and heard. A sound that is not
in yet leaves its event silent: write it, do not skip the row.

| Done | Event | Heard | Effect seen |
|---|---|---|---|
| [ ] | The place | wind | none asked |
| [ ] | The cannon fires | the shot | flash and smoke that do not hide the target; recoil |
| [ ] | The shell lands on the tank | blast, steel | blast, sparks, cubes that fly off |
| [ ] | The shell lands on the ground | blast, concrete | the same, with dust |
| [ ] | Cubes break | debris | with the blast |
| [ ] | The turret comes off | steel bending | none asked |
| [ ] | The turret lands | steel crash | dust where it falls |
| [ ] | The vehicle drives | engine, idle and under load; wheels on the ground | dust under the wheels |
| [ ] | The tank stands there | its engine, low | none |
| [ ] | The turret is collected | a short mechanical catch | the HUD's line |

The ground row needs a shell that misses the tank. The scene's page asks for no such step: it is only a way
to reach the row. For the turret's landing: in the runs of #496 it came to rest on the tank's hull, and no
page says yet what is seen there. Write what is seen.

- [ ] Before `M`, the screen shows `M  Sound: off`; after it, `on`.

### E. Nothing was sent to Epic

- [ ] After the round, once the sending program has ended, its logs are read: folder
  `CrashReportClient\Saved\Logs`, in the local application data of the Windows user who ran the game. No log
  written since the round began opens a session with the usage statistics (`StartSession`) or shows a crash
  report sent or about to be (`pending files to upload`, `All uploads done`). This is what
  `tools/check-sending.mjs` of `unreal-lab` reads (#471, not merged).
- [ ] If the run's own log says `Started CrashReportClient`, a log of that program is there to be read:
  without one nothing was looked at, and the box stays open.
- Those logs stay on the PC, since they hold identifiers.
- If the game crashes, stop the round and tell dante and the owner: the block of crash reports has not been
  seen at work.

## F. The interface, on a capture at 1600 × 900

Take a capture at each moment of [the HUD sketch](unreal-first-scene-hud.md) and of the scene's
[wrong ends](unreal-first-scene.md#when-it-goes-wrong), which are proposals:

- the start, and firing;
- too near the tank: the out-of-reach crosshair and `Too low for your gun` (#364, not merged);
- the turret off;
- collected, **two** captures: `Turret recovered`, and 3 s later `Done · Enter to play again`;
- the core gone first (shoot the tank's body): `The tank's core went first · Enter to try again`;
- the turret broken (shoot the turret itself): `The turret broke · Enter to try again`.

`Enter` starts the scene again from each of the last two.

- [ ] Every text of the [list](unreal-first-scene.md#what-is-on-the-screen) appears at its moment: keys,
  sound, objective, core bar and number, the cannon's bar then `ready`, the out-of-reach words, the part's name
  and diamond, and each line of the end.
- [ ] No text under 16 px, each on a 60% black backing.
- [ ] No panel or line in the middle 40% of the screen; nothing hides the vehicle, the tank or the turret.
- [ ] Every key the keys line names works, and it names none that does not.
- Ask the player during a second run: «Cosa ti sta chiedendo il gioco?» Did they read the objective?

## G. Accessibility, against what is already written

From the [HUD design](hud-views-design.md) and the
[Art Bible's supplement](art-bible-modules-and-effects.md#flashes), **proposals, not approved as a whole**.
Write what is seen; none of it fails the round.

- Nothing by colour alone: on a capture turned to grey, can the vehicle, the tank and the recovered turret
  still be told apart? Does the out-of-reach crosshair differ by shape?
- Nothing by sound alone: in the muted run, does each thing that matters also show on screen?
- Flashes: on a recording, no more than three changes of brightness a second over a large part of the screen,
  no full white or red frame, and the core bar under fast fire.
- Blur a capture: can the machine, where the shot comes from and the mark still be found?

## What to write down

One row for each person and round, **without the person's name**, in a comment on #485. Each problem then gets
its own issue, with the capture or the recording that shows it.

| Build | Date | Person (a letter) | Finished alone: yes / with a hint / no | Time | Own machine: right / wrong | Turret moment: right / wrong | Found `M` alone | Boxes left open |
|---|---|---|---|---|---|---|---|---|
| | | | | | | | | |
