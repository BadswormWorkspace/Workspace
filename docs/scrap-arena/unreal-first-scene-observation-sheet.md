# Scrap Arena in Unreal: observation sheet for a first try of the raw demo

Issue #485, by pip-playtester, 2027-01-02. **For one person's first try of the minimal demo of
[the first scene](unreal-first-scene.md)** (#545): flat yard, the trial's sun and sky, colours by name, muted at
start, without finished materials or audio. It goes with sections A and B of the playtest checklist (#527).
Paper only: nothing was run. Nothing on this sheet passes or fails the finished scene, and it adds no criterion.

**The main question: can the person collect the turret where it lies?** #545 keeps 2.5 m and leaves the answer
to this first play.

## What the raw demo can show, and what it cannot

| Can be watched now | Cannot be judged yet |
|---|---|
| what they press first, and whether they read the lines that are on screen | sound: no event is ticked as heard or silent (checklist D) |
| whether they find the ring and cut the turret off | whether the shot and the hit feel right: effects are missing or partial |
| **whether they collect the turret, and how** | materials and light: how an uncovered cube reads, the finished look |
| which machine they take for theirs, **with these flat colours** | fluidity (checklist C): it asks for the final materials, effects and sound |
| restarts, and what they make of the two lines of failure | anything a line not yet built would have told them |

- A stutter or a doubt whether the shell hit is written down as a remark about the raw build, not as a finding
  on the finished scene.
- **A person who plays the raw demo is no longer new to the scene.** Keep someone who has not seen it for the
  checklist's A and B on the finished one.
- Salvage (#305): the screen says to cut off and collect, so it is no discovery here; what is left is whether
  they can say what they got. #305 was written for the Godot game, which stays frozen.
- Cost of the cannon (#383): they never drive without it, so there is nothing to compare with. An answer shows
  what they noticed.
- Whether these answers count for #305 or #383 is the owner's to say.

## Before

- [ ] The checklist's "Before" is done: the owner's yes, the producer's go, nothing can be sent to Epic.
- [ ] **Write what the build has:** the commit, the lines on screen at the start, any sound or effect, the
  out-of-reach crosshair, the mark on the turret, and what `Enter` does. Answers are read against this.
- Ask and write: «Hai già giocato a questo gioco, anche nella versione di prima?»
- Say only: «Gioca fino alla fine e pensa ad alta voce.» Until the last question, do not say "salvage",
  "recover", "cost", "core", "ring" or "module". If they ask, answer «Tu cosa faresti?».

## While they play

Write their words as they say them. Keep what you saw apart from what you think it means.

| Moment | Watch | Write |
|---|---|---|
| Start | what they press first; whether they look at the lines | and `M`, if the build has any sound |
| Driving | remarks about speed, weight or the gun on top, unprompted | the exact words, or "nothing said" |
| Firing | where they aim first; do they find the ring | what they shoot at, and whether they can tell they hit |
| Firing | the out-of-reach crosshair, if built | what they do when it shows |
| Turret off | whether it came off before the tank's core went | each restart and the line they saw |

## The turret: do they get it?

A player who stops against the tank and cannot collect is a **failed end** for the collection: that is what
[the scene's page](unreal-first-scene.md#a-turret-that-stays-on-the-hull) says to write before the run if the
2.5 m are kept. Do not point, and do not say how near to go.

| | Write |
|---|---|
| Where it came to rest | on the ground / on the hull, and on which side of the tank |
| Do they know it is theirs to take | what they say when `Collect the turret` shows; do they start towards it |
| Each approach | from which side of the tank; nose first, side on or backing; collected or not |
| When nothing happens | what they do: push, go round, shoot it, press `Enter`, wait, give up; their words |
| Outcome | at the first approach / after more / only with a hint / not at all |
| Time | from the turret coming off to collected |
| What they see when it works | do they read `Turret recovered`, and notice the turret is gone |

Give one hint only when they are about to give up, and write its words. If nothing lets them go on, end the try
and write that. A capture or a recording of each failed approach goes with the notes.

## After, in this order

Open questions first, so that a later question does not answer an earlier one. Wait for the answer.

1. «Raccontami cosa è successo.»
2. «Quale dei due mezzi era il tuo?»
3. «Hai visto cosa è successo alla torretta? Quando?», then «E per te cosa vuol dire?» It stands in for the
   checklist's «Quando si è staccata la torretta?», which already says that it came off.
4. Only if it did not come at once: «Quando eri lì vicino, cosa ti aspettavi?»
5. «Com'è stato guidare e sparare con quel mezzo?»
6. «Qualcosa non ha avuto senso?»
7. Last, because it points at the cannon: «Il cannone cambia qualcosa per te? Cosa?»

## What to write down

One per person, **without their name**, in a comment on #485. A problem gets its own issue.

| | |
|---|---|
| Build, date, person (a letter) | |
| Had played the game before | yes / no |
| Reached the end | yes / with a hint / no |
| Own machine (question 2) | right / wrong |
| The turret's moment (question 3) | right / wrong / did not see it |
| Turret | ground / hull |
| Collected | first approach / later / with a hint / no |
| Approaches, and from where | |
| What they said the turret is to them now (question 3) | in their words |
| Cost named **unasked**, during play or in questions 1 to 6 | in their words, or "none" |
| Cost named after question 7 | in their words, or "none" |

<details>
<summary>For the observer, after the try: why the turret may not come, and what the cannon changes</summary>

**Collecting.** A part is taken within 2.5 m, flat, of the vehicle's middle, and the nose is 3.25 m ahead of
that. For a turret lying where it did on the hull in #496, dante worked out on paper that a vehicle stopping
against the tank reaches it or its cannon from 2 directions of 24 nose first, and from 8 side on. It is one
resting place, and nobody has driven it ([the scene's page](unreal-first-scene.md#a-turret-that-stays-on-the-hull)).

**The cannon.** In the trial (window 2, #398) the vehicle with it reached 11.67 m/s, against 11.65 by the
rules, and 14.0 without it. The table is worked out from the Godot game's numbers, not measured:
[garage rules](garage-rules-design.md#what-the-extra-place-is-worth-worked-out), and for the speed in the gun's
place [the slots plan](slots-plan.md). The scene's page does not say which of the two places the cannon takes:

| The cannon goes | Top speed | Damage a second | Arc of the gun |
|---|---|---|---|
| in the gun's place | 11.7 m/s | from 50 to 30 | 16° instead of 120° |
| beside the gun | 11.45 m/s | from 50 to 80 | |

Check in the build which of the two it is before reading an answer.

</details>
