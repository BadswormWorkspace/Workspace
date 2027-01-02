# Scrap Arena: the rules of the garage

Design for issue #445, 2027-01-01, by nora-game-designer, with iris (balance,
#439), kai (progression, #383) and lena (screens, #384). It is a video game: every
part, weight and price is invented.

> **Status: on paper.** The owner chose six rules as **values to start the
> playtest from**, not as the final balance. Everything else here is a proposal.
> Nothing is built or tried, and this document starts no work.

Marks: **[Owner]** chosen by the owner; **[Proposed]** by this document, to be
changed by the playtest; *worked out* is arithmetic on the game's data at
`2c25bd7`. A script redoes it without the engine:
`projects/scrap-arena/evidence/445/garage_numbers.py`, its output beside it.

## What the owner chose

On 2027-01-01, at 19:54, to six questions of nora's review of pull request #430:
"Sì, tutte come base di playtest". Vera-partner records it in
`projects/scrap-arena/direction.md` (#446).

| | Chosen | How it sits with earlier decisions |
|---|---|---|
| 1 | **One extra weapon place on each machine, empty at the start** | answers how many, left open when the places became fixed (#217) |
| 2 | **A part fits by its category on any machine; one that cannot be used becomes scrap** | confirms what `slots-plan.md` assumed, and agrees with the tank's turret on the vehicle |
| 3 | **Buying back costs 12 scrap, and 36 for the tank's turret or a single track** | extends the wheel's 12. The vehicle's turret costs 12: the question named the tank's |
| 4 | **Who cannot pay gets a free minimum to start again, with no endless gain:** until the machine has it, scrap pays for nothing else | extends the last wheel's rule of `buy-back-wheels-design.md` |
| 5 | **A game closed during a fight reopens at the start of that fight** | completes "a game left halfway is saved and resumed" |
| 6 | **The unlock chosen as the garage opens is permanent** | an exception to "Undo covers every action of the visit" |

**One more answer, in iris's chat** at 19:56 the same day, as iris relayed it on
#439: a weapon in the extra place has **no surcharge** beyond its own weight. "A
— Nessuna penalità extra per ora": the playtest judges it, and then the balance
is looked at again.

Decided before, and unchanged: the machine changes only between fights; one
press mounts; Undo goes back one action at a time, to the start of the visit;
battered parts and the frame come back whole, free; two parts that are not
mounted can be compared.

## 1. The places, and what fits

| Place | On | Takes |
|---|---|---|
| Gun | both | turret gun, heavy cannon |
| Extra weapon **[Owner]** | both, empty at the start | turret gun, heavy cannon |
| Front | both | ram, glacis plate |
| Joint under the gun | both | vehicle's turret, tank's ring |
| Turret | tank | tank's turret |
| Wheels, four | vehicle | wheels |
| Tracks, two | tank | tracks |

**[Proposed]**

- **Where the extra place is:** on the vehicle's bonnet, in the middle, in front
  of the cabin; on the tank's hull, beside the ring. It has no joint, so the
  whole machine points the weapon.
- **A refusal says why,** before the press:
  `No place for this on the vehicle: 33 scrap`.
- **Scrap when it is taken.** A part with no place on the player's machine turns
  into scrap as it is collected, for what the workshop pays for a whole one, and
  the panel at the end of the fight says so. Its type is unlocked all the same.
- **Swapping a joint keeps what it holds.** If that would not fit, the swap is
  refused with the reason. Nothing falls off by itself.
- **A machine that cannot move cannot start the fight.** One with no weapon
  mounted can, since ramming is a way to fight, and the screen warns.

### What the extra place is worth *(worked out)*

| With a heavy cannon there | Mass | Top speed | Centre of mass | Damage a second |
|---|---|---|---|---|
| Vehicle | 320 to 440 kg | 14 to 11.45 m/s | 1.59 to 1.77 m high | 50 to 80 |
| Tank | 494.5 to 614.5 kg | 7 to 6.83 m/s | 1.54 to 1.58 m high | 30 to 60 |

- **It makes the cannon a reward.** In the gun's own place, on the vehicle, the
  cannon gives 30 damage a second instead of 50 and an arc of 16 degrees instead
  of 120, and the vehicle is slower. Beside the gun it adds.
- **On the tank it may be too good:** it costs 0.17 m/s. What holds it back is
  having to point the hull, and only play can say whether that is enough. If it
  is not, iris's sheet (#441) keeps a surcharge in reserve.
- **Not checked:** the real shapes, the turret turning above, the view from the
  seat. On the bonnet the cannon sticks out 0.5 m past the ram, so it may take
  the first blow of a ramming.

## 2. Prices

| Part | Scrapped whole in the workshop *(data)* | Bought back **[Owner]** |
|---|---|---|
| wheel | 3 | 12 |
| turret gun, heavy cannon, ram, tank's ring | 6 | 12 |
| vehicle's turret, tank's glacis plate | 8 | 12 |
| track, each | 24 | 36 |
| tank's turret | 33 | 36 |

Every price is above what the part pays when scrapped, so buying to scrap always
loses. A part left on a wreck gives at most half of that: 4 for the glacis plate,
not 8.

One siege tank killed at its core leaves 84 scrap at most
(`salvage-rule-design.md`). Buying back everything but the frame costs 84 on the
vehicle and 144 on the tank (`garage-balance-sheet.md`, section 3): that scrap
pays for all a vehicle can lose, not for all a tank can.

**[Proposed],** as for the wheels:

- only the parts the machine started with are offered, where their place is
  empty, and never more than it started with, less those mounted or held;
- a part comes back at level 1;
- a part whose place hangs from a missing one waits for it, but for a gun, which
  can go in the extra place.

## 3. Who cannot pay

**[Owner]** A player who cannot pay still gets the least needed to start again,
and it cannot be turned into endless gain.

**[Proposed]** in detail:

1. **The least** is something to move with, one wheel or one track, and the gun
   the machine started with. Only what is missing counts. All of it costs 24 on
   the vehicle and 48 on the tank.
2. **Missing** means neither mounted nor held.
3. **Cannot pay** means that the scrap held, with what the parts held would
   give, is under the price of what is missing. Then the garage takes the scrap
   there is, even none, and gives it.
4. **The gun goes in its own place if that can still hold it,** otherwise in the
   extra place. The tank's cannon holds to the turret, so without the extra
   place the tank would have to be given ring and turret too.
5. **Moving and firing come first.** While one of the two is missing, scrap pays
   only for that: no upgrade and no other buy-back.

**Why the fifth rule.** Without it, a tank with no tracks could take one free,
scrap it for 24, pay an upgrade and start again; or spend 84 scrap on upgrades
and then get the track for nothing. Iris tried every sequence of one visit on a
model of the tank's garage (#441): with the rule neither happens, and the
machine is never stuck. The model leaves out the turret, the ring and the second
upgrade.

**What it leaves open.** Who spends everything before each fight gets the least
free, and who saves pays for it, up to 48 a time. The playtest says whether
players find it and whether it matters.

## 4. The visit, and Undo

**[Proposed]** order of a visit:

1. The garage opens. **The unlock is chosen first,** one for each core
   destroyed, and the screen says that it is final. It belongs to all runs, and
   Undo starts after it **[Owner]**.
2. Battered parts and the frame are whole again. This is not an action.
3. The player acts: mount, swap, take off, scrap, upgrade, buy back. Each is one
   step of Undo, and each step gives back parts, levels and scrap together. A
   free part given by section 3 is a step like the others.
4. `Start next fight` ends the visit and makes everything final.

Before a press, the screen shows the price or the return and the figures that
change, with "better" or "worse" in words. After it, the machine, the scrap and
the name of the next Undo change together. All of it is clear with the sound
off.

- **The comparison needs one more line:** the hole a shot opens in brick, where
  the cannon beats the gun. Without it the table tells only the cannon's faults.
- **Each part says which machines can mount it** (kai, #383): with fixed places
  it is what the player has to know when choosing an unlock.

## 5. Saving

| Closed | It reopens |
|---|---|
| during a fight **[Owner]** | at the start of that fight, with the machine as it left the garage. What was collected in it is lost; types already unlocked stay |
| during a visit **[Proposed]** | in the garage as it was, Undo steps included |
| after a defeat **[Proposed]** | at a new run: the save goes as the core is destroyed, before any screen |

**[Proposed]**

- **Kept:** a file version, the machine, the parts mounted with place and level,
  the parts held with level, scrap, which starting parts are lost, the next
  fight, unlocks not chosen yet. Unlocked types are saved apart, at once.
- **Not kept:** damage to cubes, rubble, positions, anything in the middle of a
  fight.
- **Written** on entering the garage, after each action and on leaving.
- **A file that cannot be read, or names an unknown part,** is reported and
  kept. No part is dropped in silence, and nothing is written over it.

Repeating a fight to unlock another type is possible this way. The owner has
already accepted it for the first wave.

## 6. Acceptance criteria

For whoever builds it, in the three steps of the plan of the move (#430).
Places, undo, comparison, saving and every buy-back but the wheel's do not exist
in Godot, so the expected results are written from this document first.

**Places and mounting**

- [ ] Every part, tried in every place of both machines, is accepted or refused
      as in section 1, and each refusal has its reason.
- [ ] The extra place is empty at the start, on both machines.
- [ ] The figures shown before mounting are those of the machine after it.

**Prices and Undo**

- [ ] Every action shows its price or return first, and takes or gives that.
- [ ] After any sequence of actions, undoing all of them gives exactly the
      machine, the parts held and the scrap of the start. Checked on generated
      sequences.
- [ ] For each part that can be lost with the core alive, and for all together,
      with no scrap and nothing held, the machine leaves able to drive and fire.
- [ ] While the machine lacks the least, every upgrade and every other buy-back
      is refused, with the reason.
- [ ] No sequence gains anything by taking a free part more than once in a
      visit. Count what the player owns at the end, not how often the part was
      given.
- [ ] Undo never takes back the unlock.

**Saving**

- [ ] Saving and reading back gives the same machine, parts, scrap, lost parts
      and Undo steps.
- [ ] Closed during a visit, just after `Start next fight`, during a fight and
      just after a defeat, the game reopens as in section 5.
- [ ] A damaged file and one of another version are reported and not
      overwritten.

## 7. What the playtest judges

The measures and their thresholds are in iris's sheet (#441). Until there are
enemies that fight back, these values can be shown to work, not to be right.

| Value | Look at | A sign that it is wrong |
|---|---|---|
| One extra place | who fills it, on each machine | every tank mounts the second cannon, or no vehicle does |
| 12 and 36 | buy-backs wanted and not affordable | more than one visit in five |
| The free minimum | how often it is given, and who spends first to get it | it is the usual way to start a fight |
| Back to the start of the fight | fights closed on purpose | players close the game to avoid a defeat |
| The permanent unlock | unlocks chosen by mistake | a player asks to take one back |

## Not decided here

- The driver's cabin (#391) and when it is built.
- The frame's reinforcements and their plates (#378).
- The starting configuration and its limit (#368).
- The bonuses between neighbouring parts: they stay as they are, and the figures
  shown include them.
