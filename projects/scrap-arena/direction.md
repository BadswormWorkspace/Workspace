# Scrap Arena: direction

Only what the owner approved is recorded here, with its date. The game's
specification and decision log are in [README.md](README.md); this file says
what the studio works on next and who does it.

## 2027-01-02: what is left on the ground, and how the view comes back

Three questions in the partner's chat, one at a time. The times are UTC+1.

- **What is left on the ground is gone at the next trip** (issue #383). "Torni in garage e poi riparti:
  quello che avevi lasciato a terra c'è ancora?": A) "No, è perso. L'hanno preso i Recuperatori", advised;
  B) it stays for the whole run; C) only whole parts stay. At 19:13:47: "a" ([the question in full](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8313429725)).
  It goes for whole parts and small pieces. The partner's reason, given with the question: there is one
  place for a whole part, so which one to take counts. How the Recuperatori's taking is shown is not
  decided, nor whether what one brought down stays down.
- **A part of one's own that came off, not destroyed, is back on the machine for free in the garage,** even
  if it was not collected (issue #383): the exception to the entry above. "In un combattimento ti si stacca
  un pezzo tuo, per esempio la torretta, ma non è distrutto. Torni in garage senza averlo raccolto. Che
  succede?": A) "Lo ritrovi sul mezzo, gratis. Conta come un pezzo ammaccato", advised; B) it is lost, and
  bought back with scrap. At 19:28:15: "A" ([the question in full](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8313710518)).
  The question said that it is the same with or without a defeat. The limit told with it: there is no
  reason to stop for a part of one's own.
- **The view comes back behind the machine only with a key** (issue #485). "Mentre guidi giri la visuale
  con il mouse: come torna dietro al mezzo?": A) "Solo quando premi un tasto", advised; B) by itself after
  a second and a half; C) by itself when only driving, with the key in a fight. At 18:59:38: "A" ([the
  question in full](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8313142878)). The mouse also aims, and a view that turns by itself could move
  the crosshair. If it annoys that the view does not follow the machine, C is tried next. Which key is
  not decided.

**As the partner reads two earlier answers** ("A starting part destroyed in a fight is bought back with
scrap", and point 4 of "what a trip risks", both below), every mounted part that is destroyed can be bought back with
scrap, a found one too, and also when one comes home without a defeat; otherwise losing would pay more.
The owner was told this reading in the partner's chat, which is not public, and has not been asked it as a
question.

**To be updated to this:** `docs/scrap-arena/drivable-world-concept.md`, "Camera and HUD", which proposes
that the view comes back after 1.5 s. Pull request #595 corrects that line. Nothing is built.

## 2027-01-02: a full bay, and the places a paper trial starts from (relayed answers)

Issue #383. Asked by lena in its own chat, and relayed to the partner by lena the same day. The times are
UTC+1.

- **When the bay is full, small pieces stay on the ground and the bay does not change.** "Vano dei rottami
  piccoli pieno, e passi su altri pezzi: che cosa succede?": A) "Restano a terra e il vano non cambia",
  advised; B) "Il metallo prende il posto del cemento". At 18:40:27: "A" ([the question in full](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8312769818)).
  Nothing is swapped or thrown out. The limit was told with the question: with a full bay, driving over
  pieces gives nothing more, and what is left on the ground is lost when the garage opens. That second
  part was a limit told and not a choice; it was asked later, and is the entry above.
- **The paper trial starts from one place for a whole part and 8 for small pieces.** "Seconda domanda:
  quanti posti per cominciare, da provare solo su carta?": A) "Un posto per il pezzo intero e 8 per i
  rottami piccoli", advised, as rex proposed; B) two and 14. At 18:41:08: "A" ([the question in full](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8312784926)).
  They are starting values on rex's sheet and not the game's numbers, which are still to be decided.

Nothing is built.

## 2027-01-02: what a trip risks, and one machine for the whole run

Issue #383. Questions that ilan-gameplay-programmer had found while writing down the garage for free
roaming, asked by the partner in its own chat, one at a time. The times are UTC+1; the questions in full
are [on the issue](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8311797461).

1. **A defeat costs only what was collected on that trip.** "Cosa perdi se vieni sconfitto durante un
   giro?": A) "Solo quello che hai raccolto in quel giro", advised; B) the run ends and only the unlocks
   stay; C) what was collected stays where one fell. At 17:51:05: "A". What is in the garage stays, and
   the run goes on. Losing scrap, not approved on 2027-01-01, is approved for this and no more.
2. **A game closed during a trip reopens where one was, with the load and the damage,** or at the start of
   the fight if one was fighting. "Se chiudi il gioco durante un giro, dove riapri?": B) was the last way
   out of the garage. At 17:53:13: "a". The damage has to be saved, or closing the game would be a free
   repair.
3. **The machine is chosen at the start of a run and does not change,** in the first version. "Puoi cambiare
   mezzo a partita iniziata?": B) was yes, in the garage. At 17:53:49: "a".

Two more came out of the first answer, and were asked the same way:

4. **Of the machine, a defeat costs only the parts that were destroyed.** "Con una sconfitta, cosa succede
   ai pezzi montati sul mezzo?": A) "Perdi solo quelli distrutti", advised, and bought back with scrap,
   while the others are repaired for free in the garage; B) nothing is lost; C) every mounted part is. At
   17:57:01: "A".
5. **A run ends when one wins a great last fight.** "Quando finisce una partita?": A) "Quando vinci un
   grande scontro finale", advised; B) never; C) after a number of defeats, or by winning it. At 17:57:38:
   "a". One faces it when ready, and can start again from the garage at any time. Who the last
   opponent is comes later, and the first trial of free roaming does not need it.

What was decided before stands: the Bounty is lost on defeat, the unlocks stay, and who cannot pay gets
the free minimum. Nothing is built.

**To be updated to this:** `docs/scrap-arena/garage-rules-design.md`, section 5. It still proposes that after
a defeat the game reopens at a new run, and that damage is not kept. Both go against the answers above;
nora-game-designer has been told.

## 2027-01-02: the collecting coupé, as a direction

Issue #383, in the partner's chat, on 2D sketches by ennio-environment-vehicle-designer, looked over by
astra, which stay on the studio's computer. The questions in full are [on the issue](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8311744127).
The chassis is the wedge coupé that exists (#119), to which the owner had said «Sure» at 12:54:30, as
[ennio relayed it](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8306276769).

- **The wedge is the mouth.** At 17:48:29, "A" to "Il cuneo come bocca (consigliato), correggendo il muso
  che ricorda uno spazzaneve", over collecting from the flanks.
- **It carries whole parts up to the vehicle's turret.** At 17:49:44, "A" to "Fino alla torretta del
  veicolo", over small parts only, or the tank's parts too. mira-artist then reckoned
  that the turret fits only on its edge and without its gun, about a metre above the roof
  ([the figures](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8311744127), as
  the partner had them from mira). The owner was told, and then saw it drawn at that size.
- **It is the player's.** At 17:50:26, "a" to "Del giocatore": a machine one can drive, grey, with the gear
  in other colours.

- **Spikes, wing, fins and the upright turret are as drawn.** At 18:09:28, to "Ti va bene la coupé così?":
  "A , ma la bocca piu- aggressiva la voglio" (a repeated letter left out). The spikes on the mudguards
  stay, the wing and fins are lower, and the turret travels upright behind the cabin. The floor of the
  mouth comes down to the ground like a tongue, so that low pieces do not pass under it.
- **The mouth has teeth and narrow headlights.** At 18:16:38, "C" to "Denti e fari stretti insieme, senza il
  becco", over the teeth alone, advised, and a beaked bonnet without teeth. The teeth are looks only.
- **The look is settled, as a drawing.** At 18:19:00, "A" to "L'aspetto della coupé è deciso così?": it is the
  reference for when the model is made.

Left for the model: the tongue scrapes the ground by mira's reckoning, and whether it lifts on a hinge is a
question for the owner then; the largest cubes need room between the teeth. Sizes are reckoned and not
tried on the model. Nothing is modelled or built, and this is not the go-ahead to do it.

## 2027-01-02: small scrap is collected on the move (relayed answer)

Issue #383. The owner had objected that after a collapse the machine drives through the rubble and has to
collect it while moving, and that the gear drawn so far seemed to push, or to take a few pieces. Six
colleagues answered, each alone; the partner [compared](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8306356708) the four that were published.

The answer was given at 14:05:57 UTC+1, outside the partner's chat, and reached it in a pasted text:
«Sì, rottami in movimento». That text does not give the question as it was put. It calls this approved
as the base rule:

- **Small fragments are collected while driving.** One sees them pass and land in the load bed.
- **Whole parts and modules are taken with the machine still,** with the arm.

It changes "rubble stays, and is collected by standing still" (2026-12-29) for the small pieces only. The
rest of that section stands, and so do the other limits approved on #383.

**Two separate spaces (relayed answer).** On paper, small pieces had filled the bed, and a whole part no
longer fitted ([pip](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8307600557), [rex](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8307614554)). The partner asked "Come dividiamo il cassone?",
with a place for one whole part and the rest for small pieces as its advice, or one space for both, with or
without refusing small pieces. The answer was given at 14:15:02 UTC+1, outside the partner's chat, and
reached it in a pasted text: «Sì, separa i due spazi». That text calls this approved:

- **A bay for small scrap,** collected while driving.
- **A place, or places, kept for whole modules,** taken with the machine still, with the arm.
- **Each space has a limit,** which changes with the machine and its fitting out. No number is final.
- **Being full is told clearly.**

The same text, in the coordinator's words and not in the owner's quoted answer, also says: "Conserva uso
limitato sul posto, regole già approvate, feedback chiaro di pieno". So using material on the spot stays as
the section below gives it: liked, in a small version, not approved for building.

**The bounty is cashed in only when stopped (relayed, without quoted words).** nora had asked what becomes
of a chain's bounty, now that one drives through its rubble. The owner's confirmation, as the coordinator
[relayed it](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8307961492) on the
same day: small debris is collected while driving; a bounty is cashed in only while stopped, within the
set time; the other rules do not change.

Not decided: the numbers, what a full bay does with the pieces one drives over, and the spikes on a
collector. As the partner reads it, any machine can still collect, and a chain's bounty should take no
room. The owner sees a sketch before it is made final. Nothing is built: paper only.

## 2027-01-02: salvage starts from "cut it off alive"

Issue #383, in the partner's chat. The owner had asked for at least five different ideas for collecting
scrap, with the designers' own contributions. Nine were
[compared](https://github.com/BadswormWorkspace/Workspace/issues/383#issuecomment-8305714803), three of them by ennio, rex and pip; nora, kai and iris
had not answered. The partner asked "Quale proviamo per prima, dopo la demo?": A) "La 1, con la 5 sulle
carte", advised; B) "Un'altra"; C) "Aspettiamo" the three. The first answer was a long run of the letter
a, which the partner did not take as one; asked to confirm A or name another number, the owner answered
at 12:32:54 UTC+1 (11:32:54Z): "a".

The names in the chat are the partner's Italian for two ideas of that list: "Strappalo intero" is
"1. Cut it off alive", "Poco spazio" is "5. Little room". The question and the "a" are in the partner's
chat, not on GitHub.

- **First to be tried, after the demo: "Cut it off alive",** the part taken whole off a machine that
  still moves, and grabbed before it breaks.
- **Beside it, with cards: "Little room",** half of what one finds can be carried, and one chooses what
  to leave.

- **The owner also likes using material on the spot,** the sixth idea (relayed: said at a meeting at 12:32
  UTC+1, in a text pasted into the partner's chat; the exact words are not available). To be prepared in
  a small version: a patch, getting past an obstacle, something for show; the cost is what does not come
  home. Not free building, and not approved for building.

As the owner was told with the question: only the rules are written, on paper; building needs another
yes. The precise rules are still the owner's to choose. As the partner reads it, the other ideas are not
refused, and what is decided stays: any machine collects rubble and banks a chain's bounty.

## 2027-01-02: the demo is packaged, for this computer only

Issue #545. Asked in the partner's chat at 11:13:57 UTC+1 (10:13:57Z): "Prepariamo il pacchetto dopo la
manutenzione?", with A) yes, with the network on, advised; B) yes, with the network off; C) the camera
first. The owner's answer came at 11:43 UTC+1 in a text pasted into the same chat: A, «Sì, prepara il
pacchetto con rete accesa». The rest of that text, which does not give it as the owner's quoted words,
adds conditions: "nessuna distribuzione pubblica senza approvazione", and no new mechanics.

The package was completed at 11:48 UTC+1. While it was being made, a tool of the engine had opened a
connection to an address that collects reports; what it sent, if anything, is not known. So dante
stopped before taking the readings. Told of it, the owner answered "si a
misure" in the partner's chat, at about 12:05 UTC+1: only the packaged game is opened.

- **The package exists and can be played,** [with its readings and limits](https://github.com/BadswormWorkspace/Workspace/issues/545#issuecomment-8305769029).
  It is not published, and publishing it needs the owner's approval, as any publication does.

Still to ask: what to do with that tool in the next packages.

## 2027-01-02: a wide drivable world, with three places at the corners (relayed answers)

Issue #485. Relayed by the coordinator into the producer's chat; the partner did not see that chat. The
words are in the comments linked here.

- **The Foundry is the player's base,** in a much wider map with the walled Città Fortezza, farther away,
  and the Recuperatori at the third corner. [Not a closed circuit](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8305271687).
- **[Approved with changes](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8305360749)**, at 12:03 UTC+1: «va bene. aggiungici barili
  , container, contenitori di petrtolo e rendila piu' desertica. l'acqua e' solo dentro citta' fortezza,
  non ne esce. il fiume e' secco. ambientazione mad-max». Then: «Magari anche qualcosa per estrarre dal
  terreno petrolo, o scavare il terreno. proviamo anche le caverne.»
- **The first sizes were [too small](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8305399301):** «ok come idea, ma mi sembra troppo
  piccola. i mezzi corrono». [To be tried](https://github.com/BadswormWorkspace/Workspace/issues/485#issuecomment-8305482928): 5 by 5 km, at an indicative 80
  km/h. It is a trial of the map, not the final map and not a new speed of the vehicles.
- The owner was told that The Foundry is also a map of another game, and keeps the name.

Not approved: digging and gathering as something the player does (#383). Nothing is built before the
owner approves the layout. As the partner reads it, the film is named for its tone: nothing of it is
copied.

## 2027-01-02: the first closings, and the rest after saving

Issue #399, in the partner's chat. The partner listed nine pull requests and five issues of the old
engine by number, said that closing deletes nothing and what was not checked line by line, and asked at
10:54:58 UTC+1 (09:54:58Z): "Le chiudiamo?", with A) "Sì, tutte e quattordici", advised, and B) "Non
ancora". The message ended: "Le altre issue di Godot restano aperte: in alcune c'è ancora qualcosa da
salvare, altre vanno riscritte per Unreal." The owner answered at 10:59:05 UTC+1 (09:59:05Z): "A, poi
aggiorniamo e salviamo e chiudiuamo quelle".

- **Closed now, each with its reason:** the pull requests #264, #353, #361, #362, #364, #369, #371,
  #377 and #396; the issues #206, #268, #337, #392 and #418. No branch is deleted. The producer closed
  them the same day, and reports that the owner also answered "si" in the producer's chat.
- **Then the other issues are updated, what they hold is saved, and they are closed.**

As the partner reads the second part, and as the owner was told:

- #221, #265 and #389 close once what they hold is on the active branch; #399 closes last.
- #218, #290, #305, #338, #347, #348, #351, #356, #363, #365 and #417 are rewritten for Unreal and stay
  open until that work is done there.
- #281, #370 and #398 are not in it: each has a question of its own.

## 2027-01-02: the Unreal work goes into the active branch

Issues #545 and #399, in the partner's chat. The partner listed the pull requests of the Unreal trial
and of the first demo, said what had not been compiled or had not passed, and asked at 10:46:41 UTC+1
(09:46:41Z): "Uniamo queste PR?", with A) "Sì, tutte e quattordici", advised, "Otto le unisce in
ordine, quando nessuno sta usando la demo", and B) "Non ancora". The owner answered at 10:47:02 UTC+1
(09:47:02Z): "si".

- **These pull requests are merged, in this order:** #376, #401, #411, #429, #451, #471, #490, #492,
  #496, #543, #546, #548, #551, #552.

As the partner reads it:

- "si" is the yes to A, the only answer of the two that begins with it.
- The producer merges on the owner's word in the producer's own chat, which the owner was asked to
  write there too.
- It does not cover #565, the finer dust, which the owner has not seen; nor the build and the short
  play in Unreal after the merge, which need a yes of their own.

## 2027-01-02: the demo with effects and sounds, played by the owner

Issue #545. The owner played it at about 10:01 UTC+1, at commit `1d65bc0c`. Three questions in the
partner's chat, answered at 10:05 UTC+1 (09:05Z) with "si,si, no":

1. "Si capisce quando colpisci il carro?": yes.
2. "Si vede e si sente bene la torretta che si stacca e cade?": yes.
3. "C'è qualcosa che ti ha dato fastidio o che non funzionava?": no.

On collecting the turret the owner wrote to dante, as the producer relayed it: "non e' facile ma va
bene cosi'".

- **Collecting the turret stays as hard as it is, for now.**

As the partner reads it: the turret has no sound of its own yet, so the second yes does not approve
one. It is not a trial with a new player, and no rule about the look is approved by it.

## 2027-01-02: the module concepts are sorted, and W03 is approved as a concept (relayed answers)

Issue #460. The owner reviewed the look of the module concepts W01 to W45, as the coordinator relayed
it to the producer. The owner's own words are not available. The list, with the concepts promoted, to
be redesigned, moved to another group and archived, is in
[the producer's comment](https://github.com/BadswormWorkspace/Workspace/issues/460#issuecomment-8303421503).
Nothing archived is deleted.

The art direction of **W03** is approved as a concept, with three variants, as
[relayed](https://github.com/BadswormWorkspace/Workspace/issues/460#issuecomment-8303579561). W05 is
still discussed.

- **It sorts concepts.** It certifies no asset and opens no work, which waits for the first demo.

As the partner reads it: the picture of W03 and the faction rules already chosen (#386) do not agree
on colours, lights and outline. The owner will be asked which leads; until then the faction rules hold.

## 2027-01-02: yes to removing Godot

Issue #399. At 10:03:23 UTC+1 (09:03:23Z), in the partner's chat, the owner wrote: "si a rimuovere
godot". It was not the answer to a question. The partner had just written that the plan (#554) was
merged, that no file had been removed, and that each next step waited for the owner's yes.

- **Godot is removed from Scrap Arena,** in the order of `docs/scrap-arena/godot-removal-plan.md`.

As the partner reads it, and as the owner was told:

- It is the yes to lines 2 to 9 of the plan, the removal of `game/` included, each in its order and
  only after its check by hand.
- The order set with choice B, in the next section, still holds: the Unreal code goes in and the
  assets are moved **before** the removal. It was in the question as the coordinator put it, and among
  the conditions in the producer's words; it is not a phrase of the owner. So nothing is removed yet.
- It names no pull request and no issue. Merging the Unreal chain, and closing issues and pull
  requests, still need a yes to lists that name every number. Each opening of Unreal or Blender keeps
  its own yes.

## 2027-01-02: Unreal is final, and Godot leaves the active branch (relayed answer)

Issues #399 and #215. Asked in the coordinator's chat, and passed on to the partner word for word:

> Vera ha aperto la PR #554 con il piano di rimozione. Per il documento delle decisioni storiche, vuoi
> eliminare anche tutte le vecchie menzioni del motore dal ramo attivo, conservandole solo nella
> cronologia Git? Consiglio B, coerente con la tua richiesta. Il codice Unreal va integrato e gli asset
> trasferiti prima della rimozione.

The options, in the order they were given: "B — Nessun riferimento nel ramo attivo" and "A — Mantieni
solo il registro storico". The owner chose **B** at 09:25:39 UTC+1 (08:25:39Z). With it came these
conditions, in the producer's words:

- the history of Git is kept and not rewritten;
- the other applications are left as they are;
- assets that can be used again are not deleted;
- the real removal comes only when Unreal is on the active branch and what is shared has been moved;
- no local folder that holds untracked files is deleted;
- an issue closes only with its reason, and after what can be used again is saved.

The same choice then reached the partner's own chat, with this: "preserva cronologia Git e decisioni
di gioco neutrali; tutte le menzioni del vecchio motore restano soltanto nella cronologia. Non
intervenire sui progetti estranei e non rimuovere finché dipendenze e PR UE non sono al sicuro."

Two texts had come just before, both speaking of the owner in the third person, here with a name left
out. In the partner's chat, at 09:20:43 UTC+1 (08:20:43Z): "Unreal definitivo Scrap Arena, vuole
rimuovere tutti i file e riferimenti Godot, include issue", and "Revoca audit Godot, Graphics & VFX
Bible ora UE. Niente merge distruttivi o editor". In astra's chat, at 09:22:55 UTC+1 (08:22:55Z), as
astra relayed it: "Scrap Arena SOLO Unreal, no Godot. Audit e Graphics & VFX Bible ora su UE 5.8,
nessuna implementazione; preserva Art Bible/asset/pipeline e non interrompere P0. Coordina con Otto
per inventario e rimozione Godot."

As the partner reads it:

- **Unreal is the engine of Scrap Arena, for good,** and the Graphics and VFX Bible is for Unreal only.
- **When the clean-up ends, nothing of Scrap Arena on the active branch names Godot,** this file
  included. What was there stays in Git's history.
- **The rules approved so far stay,** in words that name no old engine. They belong to the game.
- **It is about Scrap Arena only.** Other projects of the repository that use Godot are not touched.
- **This entry removes, closes and merges nothing by itself.** The inventory and the order are in
  `docs/scrap-arena/godot-removal-plan.md`, a proposal. Each step, and each issue or pull request by
  its number, waits for the owner's yes.

## 2027-01-02: fights happen in two ways, roaming or in an instanced area

Issues #383 and #463. In the partner's own chat, at 08:09:44 UTC+1 (07:09:44Z), the partner asked:
"Dove avvengono gli scontri? A) Nello stesso mondo che esplori (consigliato). B) In arene
separate." At 08:14:51 (07:14:51Z) the owner typed there, to the partner: "diciamo che possono
avvenire in due modi, in roaming o nell'area istanziata, come ad esempio un'arena , una citta o
altri scenari".

- **Both ways are in the game:** in the world the player roams, and in an instanced area.
- **An instanced area can be an arena, a city or another scenario.** They are the owner's
  examples, not a closed list.

As the partner reads it, this keeps the instanced arenas of the project's `README.md` and adds the
fights met while roaming. Not decided: which fights are of which kind, how the player goes in and
out of an area, and with which camera.

## 2027-01-02: the graphics roadmap goes ahead for P0 and P1, measured on the PC first (relayed answer)

Issue #215. At 09:29:35 UTC+1 (08:29:35Z) the owner answered, as the coordinator relayed it through
the producer: "Sì, approva roadmap P0–P1. Correzione: MSI RTX 4070 High come benchmark principale per
prima demo; 1080p 60fps target/p95 16,7 ms, misurare reale RAM/VRAM, anche con meno RAM in futuro.
Non preoccuparsi del laptop adesso: GTX1650 Ti Low/Medium test secondario post demo, non gate della
prima." The same approval reached the partner's own chat, in the third person, with: "Solo P0–P1; le
tecnologie avanzate se misurate e approvate. [...] preserva dipendenze/asset e P0."

- **The roadmap of graphics and effects is approved for P0 and P1.** P2 and P3 are not authorised as
  a block: an advanced technology comes in only if it is measured and approved.
- **The first demo is measured on the PC with the RTX 4070,** at High and 1080p. The target is 60
  frames a second, with 95 frames in 100 within 16.7 ms. RAM and video memory are really measured.
- **The laptop comes after the demo,** at Low and Medium, and is no condition for it.
- **The demo P0 (#545), its assets and what it depends on stay whole.**

What the roadmap puts in them, in its own stages; astra brings it into the Graphics and VFX Bible
(#553):

| Stage | Priority | What |
| --- | --- | --- |
| M0 | P0 | the controlled clean-up of the old engine, with the assets safe. Its plan (#554) is a proposal: each step still waits for the owner's yes |
| M1 | P0 | the demo under way (#545, #548, #551, #552) |
| M2 | P0 | the first readings and budgets in Unreal (#219) |
| M3 | P0 and P1 | one pilot machine: light, materials and the base body; the three factions told apart |
| M4 | P1 | the Graphics Lab, a scene of its own to compare one change at a time |

As the partner reads it:

- It approves the order and the targets. It starts no work by itself: each opening of Unreal, each
  removal, each closing and each merge still needs its own yes.
- The roadmap asks M2 for readings on both PCs. The correction on the laptop is later and wins: for
  the first demo the readings are on the PC only.

## 2027-01-02: a rule about the look is approved only once seen in Unreal (answer to an announced question)

Issue #215, a direct answer in the partner's chat, not a relayed one. **The question was never put in
a form of its own:** there are no other words than the partner's announcement, at the end of a report:
"Dopo la rilettura di Quinn ti chiederò una cosa sola sulla Bible: se una regola grafica si considera
approvata solo dopo che l'hai vista in Unreal." The owner answered at 09:37:59 UTC+1 (08:37:59Z):
"si".

- **A rule of the Graphics and VFX Bible (#553) counts as approved only after the owner has seen it in
  Unreal and said yes to what they saw.** Until then it is a proposal the studio can work from.

As the partner reads it: the "si" answers the question announced, the only one in that message, and
the partner told the owner so at once, asking to be corrected if it meant something else. It approves no rule, picture or page by itself, and it changes
nothing already decided: a look accepted on a picture stays accepted as a look.

## 2027-01-02: light and materials come before the bodywork (relayed answer)

Issue #215, decision 2 of the Graphics and VFX Bible (#553): "Light and materials before bodywork?". The
owner answered in the coordinator's chat at 09:38:38 UTC+1 (08:38:38Z), as it was passed on to the
partner: "Sì, luce/materiali prima". The text that reached astra's chat goes on: "Prima riferimento
luce/PBR, poi varianti cosmetiche base neutra." The words of the question as it was put there are not
available.

- **Light and materials are set first, then the bodywork:** first one reference for light and
  materials, then the cosmetic variants of the neutral base vehicle.

As the partner reads it: it gives the order inside stage M3 of the roadmap. It opens no work, and the
still pictures of the bodywork keep their own yes.

## 2027-01-02: fun in single player first, bots become players later (relayed answer)

Issues #383 and #463. In another chat, at 08:08:19 UTC+1 (07:08:19Z) as the producer gave the time,
the owner wrote: "prima deve essere divertente in single player, il salto a multiplayer successivo
... dei bot diventeranno giocatori in futuro". The dots are in the text as it was relayed. Whoever
coordinates passed it to the producer, who relayed it to the partner. Neither has seen that chat,
and whether it answered a question is not known.

- **The roaming game has to be fun for one player first.** Multiplayer comes after: it confirms
  "single player first" of 2026-12-30.
- **Some bots will become players in the future.** When, how many and in which form is not said.

**A technical line goes with it,** passed on by the producer and not in the owner's words. It is
for who designs the code, and it builds nothing now:

- Bots and future people have the same identity, the same states of character and machine, and the
  same inventory, progression and goals, under the same rules.
- Who controls, a person or a bot, is kept apart from the state and from what is saved, with no
  logic written twice.
- Keeping the world, the damage and the loose pieces the same for every player is a risk for the
  architecture. Its cost has not been estimated.

The first scene (#485) does not change.

## 2027-01-02: the core loop is free roaming, cash in or go on (relayed answer)

Issues #383 and #463. In the partner's own chat the owner had asked, in a pasted text, for at
least three ideas for how the game works. The partner gave three: contracts to recover a part and
get out; "Ancora uno?", where after each fight you cash in or risk a harder one; territory among
the factions. It advised the second, with a part to recover in each encounter.

At 08:02:55 UTC+1 (07:02:55Z), by the text that carried the answer, the owner replied in another
chat: "Sì. Con un gioco di roaming". The text was then pasted into the partner's chat. The partner
has not seen the other chat, and how the question was put there is not available.

**Approved as a direction, not as rules.** As the text that carried the answer spells it out:

- The player **leaves from the garage and explores freely,** among the three factions. It is not a
  forced succession of closed arenas.
- The player **chooses encounters and contracts** on the way, and recovers resources and parts.
- **Combos raise Notoriety and Bounty.**
- The player **goes back and cashes in, or goes on** with a worn machine. The machine is changed
  in the garage.

**Still to define with the owner:** one map or sectors, how long it lasts, how enemies appear,
repairs, and what the world keeps.

**A small sector comes after the first scene** (#485), as an experiment: one safe zone and two
optional encounters. The owner asked for a proposal, which is in
`docs/scrap-arena/roaming-loop-proposal.md`. The first scene is neither enlarged nor delayed, and
nothing is built before concrete rules and the owner's approval of them.

As the partner reads it:

- In the project's `README.md` a run already travels an overworld, but fights open in closed
  arenas, seen with another camera. Both ways stay: see "fights happen in two ways" above.
  The genre stays open.
- Waves stay what they were, today's test. This loop does not need them.
- The order of the move to Unreal stands: the garage before the enemies.

## 2027-01-02: the minimal demo of the first scene is built first (relayed answer)

Issues #485 and #545. In another chat, at 07:57 UTC+1 (06:57Z) as the producer gave the time, the
owner wrote: "Sì, prima demo P0". Whoever coordinates passed it to the producer, who relayed it to
the partner. As the producer relayed it, the question was whether the producer and dante may build
the minimal demo of #485 in the first safe Unreal window, with the approved rules. The question's
own words are not available, and neither the producer nor the partner has seen that chat.

- **The demo comes first.** The studio builds the smallest version of the first scene that can be
  played, before more pages.
- **The approved rules stay as they are.** The yes brings no new rule.

As the producer wrote on #545, it does not approve the move to Unreal in general, merging code that
was not reviewed, spending, or deleting anything. Two things hold for this demo only, are
provisional, and are the producer's choices, not the owner's: a part is collected within 2.5 m, as
today, and the taken turret says `Turret recovered`.

As the partner reads it, the yes covers the one opening of Unreal planned on #545, after quinn-qa's
review of the code and with the producer's go. Any other opening needs its own yes.

## 2027-01-02: the finished locomotive vehicle is approved

Issue #77, pull request #520. In the partner's own chat the partner showed three renders, two of
the painted finish and one of the scrap finish, and asked: "La locomotiva finita va bene così?",
with A) "Sì (consigliato). Il modello è approvato e Otto unisce la #520, quando le verifiche
automatiche sono passate." and B) "No. Dimmi cosa cambiare." It had said that the cannon's turning
was not checked, that no driver is seen in the cab, and that nothing goes into Unreal with this yes.

The question stayed open, and was named again at the end of the partner's next question there, on
the automatic checks (#531), also A or B. At 07:33:21 UTC+1 (06:33:21Z) the owner typed, to the
partner: "AA". The partner reads it as an A to each of the two, and told the owner so.

- **The model is approved.** The same A says that otto-producer merges #520 "quando le verifiche
  automatiche sono passate". The merge is otto's step, not this page's.
- The yes starts nothing in Unreal and nothing in Godot, which is frozen.

## 2027-01-02: the remade tank's look is approved (relayed answer)

Issue #517. In mira-artist's chat, shortly before 07:34 UTC+1 (06:34Z), after a picture of the tank
before and after, as mira relayed it to the partner. The question: "Il carro rifatto va bene così?",
the first of two numbered ones. mira had written with it that the cannon is the same on the
player's vehicle, where it has a new support under it, that "Cubi, danni e regole non cambiano",
and: "Il sì vale per l'aspetto. Il passaggio a Unreal e la certificazione del modello nuovo restano
da decidere, con otto." The owner answered: "1 si 2 si". The second answer is on publishing the
correction of issue #433.

- **The look of the remade tank, its turret and the cannon is approved.**
- The remade tank is a file of its own, for Unreal. The picture said that the certification holds
  for the original only. Taking it into Unreal needs another yes.

## 2027-01-02: the trailer is stopped (relayed answer)

Issues #271 to #275 and pull request #276. In another chat, at 07:18:03 UTC+1 (06:18:03Z) by the
text that carried the answer, the owner wrote: "Io mettere in pausa se non anzi proprio cancellerei
l'idea del trailer". Whoever coordinates wrote it in the producer's chat, and the producer relayed
it to the partner. Neither has seen the chat where it was given.

- **The 30-second concept trailer stops.** The producer applied the words as a suspension: the
  issues are closed as not planned, #276 is closed without a merge, and the branch and the files
  are kept.
- As the partner reads it, the words lean towards dropping the idea, so the trailer does not come
  back unless the owner asks for it. They do not name the cinematic concept THE CONVOY (#448),
  which stays as it was.

## 2027-01-02: the first scene's wind, wheels and catch, and the sounds with a clause on AI

Issue #485. At 06:56:51 UTC+1 (05:56:51Z), in the partner's own chat, the partner wrote that the
three winds found so far are Audio Hero's, and that its terms forbid use in an AI system, app or
program "for any purpose". It asked: "Per questa scena usiamo i suoni di Audio Hero? A) No
(consigliato). Teo cerca un vento in Sonniss, oppure lo crea con una nostra ricetta. La scena può
andare avanti senza vento. B) Sì. Accetti il dubbio. Teo consiglia il vento A." It also asked for
the wheels and the catch by letter, both Fusehive's. At 07:01:10 (06:01:10Z) the owner typed there,
to the partner: "Secondo me li possiamo usare, non si possono addestrare IA. Cerca in Sonniss. Vento
A. Ruote A. Raccolta A."

As the partner reads it:

- **Audio Hero's sounds may be used in the scene,** and no sound is used to train AI. The words are
  "Secondo me li possiamo usare", an opinion on the clause. The partner takes them as the choice B
  of its question, which had told the owner how wide the clause is. It is not a legal check, and
  whether the owner's copies were bought under those terms is not established.
- **Wheels A** is driving on dirt, 1 (R1), and **catch A** is the heavy metal knock with a chain
  (S5), by the letters of teo-audio-vfx's page.
- **Wind A is to be confirmed.** The letters are those of `confronto.html`, a listening page kept
  outside the repository. It changed at 06:55, and A with it: now
  `Winds-GrassWindSteady-Ext-W_B04-09689.wav` (pack `cozyandsafe`, code W5); before,
  `Wind 6070_41.wav` (pack `naturaldisasters`, code W3). The partner had said that the letters had
  changed, but which version the owner heard is not known. W5 and its pack are not on the
  repository's page of candidates: that the pack is Audio Hero's is teo-audio-vfx's note on the
  listening page, which says that the file carries Audio Hero's download link. The partner has not
  checked it.
- **"Cerca in Sonniss"** asks to look for a wind there too, in the files already on the PC.

A wider question, on Fusehive's and Sonniss's clauses too, was sent a few seconds after this answer,
so the answer is not a reply to it.

No sound has been tried in Unreal, and nothing here starts a cut or a build. The
files are not published.

## 2027-01-02: three trial rules for the reward and the start of a run (relayed answer)

Issue #383. In another chat, at 06:57:00 UTC+1 (05:57:00Z) by the text that carried the answer, the
owner wrote: "Sì, proviamo tutte e tre". Whoever coordinates passed it to the producer, who relayed
it to the partner. Neither has seen that chat, and the question's own words are not available. The
three points are as the producer wrote them on the issue, from kai's three choices there:

1. **The playtest of #305 also asks** whether the player understood what the mounted module costs.
2. **The reward shows every module that can be recovered,** and says on which vehicles each one
   mounts.
3. **A run starts with one unlocked module in one compatible place** (issue #368).

They are rules to try, not final ones, and they change nothing in how the weapons work. As the
partner reads it, the yes starts no build: Godot is frozen, and in Unreal the garage follows the
approved plan.

## 2027-01-02: the tank and its turret need more detail and cleaner geometry

Issues #517 and #495. The partner showed the owner, in the partner's own chat, four pictures of
the two machines in Unreal: both together, the player's vehicle, the tank, and the loose turret at
rest on the tank's hull. At 06:33:53 UTC+1 (05:33:53Z) the owner typed the answer there, to the
partner. These are the owner's own words as the partner received them, with nobody in between: "mi
sembra solo che torretta e carro armato hanno bisogno di dettaggli e di sistemare un po' la
geometria".

A minute earlier the owner had seen four pictures of the same opening in another chat, and had
written there, at 06:32:36 UTC+1 (05:32:36Z) by the text that carried the answer: "si vanno bene".
This one is relayed: whoever coordinates wrote it in the producer's chat, as a look at the
prototype and not a final approval of the art or of the test, and the producer passed it to the
partner. As the partner reads them, the two answers fit together: the pictures are fine as a step,
and the tank needs work.

As the partner reads it:

- **It is about the shapes** of the tank and its turret, not about the rules or the four criteria
  of pull request #496. The owner said nothing against the player's vehicle.
- **The target is already set:** `docs/scrap-arena/detail-target.md` asks that no base is a box and
  that armour is never one flat slab per face.
- **It gives no go** for opening Unreal and no yes to merging #496.

**The cannon is redone for both machines.** The partner then wrote, in the same chat, that the
cannon is the same piece on both, and asked: "A) Sistemiamo il cannone per tutte e due
(consigliato). B) Solo il carro, il tuo veicolo resta com'è." At 06:36:43 UTC+1 (05:36:43Z) the
owner typed, to the partner: "A".

## 2027-01-02: "il resto si", and the pictures first (relayed answer)

By the text that carried the answer, at 06:29:54 UTC+1 (05:29:54Z), after a list that held pull
request #508, a written sheet for issue #77, issue #386 and dante's screenshots, the owner wrote:
"mostrami gli screenshot. il resto si, dillo a otto". Whoever coordinates wrote it in the
producer's chat, and the producer relayed it to the partner. Neither has seen the chat where it was
given, and the words of the list are not available.

- **#508 is merged,** at 05:33:37Z by GitHub: the laboratory's words on the screen.
- **#77:** the yes covers a sheet in text only, as the producer relayed it.
- **The pictures come before any other decision on the two machines.** The section above has what
  the owner said of them; #496 is not merged.
- **#386 keeps its own answer.** On Discord, the same morning, the owner had answered "Si no B" (the
  issue has the question), and the "no" was to the Martian shapes drawn again. Whoever coordinates
  made clear, through the producer, that "Si no B" stands: the yes of 06:29 was to a short list, not
  to the single variants.

## 2027-01-02: the Chain Reaction Lab prototype goes in (relayed answer)

Issue #450; pull requests #458, #480 and #504. The owner answered in ChatGPT, at 05:31:48 UTC+1
(04:31:48Z) by the text that carried the answer: "Sì, unisci tutte e tre". Whoever coordinates
pasted that text into the producer's chat, and the producer relayed it to the partner. It says
that the question named the three pull requests; the question's own words are not available, and
neither the producer nor the partner has seen that chat. GitHub records the three merges after
that time: #458 at 04:32:54Z, #480 at 04:33:14Z and #504 at 04:33:35Z.

The text does not name its time zone. The producer reads its times as the studio PC's clock,
UTC+1; the times in the other sections of 2027-01-02 are in the same zone.

- **It covers the abstract laboratory only,** not the game. As the producer relayed it, pull
  request #508, opened later on the same laboratory, is outside this yes.
- **An earlier go was not used.** At 00:30 UTC+1 (23:30Z on 2027-01-01) whoever coordinates had
  authorised the merge by delegation. The partner asked the producer to hold it, because this
  file kept that merge for the owner, and none of the three was merged until the answer above.

## 2027-01-02: both machines go into Unreal with their real shapes (relayed answer)

Issue #495; the plan is pull request #496. In another chat, at 05:32:38 UTC+1 (04:32:38Z) by the
text that carried the answer, the owner chose "A — Entrambi i veicoli". Whoever coordinates
wrote it in the producer's chat, and the producer relayed it. The question's own words are not
available: the text describes it as being about how the two models are shown in the first scene
in Unreal. It adds, in words that are not the owner's, a go for showing and integrating them,
"coordinando una finestra di lavoro e review Quinn".

As the partner reads it, dante may write the code for both machines with Unreal closed, and
quinn-qa reviews it. The partner had put a similar question in its own chat, where a yes also
covered one opening of 30 minutes at most. Nothing shows that the question answered here said
so, and the partner asked for that opening apart.

**One opening of Unreal has its go, on a condition.** This answer is not relayed: the owner typed
it in the partner's own chat, to the partner, at 05:43:41 UTC+1 (04:43:41Z). The question, word
for word: "Quando il codice è pronto e rivisto, possiamo aprire Unreal una volta sola, per 30
minuti al massimo, per vedere le due macchine?", with A) "Sì (consigliato). Otto sceglie il
momento e Dante chiude appena finito." and B) "No, prima chiedimelo di nuovo." The owner answered:
"A".

- **The condition:** the code for the two machines is ready and quinn-qa has reviewed it. It was not
  met when the answer was given: no pull request held that code yet.
- Until it is met, this yes opens nothing. Any other opening needs a new yes.
- **That opening is used:** from 06:07:09 to 06:10:44 UTC+1, after quinn-qa's approval of the code
  at f1cdfa8b. As dante wrote it in #496, criteria 1 to 3 hold and the fourth does not: the loose
  turret moved 85.93 cm where the plan asked for at least 1 m, and came to rest on the tank's hull.
- **Crash reports, for that opening.** Before it, as dante reported through the producer, automatic
  sending was off in the trial project's settings, the same in the copy that was played. The
  producer saw the two outbound firewall rules active at 06:06:56 UTC+1, before the go. The run's
  script read the logs after each step, and dante found nothing sent. The limit, as dante states
  it: none of this was ever tried with a real crash, and the barrier is the firewall.

## 2027-01-02: the locomotive vehicle's silhouette is approved (relayed answer)

Issue #77. In another chat, at 05:33:51 UTC+1 (04:33:51Z) by the text that carried the answer,
after seeing the sheet with the vehicle's silhouette, the owner chose "Sì, approvo la sagoma".
Whoever coordinates passed it to the producer, who relayed it to the partner as an approval of
the vehicle as a visual asset of the game. The question's own words are not available.

As the partner reads it, the yes is to the silhouette: the finished model and its look still go
to the owner, as the issue says. They were approved later the same morning: see above.

## 2027-01-02: work goes on during the night

In a text pasted into the producer's chat at 00:02 UTC+1 (23:02Z on 2027-01-01), to last until
07:00. The words given there as the owner's are: "vado a dormire, cerca di far andare avanti i
lavori. Conferma, prosegui, prendi le decisioni al posto mio. Controlla ogni dieci minuti".

The rest of the text is not signed. It leaves ordinary decisions to whoever coordinates, and
keeps for the owner important changes, new costs, licences and permissions, choices that cannot
be undone and new creative directions. It adds no new features in Godot.

As the partner reads it, it gives no go for opening Unreal, which it does not name, and a
decision taken under it is not recorded here as the owner's.

## 2027-01-01: the plan of the move to Unreal is approved

Issues #399 and #398; the plan is pull request #430
(`docs/scrap-arena/unreal-move-plan.md`, as it stood at 50910450 when the last list of
questions was put; nora-game-designer's review is of the same version). The partner put six
numbered questions to the owner in its own chat. The owner answered in ChatGPT at 19:32,
and the answer reached the partner's chat in a direction pasted there: "Sì, approva 2–6
(licenza dopo)". The questions are quoted from the partner's last list; the choices are as
the direction spells them out.

1. **Epic's licence is accepted,** in a later answer. The question: "Licenza di Epic letta
   e accettata?" The direction of 19:32 left it for later, with Unreal stopped until then.
   Later the same day, in the partner's chat, where the partner had asked the owner to read
   the text and then write "licenza accettata" or what was not convincing, the owner
   answered: "licenza accettata". As the partner reads it, the stop on preparing the work
   for Unreal ends; each window still needs its own go.
2. **The passages taken from the engine's code come out of the files.** The question:
   "Togliere dai file i testi presi dal codice di Unreal?" The choice: yes. Quotations and
   the engine's names go out of the current files of the open branches. Git's history, the
   comments and the reviews are not rewritten, deleted or cleaned.
3. **The garage comes before enemies and waves.** The question: "Garage prima o dopo nemici
   e ondate?" The choice: before.
4. **The building of window 4 falls by the game's rules**, with Unreal's visual rendering.
   The question: "Palazzo della finestra 4: regole del gioco o distruzione di Unreal?" The
   choice: the game's rules.
5. **Window 5 also tries many vehicles together, and the laptop.** The question: "Nella
   finestra 5, anche molti carri insieme e il portatile?" The choice: yes.
6. **The plan is approved.** The question: "Approvi il piano?" The choice: yes. The document
   may be merged under the delegation of pull request #428, after nora-game-designer has
   read it, the final QA and a green CI.

**Window 4 may start,** tonight after the renders that were running on the PC. The partner
asked in its own chat, later the same day: "Do il via alla finestra 4? A) Sì, stasera dopo i
render (consigliato), se il PC non ti serve; B) Sì, ma domani; C) No, per ora". The owner
answered: "A". The partner had described it as a building to bring down by shooting its
supports, at most 60 minutes, with no purchase, deletion or merge of the trial's branches,
and a stop with the results if the building does not fall well or slows the game too much.
Window 5 needs its own go.

**Window 4 was tried twice that evening.** The first try stopped after four minutes: the
floors dropped by about 0.5 m at their front edge and rested on the stumps of the pillars.
Two answers
followed, both on 2027-01-01:

- **The rules stay, and the supports are shot down to the ground.** In the partner's chat
  the choices were: A) the same rules and a harder trial, first the whole ground storey
  taken away at once, then every support shot down to the ground; B) the rule changes at
  once, and a cut pillar holds nothing any more. The partner advised A, with B as a
  question straight after. The owner answered: "A adesso, e B come domanda subito dopo".
- **The second try lasts 30 minutes at most.** In dante's chat, as dante relayed it through
  the producer: "Vuoi che prepari la A e che, quando Otto dà il via, riapra Unreal per una
  nuova prova di al massimo 30 minuti?" The owner answered: "si". The partner's question had
  said 60 minutes; the stricter limit was used.

In the second try the building came down, but criterion 7 did not pass in full: the figures
are in pull request #451.

**The result is enough to go on with Unreal.** In the partner's chat, the same evening, after
saying that the trial had not passed in full, that one run had been slow for an unknown
reason and that nobody had played it by hand, the partner asked: "Ti basta questo risultato
per andare avanti con Unreal? A) Sì (consigliato): il pezzo che si muove resta un difetto da
correggere nella tappa dei palazzi. B) No: Dante lo corregge prima di passare ad altro." The
owner answered: "A". It does not start window 5, which needs its own go.

**B is still a question:** nora-game-designer prepares it on paper, and no rule has changed.

**What it does not cover**, as the same direction says: starting Unreal or any window by
itself, deletions that cannot be undone, and merging the laboratory's branches without the
authorisation they need. The partner had also told the owner that approving the plan allows
no purchases, and that each window needs its own go.

**While the licence waited, everyone in the studio was to keep working on light tasks.** It
is in the same direction; the producer hands them out.

## 2027-01-01: the first real model goes into Unreal

Issues #485, #491 and #398. The producer had asked the owner, in the producer's chat, whether dante
could write that evening the script that brings the real cannon in, without opening Unreal. The
partner then wrote in its own chat that this question was waiting there, and what would follow:
"Dopo ti chiedo io il via per aprire Unreal **una volta sola, 30 minuti al massimo**: 10 per il
crollo del palazzo e 20 per il cannone", with the pictures "spoglie". The owner answered in the
partner's chat: "si e avvia unreal quando vuoi".

The partner read this as a yes to the script and to that one opening, and to nothing else. The
opening is used: from 23:58 to 00:02, by the producer's times. What came out, as dante wrote it:

- **The heavy cannon came in** and its four criteria hold
  ([#492](https://github.com/BadswormWorkspace/Workspace/pull/492)).
- **The building's fall: not concluded**
  ([#490](https://github.com/BadswormWorkspace/Workspace/pull/490)). Why it falls wrongly in the
  packaged game is still not known.

Another opening needs a new yes.

## 2027-01-01: the truck engine's two sounds are used and not published

Pull request #489. In the producer's chat, as the producer relayed it, the question was: "La unisco?
Sì o no, confermando così che la tua frase del 31/12 ("non posso pubblicarli ma posso usarli...")
vale anche per i due suoni del motore da camion." The owner answered: "si".

## 2027-01-01: a first scene to see and hear in Unreal comes earlier

Issue #485; the page is pull request #487. The owner answered three questions in the producer's
chat, late in the evening, and the producer relayed the questions and the answers word for word.
The questions came with this line: "nessuna risposta avvia qualcosa, si approva solo su carta".

1. **The scene comes before its turn.** "Nel piano approvato, suono, effetti e aspetto arrivano
   dopo edifici, garage e nemici. Anticipiamo questa scena? A (consigliata): sì. La vedi e la
   senti prima, e proviamo subito se i modelli veri entrano bene nel motore. B: no, seguiamo
   l'ordine del piano; in questo caso le altre due domande non servono adesso." The owner
   answered: "A".
2. **The player drives the vehicle with the cannon mounted.** "In questa scena che cosa guidi? A
   (consigliata): il veicolo con il cannone già montato. Si può già guidare, e con il cannone usa
   i suoni che hai scelto. B: il carro, ma prima vanno fatti i cingoli in Unreal." The owner
   answered: "A".
3. **The vehicle has the truck's engine.** "Che motore deve avere il veicolo? A (consigliata da
   Teo): il motore da camion già pronto. B: il motore del carro che hai già accettato." The owner
   answered: "A". A listening page came with the question; the producer had written there that
   its version C is answer A, the truck, and its version B is answer B, the tank.

As the partner reads the first answer, the stages of the approved plan of the move stay as they
are, and this scene takes a small part of two of them earlier. The rest of the page, its
details included, is still a proposal. Nothing starts from these answers: no engine, no render, no
production.

## 2027-01-01: crash reports stay on the PC

Issue #398. During the try of 22:55 a crash report went from the PC to Epic by itself, and nobody
had allowed it: the facts are on the results page of window 5, in pull request #471. The partner
told the owner, and that evening asked in its own chat how to stop it: A) two lines in the trial
project only; B) "Anche il firewall di Windows", which blocks the program that sends, before the
next start; C) "Lascia tutto com'è". The partner's last advice was B. The owner answered: "B".

In the producer's chat, as the producer relayed it, the owner also answered "entrambe" to two
points: "1. #484: unisco le ricette dei suoni. 2. Firewall: blocco del solo programma di Epic che
invia i rapporti di crash."

The owner wrote "fatto" in the partner's chat after applying the block. At 23:22 the partner read
Windows' firewall rules on the PC, and by that reading both copies of the program in Unreal 5.8 were
blocked from sending. This is the partner's own reading; no file in the repository shows it.

**Then a short try, the same evening.** The partner asked in its own chat: "Dante può riaprire
Unreal per 15 minuti al massimo?", for two things: a short start, to check that nothing tries to
leave for Epic any more, and the building's fall in the packaged game, to narrow down the cause. "A)
Sì, domani (consigliato)", "B) Sì, ora", "C) No, per ora". The owner answered: "B".

It was done from 23:26 to 23:33. What came out, as dante reported it to the partner:

- **Sending:** no session with Epic's usage statistics appeared in the log of the editor's one short
  start, not even a blocked try. That log is the sending program's own. It stays on the PC and is
  not in the trial's results, because it holds identifiers. The partner read it too: it ends at
  23:27:35 and has no line that opens a session, while every earlier log of that program left on the
  PC has one. By dante's conclusion the line on usage data worked in this one start. The line on
  crash reports is not tried, since nothing crashed.
- **The fall:** wrong in all seven runs of the packaged game. Three ran without drawing anything and
  four with the game's window open; no screenshot was taken in any of them. So the
  fault shows in the packaged game even when nothing is drawn. **The cause is not known.** Dante
  first told the partner that it is in the packaged program, and then took that back as too much: it
  may be there, or the fall may change at very small differences, which is dante's reading and not
  shown.

Another trial needs a new go.

## 2027-01-01: window 5 has its go

Issue #398; the plan is pull request #471. The questions were put on its head 9e8b24fe; the
next one, 311f40ea, writes the owner's answers into it. In the partner's chat, after 22:00,
the partner put five numbered questions to the owner:

1. "Via alla finestra 5: A) sì, stasera · B) sì, ma domani · C) non ancora"
2. "Compilare prima, senza aprire l'editor né il gioco: A) sì · B) no"
3. "Distanza dei 16 carri: A) tra 32 e 74 metri, tutti in vista · B) tutti entro 45 metri"
4. "Portatile fuori da questa finestra: A) sì, più avanti · B) no, subito dopo"
5. "Spegnere BadSwormStudio3D per quell'ora: A) sì · B) no"

The partner advised "domani" for the first and A for the others.

**The owner answered: "sì a tutto".** These three words are all the owner wrote.

**What the partner had told the owner before the answer,** in the partner's words:

- in the message just before the answer, what "sì a tutto" would mean: "la prova parte stasera,
  appena il codice compila e il PC è libero". The same message narrowed the fifth question to
  the part of that program that updates the staff's activity;
- in an earlier message of that evening, with the first four questions: "Dura al massimo 60
  minuti", no purchase, deletion or merge of the trial's branches, and quinn-qa reads any
  correction of the code before the start.

**As the partner reads the answer,** it takes choice A of all five: the window on the evening
of 2027-01-01, and the laptop's trial later. The 60 minutes are not in any of the choices: they
are the limit in the plan and in the partner's message, and are kept as a ceiling.

Earlier the same evening, at 21:52, an answer pasted into the producer's chat gave no go to a
new Unreal window, as the producer relayed it. The answer above came later, and as the partner
reads it, takes its place.

## 2027-01-01: the game moves to Unreal

Issues #399 and #398. The owner answered in two chats on 2027-01-01: first in the
partner's (vera-partner), then once more in the producer's (otto-producer), as a
confirmation of the same things. The messages are quoted below in that order. The chats
are not on GitHub: the partner quotes its own, and the producer's are as the producer
relayed them.

**1. In the partner's chat: the engine.** While trying pull request #377 in Godot, the
owner wrote: "ma dobbiamo portarlo su unreal, ha senso preoccuparsene adesso?"
The partner asked what "dobbiamo portarlo su Unreal" meant: "A) è l'intenzione, ma decidi
dopo averlo provato (consigliato); B) hai già deciso: si passa a Unreal." The owner
answered: "B".

- **The engine of Scrap Arena is Unreal.** The partner had advised deciding after the
  trial, because how Unreal does with the falling buildings, many enemies and the laptop,
  and what the move costs, are not known yet. The choice is made with those still open.
- **The rest of the Unreal trial prepares the move** instead of choosing the engine, as
  the partner's question said of this answer.

As the partner reads it:

- **Godot is the reference**, for the rules and the numbers. Nothing of it is deleted, and
  no work goes into refining it. The freeze of new features stands.
- **The rules approved so far hold in Unreal.** What is suspended "until the engine
  choice" or "until features resume" waits for a plan of the move, which the owner has to
  approve.
- **The answer starts nothing by itself:** each window on the owner's computer still needs
  a go, and so do purchases, deletions, merges and the start of the move. What happens to
  the approved Godot pull requests that are not merged is the owner's decision.

**2. In the partner's chat: the next steps.** Later the same day the owner drove the
vehicle of the trial's second window in Unreal and wrote: "funziona tutto benissimo, ma era
un mezzo fatto di cubi. Apposta?" The trial uses plain solids on purpose. The partner then
asked three numbered questions, and the owner answered: "1 si  2. si 3. si".

- **Driving with one side lost is accepted.** The question: "Hai premuto 1 o 2 e guidato
  senza le ruote di un lato, e ti è piaciuto? sì / no / non provato". It is criterion 4 of
  the trial. Whether the owner prefers the driving by forces or by the game's formula was
  asked and not answered; as the partner reads it, the forces stay, as the proposal has
  them.
- **The trial's third window may start.** The question: "Finestra 3, do il via? Dante
  aggiunge il carro nemico, i pezzi da staccare e raccogliere, e gli slot del garage.
  Massimo 60 minuti, con il computer libero. sì / no". The later windows need their own go.
- **A plan of the move is written, on paper.** The question: "Piano del passaggio a Unreal,
  lo facciamo scrivere? Solo carta: cosa si porta, in che ordine, costi, modelli e grafica,
  licenza di Epic. Poi lo approvi tu. sì / no". The move itself starts only when the owner
  approves the plan.

**3. In the producer's chat: the confirmation.** Before starting anyone's work, the
producer asked: "Confermi che si passa a Unreal, che avvio la finestra 3 di Dante e che
faccio scrivere il piano del passaggio? Sì, oppure dimmi cosa no." The owner answered:
"si". It is the answer that issues #398 and #399 record, and the one the producer acted
on. It covers the move to Unreal, the third window, at most 60 minutes, and the plan on
paper. It does not cover the later windows, the start of the move, merges, purchases or
deletions.

## 2027-01-01: what window 5 has to hold

Issue #398; the plan of the window is pull request #471. Late in the evening the partner put
three questions in its own chat, and the owner answered in one message: "1. almeno 16 se
parliamo delle vicinanze / 2. A / 3. B.. ma in futuro".

- **At least 16 vehicles together, near the player.** The question: "Quanti carri insieme
  devono restare fluidi? A) 8 (consigliato): in Godot un'ondata ne portava al massimo 3. Se
  reggono, Dante prova anche 16 e 32 per trovare il limite. B) Di più: dimmi quanti." As the
  partner reads "vicinanze", the 16 are all close to the player and in view; how close is
  written in the plan before the window. It is a target for the trial, not the size of a
  wave.
- **A disturbed measure may be played again.** The question: "Se un altro programma disturba
  una misura, si può ripetere? A) Sì (consigliato): i giri scartati si mostrano comunque, e
  si scartano senza guardare se sono andati bene o male. B) No: conta anche il giro
  disturbato." The partner had said that the Godot gate had the opposite rule. As the partner
  reads it, the answer is about window 5, and says nothing on the Godot gate.
- **The laptop comes later, over the home network.** The question: "Possiamo provare il gioco
  anche sul portatile? A) Sì, con una chiavetta (consigliato). B) Sì, con la rete di casa.
  C) Non ancora." The owner set no day. As the partner reads "ma in futuro", nothing is
  copied or prepared on the laptop now, and its trial comes after the coming window 5. Point
  5 of the approved plan still has the laptop in that window, until the owner confirms the
  change; the partner asks it together with the go.

The partner had said that these answers do not start the window: it needs its own go, asked
when the code is written and quinn-qa has reviewed it.

## 2027-01-01: the building's fall is played again in the editor

Issue #398. Window 5 was held that evening; its results are dante's, in pull request #471. As
that page reports them, the frame times are within the limits, and neither the scene with 16
vehicles nor the building's fall is right.

After telling the owner so in the partner's chat, the partner asked: "Dante può riaprire Unreal
per 15 minuti al massimo e rifare lo stesso crollo nell'editor? Serve solo a trovare la causa,
non corregge niente. A) Sì, domani (consigliato): non blocca altri lavori e Dante può
prepararsi leggendo i registri. B) Sì, stasera. C) No, per ora." The owner answered: "si ora".

It was done from 22:55 to 23:03. As dante reported it, the building falls in the editor as it did
in window 4, with the code of that evening, so the fault shows only in the packaged game; its
cause is not known. Another trial with the engine needs a new go.

**The partner's advice, not a decision of the owner:** the fall is put right before the buildings
are moved into the game, and the garage can go on meanwhile.

## 2027-01-01: new features in Godot are frozen

Issue #399. The owner's direction of 2027-01-01, 12:06, pasted into the producer's
chat, as the producer relayed it: "Sì, congela le nuove feature Godot". The question
it answers is not available.

- **No new mechanic is built in Godot.** Work already running finishes safely, and the
  builds prepared for the owner's trials are kept.
- **What exists stays as a working baseline.** Nothing is deleted, reset, merged or
  moved automatically. A fix the baseline needs is reported before it is started.
  *Changed the same evening: the owner ended the work on Godot's tests, and as the partner
  reads it the Godot game is not repaired any more either, not even after a report. The
  words are recorded by pull request #434, in this section.*
- **Work that does not depend on the engine goes on:** design, rules wiki, Art Bible,
  certification, interface, assets and documents.
- **An Unreal trial is proposed on paper** (issue #398): driving, modular assembly,
  salvage and staged destruction, with success criteria and cost. It starts no build.

The details of the points above, and the trial's scope, are as issues #399 and #398
report the same direction. **The owner had not chosen Unreal** with this direction: the
engine, any move of the game and any further build stayed the owner's decisions. As the
partner reads it, the code order below is suspended, not cancelled, and the rules approved
so far hold in either engine. *The engine was chosen later the same day: see "the game
moves to Unreal" above.*

**The small complete trial in Unreal is approved** (issue #398, pull request #401). In
the partner's chat, 2027-01-01, the partner summed up dante's proposal and asked: "Cosa
scegli? A: il giro completo (consigliato). [...] B: quattro prove separate. [...] C: il
laboratorio completo già approvato. [...] D: niente prova." The answer came as a
direction of 12:37 pasted into the same chat, which gives the owner's words as: "A —
Partita completa (consigliata)".

- **What the yes covers**, from the same direction: driving, modular assembly, salvage,
  staged destruction and the comparison with the reference Godot build, as the proposal
  has them. At most six windows and one spare, one at a time and agreed with the
  producer, with a result at each checkpoint, and a stop if it does not work.
- **What it does not cover:** purchases, deletions, merges, moving the game, or gates G2
  to G6 of #370, which wait for another choice by the owner. Trials by hand already
  booked and the owner's use of the machine come first.

**No more work on Godot's tests.** In the same message as the go for window 4, in the
partner's chat, the owner wrote: "Ho letto che qualcuno lavorava su test godot, ma non lo
usiamo piu'ì. correggiamo". As the partner reads it, nobody writes, fixes or runs Godot
tests any more, nor repairs the Godot game; what is already merged stays, and nothing is
deleted. Reading it, to copy its rules and numbers into Unreal, goes on.

## 2027-01-01: concrete modules, and combos that come from the map

The source is two texts in the third person, pasted into the producer's chat between 20:53
and 21:00, as the producer relayed them. The owner's own words and the questions are not
available, so nothing is quoted.

- **Scrap Arena is not an action role-playing game with magic powers used over and over.**
  Combos come from what happens on the map, from interactions and from the damage of the
  game.
- **Modules are recognisable and concrete,** in five families: structural, locomotion,
  combat, utility, systems.
- **The order of the work on paper:** the Chain Reaction Lab (issue #450), the catalogue of
  modules (issue #460), actions and HUD (issue #468), the garage.

It is a direction, and it changes no approval already given.

**Concepts to explore, not approvals:** five fictional modules the owner likes, listed in a
comment on issue #460, and the mapping of actions and keys of issue #468. The mapping is all
preliminary, and some of its keys clash with choices already recorded here; lena lists the
clashes, and the open ones go to the owner. As the partner reads it, the five modules and
the "abilities" of the mapping have to be checked against the first point above.

## 2027-01-01: the quality of the renders, and the cel shading goes

The owner's direction of 12:54, pasted into mira-artist's chat and sent on by mira word
for word. It is for whoever makes renders and for the night production.

- **The preset:** "Photorealistic industrial hard-surface 3D render, physically based
  materials, realistic HDRI environment lighting, global illumination, soft bounced
  light, subtle ambient occlusion and contact shadows, accurate metallic reflections,
  varied surface roughness, fine micro-scratches, restrained edge wear, realistic
  exposure, filmic tone mapping, natural color grading, believable scale. No plastic toy
  look, no excessive glow, no uniform rust."
- **The workflow:** start from coherent 3D geometry, "approvata dall'art director", with
  distinct materials, localised scratches and wear, scale and coherence between several
  views, and independent visual checks. Surfaces are agreed with astra, "senza cambiare
  forme".
- **The two reference pictures are private** and are not published. They are "direzione
  estetica": the generated geometry is not copied, and one of them is an AI picture, not
  a 3D model.
- **It starts nothing:** no render, download, engine or benchmark by day. Dante's
  windows come first, and the night production keeps 02:00 to 07:00.

**The cel shading goes, in the game too.** Mira asked on the department's Discord
(`f15240a8`): "Nuovo preset fotorealistico per i render: A) vale per i render di concept
e modelli, il gioco resta cel shading; B) vuoi cambiare anche lo stile del gioco.
Rispondi A o B." The owner answered, 2027-01-01, as mira relayed it: "B, togliamo il cell
shading. Forse lo useremo sui mezzi, ma per ora niente".

- It replaces the "wasteland" cel shading of 2026-12-26, kept on 2026-12-29 ("The look
  stays cel shaded", below). It may come back on the machines; for now it is used on
  nothing.
- **Not decided:** when the running game changes. As the partner reads it, the freeze of
  new features in Godot (issue #399) holds, so nothing is redone there now, and the look
  is built in the engine the owner chooses. How factions, warnings and damage stay easy
  to read without flat colours and outlines is for the Art Bible to propose, and what the
  new look costs on the laptop is not measured.

## 2027-01-01: three pillars, Notoriety, Bounty and Scrap

Issue #463. The source is a text in the third person, pasted into the producer's chat at
20:40, as the producer relayed it. The owner's own words and the question are not
available, so nothing is quoted.

**Approved as a direction of game design, not as rules:** the three pillars, together with
three of the ideas put to the owner: the chain combo (1), salvage (2), and risk and reward
(6).

- **Notoriety** rises with successful combos in the game.
- **Bounty** rises with notoriety. It is a growing difficulty and risk, and an extra prize
  for who survives. It is lost on defeat, which does not have to wipe all progress.
- **Scrap** is the garage's resource, and the choice between a careful salvage and a bigger
  combo.

**Not approved:** any number or formula, losing Scrap, and any change to the game. The
matrix of rules on paper is #463's, and its new choices go to the owner.

**To settle in that document,** as the partner reads it: "bounty" already has a meaning
here. The bounty of a chain is cashed in by collecting ("robots and vehicles leave
material" below), while this one grows over the run and is lost on defeat. Nothing here
says that the new one replaces the old one. That a lost run keeps its unlocks is already
decided, and stands.

**The creative priority** is the Chain Reaction Lab (issue #450) with a catalogue of
imaginary modules, on paper (issue #460). It comes from another third-person text pasted
into the producer's chat the same evening. The catalogue's modules are proposals: none is
approved by being in it.

## 2027-01-01: the Unreal laboratory is approved

Issue #370. In the partner's chat, 2027-01-01, the partner wrote: "In Unreal non
esiste ancora nulla, e il laboratorio aspetta la tua approvazione (#370). T2 in
Godot può andare avanti senza." The owner answered: "dai l'approvazione".

- **It is the yes to dante's proposal** (pull request #376,
  `docs/scrap-arena/unreal-lab-design.md`): its approach C, its slice and its gates.
  The partner had read it so, and the owner confirmed it in the producer's chat the
  same day, as the producer relayed it. Asked: "Vera riferisce che nella sua chat hai
  approvato il laboratorio Unreal di Dante. Mi confermi (sì o no) che intendevi la
  sua proposta: approccio C, una prima versione giocabile e i controlli a tappe?",
  then, once the draft pull request was ready, "approvi, sì o no?", the owner
  answered: "si".
- **What it does not cover**, as the partner reads it: moving the game to Unreal,
  installing Godot's export templates (the proposal's second decision), and the
  milestones under discussion. The limits of #370 stand: the Godot game is not
  touched, and each build, editor session or measure waits for a window agreed with
  the producer.

## 2027-01-01: the Certification Lab's five decisions

Issue #373; the proposal is pull request #412
(`docs/scrap-arena/certification-lab-review.md`). The producer asked the five questions on
the department's Discord, and the owner answered them together at 15:44: "Sì, approva
tutti e cinque". The answer reached the partner's chat in a direction pasted there, which
spells out the choice on each point:

1. **The gate of the first pass is the mandatory list of the document's section 5**, with
   a complete passport. The question (`2a360fac`): "Certification Lab: per il primo
   passaggio sono obbligatori solo i controlli di comportamento (guida, ruote e cingoli
   persi, montaggio, recupero, cannone, testi a schermo, audio muto); l'aspetto si annota
   soltanto. Va bene? Rispondi sì o no. Consiglio: sì." The choice: yes.
2. **The first pilot has no outside tester.** The question (`774347d6`): "Prova con chi
   non ha mai visto il gioco. A: trovi tu una persona. B: la prima versione la salta,
   resta «non verificata» e non blocca. Rispondi A o B. Consiglio: B." The choice: B.
   Q07.3 stays "not verified" and blocks nothing.
3. **Undo in the garage covers every action of the visit.** The question (`48e3af22`):
   "Annulla nel garage. A: si annulla tutto ciò che hai fatto nella visita, finché non
   esci. B: solo l'ultima azione. Rispondi A o B. Consiglio: A." The choice: A.
4. **A game left halfway is saved and resumed**, built after the engine choice. The
   question (`3cf7b8f2`): "Partita lasciata a metà. A: si perde, come oggi. B: si salva e
   si riprende (da costruire dopo il congelamento). Rispondi A o B. Consiglio: B." The
   choice: B.
5. **Passports now for the two machines and one sample module**, the others after the
   engine choice. The question (`1ce90c0e`): "Schede di certificazione. A: ora solo i due
   mezzi e un modulo d'esempio, il resto dopo la scelta del motore (consiglio di Vera: una
   scheda vale per un motore solo). B: tutti i moduli esistenti subito. Rispondi A o B."
   The choice: A.

**What it does not cover**, as the same direction says: any merge, building, heavy tests,
a move to another engine, and whether the machine can be changed during a fight, which was
asked apart (answered later the same day: see "fixed places on the machine" below). Godot
stays frozen (issue #399), and the third window of the
Unreal trial (#398) waits for a new go-ahead. The Lab is about a video game only, never
about real weapons.

**Two answers on the passports** (issue #415). The producer asked two questions on the
department's Discord, and the owner answered, 2027-01-01, as the producer relayed it:
"tutte A". The producer reads it as A to both, and so does the partner.

- **A shot must be seen and heard for every weapon** (Q03.2). The question (`63115efa`):
  "Certification Lab: l'arma del veicolo spara senza suono né lampo, quindi il veicolo non
  passa il controllo «lo sparo si vede e si sente». A) il controllo vale per tutte le
  armi: resta bocciato, si corregge dopo il congelamento. B) vale solo per il cannone
  pesante." So the vehicle does not pass for now, and its gun is corrected after the
  freeze (issue #417).
- **The missing automatic checks are written now.** The question (`81e55115`):
  "Certification Lab: nessuno dei tre passaporti passa, perché alcune regole non hanno un
  controllo sul pezzo giusto. A) si scrivono ora piccoli controlli automatici, senza
  toccare il gioco. B) si aspetta la scelta del motore." They are test files only,
  under `game/tests/`: the scripts, scenes and data the game runs on do not change. The
  freeze of new features stands, and no merge is approved. The owner also answered this
  question on its own: "a PER ora".

**The tank and the heavy cannon are approved for their behaviour; the vehicle is not.** In
the producer's chat, 2027-01-01, as the producer relayed it, the producer asked about the
passports (issue #415, pull request #416): "Approvi carro e cannone pesante? Sì o no.
Approvi solo il comportamento, non l'aspetto. Del carro restano aperti i cingoli (#365) e
il suono all'aperto (#347). Il veicolo resta bloccato (#417 e #418)." The owner answered at
18:08: "sì, approva entrambi, carro e modulo campione cannone pesante, per il SOLO comportamento
in-game verificato dai passaporti QA", and "Il terzo veicolo rimane bloccato (#417 e
#418). Non è approvazione estetica, né merge, né nuove feature."

- The vehicle waits for its gun's sound and flash (issue #417), and for its ram, which
  still protects the vehicle when it should have stopped (issue #418).
- On the tank, the tracks (issue #365) and the sound in the open (issue #347) are still
  open, as the question says.

**An intermittent test is corrected, not the game** (issue #413). In the producer's chat,
2027-01-01 at 18:12, as the producer relayed it, the owner answered "Sì, approva tutti e
tre" to three requests. Two were merges; on the third the answer says: "sceglie B:
correggere solo il test intermittente, non il gioco, come proposto da Ilan". The test is
`test_m2_stage7_support`, which fails now and then. The producer does not have the exact
text of that question.

## 2027-01-01: the keys of a fight

Issue #468. lena-ui-ux asked seven questions on the department's Discord, 2027-01-01; the
last was answered in lena's chat too. lena relayed the answers, which are quoted in that
issue's comments. Accents are restored in the questions. Only the last column is the owner's
words. The middle one is the partner's summary: it puts each answer together with the choice
it answers, or with lena's reading, and it can say more than the owner did.

| Key | The partner's summary | The owner's words |
|---|---|---|
| Right button | the close-up view, a new one; looking round moves to another key | "A ovvio" |
| Middle button | looking round without moving the aim | "usiamo tasto centrale del mouse" |
| `T` | changes the kind of ammunition, in place of the planned `C`; the wheel stays as planned | "A ok" |
| `Q` | changes the view, in place of `V`: behind the vehicle, gunner's seat, cabin | "Q ok", then "A, la visuale isometrica la lasciamo per il roaming sulla mappa" |
| `F` | kept for a module that takes things apart, still to be defined | "F verrà usato per il modulo che decostruisce , TBD" |
| `R` | repairs with materials while standing still | "B , stando fermi con R si usano macerie-ferro-altro per ripararsi" |
| `Tab` | shows the parts of the machine aimed at, or the links of the piece of level aimed at | "B", then "A e B dipende da cosa si sta mirando" |

**What the answers refer to:**

- **Looking round.** The question: "il tasto per guardarsi intorno, ora che il destro è la
  vista ravvicinata. A) Alt tenuto, come nella tua lista. B) C tenuto (consigliato: con Alt
  premuto, Tab fa cambiare finestra a Windows, e Tab è nella lista per l'analisi)." The owner
  chose neither. lena reads the middle button as held, as in both choices.
- **The isometric view is not one of a fight's views.** The owner leaves it for roaming the
  map, which nothing here describes yet.
- **`F`.** The question: "A) si raccoglie ancora passandoci sopra e in combattimento F non fa
  nulla (consigliato: per le casse di munizioni avevi scelto così). B) F raccoglie o smonta
  quello che hai vicino: è una regola nuova." The owner chose neither. The module is an idea
  to define, not one approved for building.
- **`R`.** The question: "A) nessun tasto ricarica: le munizioni restano una scorta limitata,
  come approvato (consigliato). B) qualcosa si ricarica o si rigenera con R: Nora disegna
  cosa." lena reads the answer as the repair in the field that is already approved
  (`docs/scrap-arena/chains-and-materials-design.md`), which now has its key;
  nora-game-designer confirms whether that rule covers all of it. The answer does not speak of
  ammunition; as the partner reads it, its limited supply stays as approved.
- **`Tab`.** The question: "A) mostra i pezzi del mezzo che hai nel mirino, ognuno col suo
  stato (consigliato: nel gioco esistono già). B) mostra i collegamenti del livello: cosa
  farebbe scattare cosa." The "B" came first, in lena's chat, and the longer answer after it,
  on Discord. lena reads the second as taking the place of the first.

**What changes:** the right button of issue #325, `V` of issue #327 and `C` of the ammunition
plan. As the partner reads the answers, what those keys did is not withdrawn, only moved to
another key, and these are the keys of the game on Unreal, since Godot is frozen. The rest
of the owner's list of keys stays preliminary, and nothing here is approved for building.

## 2027-01-01: the garage's starting values for the playtest

Issue #445. The owner was asked elsewhere, and the answer was pasted into the producer's
chat at 19:54, as the producer relayed it: "Sì, tutte come base di playtest". The text of
the questions as the owner saw them is not available. The six choices below are as the
pasted answer spells them out; nora-game-designer had proposed them in the review of pull
request #430. **They are values to start the playtest from, not the final balance.**

1. **One extra place on each machine, empty at the start.** It answers how many places for
   extra weapons the base has, left open in "fixed places on the machine" below.
2. **A part fits by its category on any machine,** and a part that cannot be used becomes
   scrap.
3. **Buying back a part costs 12 scrap, and 36 for the turret or a single track.** As nora
   points out, the question on #430 meant the tank's turret: the vehicle's costs 12. The
   pasted answer does not say which.
4. **Who cannot pay gets a free minimum to start again, with no endless profit.** It
   follows nora's and iris's (balance) updated rule: only the missing parts are paid for.
5. **A game closed during a fight reopens at the start of that fight.** It completes the
   fourth of the Certification Lab's decisions above, that a game left halfway is saved and
   resumed.
6. **The unlock chosen when the garage opens is permanent, and Undo does not cover it.** It
   is an exception to "Undo in the garage covers every action of the visit", the third of
   the same decisions.

**No surcharge for the extra weapon, for now** (issue #439). The pasted answer left it
open. Iris asked: "A) nessun sovraccarico per ora, e il carro si giudica giocando (la
raccomando); B) sovraccarico di un quarto della spinta." The owner's answer, pasted into
iris's chat at 19:56, as iris relayed it on the issue: "A — Nessuna penalità extra per
ora". It is judged in play, and the balance is looked at again afterwards.

**Not decided:** the cabin and the frame's reinforcements, and the starting configuration.

## 2027-01-01: fixed places on the machine, and what is paid in the workshop

Issue #217; the plan is pull request #395 (`docs/scrap-arena/slots-plan.md`). The owner
answered ilan-gameplay-programmer on 2027-01-01, as ilan wrote on the issue, and the
partner on the last point. Ilan's questions, but the turret's, were asked on the
department's Discord.

- **Every part has a fixed place, and the base also has places for extra weapons.** The
  question (`e5ac54c1`): "Ilan: officina a posti fissi, la base che hai scelto. Oggi puoi
  montare due cannoni, o un'arma sul fianco; con i posti fissi non si potra' piu'. Scegli:
  A) va bene, e la liberta' torna piu' avanti con i rinforzi del telaio, che aprono altri
  posti (consigliato: si bilancia meglio, ma fino ad allora c'e' meno scelta); B) posti
  fissi solo per torretta, ruote e cingoli, mentre armi e corazze si montano dove vuoi,
  come oggi. Rispondi A o B." The owner answered: "A ma ci sono dei slot sulla base per
  armi extra". How many, and where, is for nora-game-designer to propose.
- **On the vehicle, a turret taken from a tank is scrap,** and it stays unlocked for when
  the player drives the tank. In ilan's chat the choices were: A) that; B) a second place
  on top of the vehicle's turret, with more armour and more weight. The owner answered:
  "A".
- **A starting part destroyed in a fight is bought back with scrap.** The question
  (`f4acf35a`): "Se in un combattimento ti distruggono un pezzo, come la torretta o il
  paraurti, il suo posto resta vuoto. Oggi si ricomprano solo le ruote. A) in officina
  puoi ricomprare con i rottami ogni pezzo di partenza, come le ruote (consigliato); B) la
  torretta torna gratis, gli altri posti restano vuoti finche' non trovi un pezzo." The
  owner answered: "A e ripararli con i rottami".
- **Repairing a battered part stays free.** Ilan asked what "ripararli" meant
  (`1c762f47`): "Oggi in officina i pezzi ammaccati, ma non distrutti, tornano interi
  gratis. Scegli: A) resta gratis, paghi solo i pezzi distrutti (consigliato: chi va male
  non resta indietro sempre di piu'); B) anche riparare i pezzi ammaccati costa rottami, e
  se non ne hai restano ammaccati." The owner answered: "A direi".
- **The frame comes back whole and free.** The question (`f41a64e2`): "Il telaio e' la
  parte fissa del mezzo: scocca e cabina, o scafo e cofano motore del carro. Se viene
  distrutto in un combattimento: A) torna intero e gratis in officina (consigliato: tutti
  gli altri posti stanno attaccati li'); B) si ricompra con i rottami, come gli altri
  pezzi, e se non ne hai abbastanza continui con il mezzo rotto." The owner answered: "A
  per la parte del mezzo base".
- **The machine is changed only between fights.** In the partner's chat, 2027-01-01, the
  partner asked: "Garage: il veicolo si modifica A) solo tra un combattimento e l'altro
  (consigliato) o B) anche durante?" The owner answered: "si A", one message for two
  questions: the "si" is for the merge of pull request #397, asked first, and the "A" is
  for this one. It is how the workshop works today, and it goes for the garage of the
  Lab's first stage (issue #373).
- **One press mounts a part, and Undo reverses it** (issue #384). In lena's chat,
  2027-01-01, as lena wrote on the issue, the choices were: A) that; B) whatever spends
  scrap asks for a second press. The owner answered: "A".
- **Undo goes back one action at a time, with no button that undoes everything** (issue
  #384). Lena asked on the department's Discord (`baefd695`): "Garage: Annulla torna
  indietro un'azione per volta, fino a come sei entrato. Vuoi anche un pulsante «Undo all»,
  che torna all'inizio con una sola pressione? A) no (consigliato: un tocco sbagliato costa
  una sola azione, e non c'è un ripeti); B) sì. A o B?" The owner answered, 2027-01-01, as
  lena wrote on the issue: "A ovviamente".
- **Two parts that are not mounted can be compared** (issue #384). Lena asked on the
  department's Discord (`ed632267`): "Officina: confrontare i moduli. A) sempre il pezzo
  che punti contro quello montato; B) in più puoi fissare un pezzo e confrontarne due che
  non sono montati (consigliato). Rispondi A o B." The owner answered, 2027-01-01, as lena
  wrote on the issue: "la B".
- **The frame's reinforcements also bring plates** (issue #378). Mira asked on the
  department's Discord (`ced7346c`): "Capito: strutture di rinforzo aggiunte al telaio
  pagando materiale, che creano forme nuove. Primo concept sul buggy (ha il telaio a
  vista): telaio nudo, poi tre aggiunte, cioè sbracci laterali, torre sopra, prolunga
  dietro, ognuna con i suoi moduli montati. Parto? Rispondi si o no." The owner answered,
  2027-01-01, as mira reported: "si, anche con l'aggiunta di placche di rinforzio alla
  struttura della nuova modifica". It is a yes to the concept.

Nothing is built while Godot's features are frozen (issue #399).

## 2027-01-01: the studio's original art keeps all its rights

Issue #433. The owner answered in ChatGPT, and the answer reached the producer's chat at
19:36 in a pasted text, as the producer relayed it: "Sì, tutte e tre", with this third
point: "Diritti riservati sulla sola arte originale dello studio, non MIT; mantenere
licenze di terze parti e non alterare diritti già concessi."

The text of the question put in ChatGPT is not available. The producer had asked in its
own chat: "licenza della nostra arte, A) tutti i diritti riservati (consigliato) o B)
MIT?"

- **The studio's original art is all rights reserved, not MIT.** Only that art.
- **The licences of other people's work stay as they are.**
- **Rights already granted are not changed.**

Nothing is changed in the licence files by this record. The other two points of the
answer are tasks the producer follows, not directions for the game.

## 2027-01-01: the trailer takes the photorealistic finish

**Stopped on 2027-01-02:** see "the trailer is stopped" above.

Issue #273. Astra asked on the department's Discord (`748d43a2`): "Trailer. Il preset
delle 12:54 chiede render fotorealistici; i fotogrammi 1, 2 e 3 che hai accettato hanno
invece un contorno disegnato. Vuoi il preset anche per il trailer? Se sì, rifaccio la
finitura di tutti i fotogrammi: via il contorno, materiali, riflessi e luce realistici.
Modelli e inquadrature restano quelli accettati. Se no, tengo lo stile di adesso." The
owner answered, as astra wrote on the issue: "si per favore".

## 2027-01-01: the game starts muted

The owner asked for it in the producer's chat on 2026-12-31, as the producer wrote
in issue #262: the game starts without sound, and the sound comes back only by a
deliberate action.

On 2027-01-01 the owner played pull request #266 (`c52ff44`, merged locally with
`concept/scrap-arena` at `9487c9f`). In the partner's chat the partner asked: "il
gioco partiva muto, e M e il pulsante funzionavano? Se sì, scrivi «muto ok,
unisci»". The owner answered: "muto ok, unisci".

- **The game starts muted,** and M or the button at the top right turns the sound
  on and off.
- **Not confirmed one by one:** that Enter and Space leave the sound alone, and
  that a click on the button in the workshop mounts no part. The partner had asked
  the owner to try them, and the answer does not name them.

The answer is about the mute, not about how the sounds are.

## 2027-01-01: the trial of the explosive shell

The owner played the shell's branch (pull request #254, at `7449c1b`) on
2027-01-01, with the player's tank, for a little over a minute. All the answers
below were given in the partner's chat on that day.

**The verdict.** The partner asked about the size of the hole and of the
explosion, enemy shells landing close, hurting yourself at close range, and the
sound. The owner answered: "allora sui nemici mi sembra ok, non capisco la forma
ma il numero di cubi che vedo che perde vanno bene. sono gli edifici che sembra
che non vengano danneggiati, un arma esplosiva su un muro di mattoni dovrebbe
essere molto efficace, su una lamiera meno, ma ap'rirebvbe un buco". The partner
asked what the shots at buildings had shown, with "B: si bucava, ma troppo poco"
among three choices. The owner answered: "B".

Then the partner asked three numbered questions, and the owner answered: "1B, 2
sì, 3 sì".

- **A shell opens a hole about 2.5 m wide in brick.** The question: "Mattoni:
  quanto deve essere largo il buco di un colpo?", with "A: circa 1,5 m, con 7
  cubi, come già previsto" and "B: circa 2,5 m". The partner had said what B
  costs: brick cover lasts less and buildings come down sooner. This replaces, for
  brick, the 7 cubes that the damage kinds plan expects from a shell.
- **Sheet metal becomes a material of its own on buildings.** The question:
  "Lamiera: la rendiamo un materiale a sé?", described as: "Un colpo ci aprirebbe
  un buco visibile, di circa 1 m, più piccolo che nei mattoni. Varrebbe per
  container, serbatoi, recinzioni e tetti di lamiera. Travi e colonne d'acciaio
  restano resistenti come ora."
- **The shell is merged as it is, and brick and sheet metal follow at once.** The
  question: "Uniamo la #254 così com'è e correggiamo mattoni e lamiera subito
  dopo?", "dopo il controllo di Quinn". The corrections are a pull request of
  their own, for the owner to try.

The partner told the owner that the widths are aims, that nora-game-designer finds
the values, and that the damage to vehicles does not change.

**Not judged yet,** for the next trial: hurting yourself at close range, the
sound, and whether enemy shells can be dodged and leave enough cover. The owner's
"non capisco la forma" is about the shape of the damage on the enemies; nothing
was decided from it.

The partner's remark, not a decision of the owner: the wall around the district
cannot be broken, and nothing in its look says so.

## 2027-01-01: the wider holes, and the medium calibre

The owner played pull request #345 (issue #337, at `6dc15cf`, merged locally with
`concept/scrap-arena` at `b0a0fe7`) for about two minutes, and said in the
partner's chat, 2027-01-01: "come base va bene, colpo di medio calibro". The
partner then listed the three points below and asked: "Confermi i tre punti?" The
owner answered: "si".

- **The holes are merged as they are,** with the containers that break more easily
  ("container più fragili compresi").
- **The tank's cannon is the reference for a medium calibre:** about 2.5 m in
  brick and 1 m in sheet metal. Small calibres will open smaller holes, and large
  ones larger.
- **No other calibre is added for now.** nora-game-designer uses this scale for the
  next weapons.

**Not judged yet:** hurting yourself at close range, and whether enemy shells can be
dodged and leave enough cover. The owner did not name them.

**Calibres, a rule of the fictional game** (issue #460). The source is a text pasted into the
producer's chat at 22:31, as the producer relayed it. The owner's own words are not available,
so nothing is quoted.

- The category of calibre depends on the equipment mounted on the vehicle.
- The kind of ammunition is a separate thing, and has to be compatible.
- A higher class carries fewer shots and each shot is stronger, to be balanced in the playtest.
- The effects on materials stay distinct, and abstract.

No number comes with it, and it starts no work. As the partner reads it, it goes with the medium
calibre above, and "no other calibre is added for now" still holds.

## 2027-01-01: the tank's sounds are made again

All in the partner's chat, 2027-01-01, after the owner had played with the sound
for about twenty minutes. The owner said: "l'audio non e' buono, non sembra di un
tank". Asked which sound, among the engine and tracks that are missing, the
cannon's shot, the shell's explosion and "tutto l'insieme" (D), the owner
answered: "D, sembra finto o esploso in ambiente chiuso".

The partner then proposed four points and asked: "Confermi i quattro punti?" The
owner answered: "si".

- **The shot is in the open:** dry and heavy, with a short tail that fades into
  the distance and does not pile up when firing without pause.
- **The explosion is of one weapon:** a few variants that sound like the same
  weapon, always immediate.
- **The engine and the tracks are added:** the engine idling and under load, the
  tracks following the speed, for the enemy tanks too.
- **The owner chooses in the game:** two or three versions, heard while driving
  and firing, not as files on their own.
- **New versions come from Freesound and Sonniss.** Later the same day, given to the
  partner directly and quoted by it from its own chat, which is not on GitHub. The partner
  asked: "Faccio preparare a Teo nuove versioni di sparo, esplosione e
  cingoli, con Freesound e Sonniss?" The owner answered: "Usare Freesound e Sonniss
  insieme. Non abbiamo problema di spazio, se non viene duplicato l'asset nel worktree del
  dipendente". The answer says nothing else. As the partner reads it, the downloads are
  kept once, outside everyone's worktree. **The partner's proposals, not the owner's
  words:** from Freesound only sounds under CC0; the new versions heard as files first; the
  final choice made in Unreal.

The shot and the explosion come first, the engine and the tracks straight after.
No spending: free recordings, sounds made by the studio and the libraries the
owner already has. For the tank's cannon and its shell this reopens the choice of
sounds the owner had made in teo-audio-vfx's chat.

**The first versions, heard one file at a time.** The owner judged them in the audio
review on the department's Discord, 2027-01-01, as written on issues #347 and #348, where
the questions are not quoted. Each answer covers one file only.

| Sound | Version A | Version B |
|---|---|---|
| The tank's shot | rejected: "non e' realistico" | rejected: "non e' realistico" |
| The shell's explosion | changes requested: "questo sembra il botto di un mortaio che parte" | rejected, no comment |
| Engine, idling | accepted | accepted |
| Engine, under load | accepted | accepted |
| Tracks | rejected | accepted |

Version C of the shot and the explosion was not part of the review and is not decided.
The choice by playing, the fourth point above, is still open for all of them.

**The second versions of the shot.** In the same kind of review, the same day, the owner
accepted the three clips of version A and the third clip of version B, as teo-audio-vfx
reported to the producer. It is a yes to those files, not to the sound in the game.

**The versions chosen for the tank.** In the partner's chat, late the same evening, the owner
pasted the choice made on teo-audio-vfx's listening page: "Sparo: B · Scoppio: E · Cingoli:
B". The page is not on GitHub. As the partner describes it, it offered versions A to F of the
shot and the blast, and B to F of the tracks, always with engine B under the tracks.

- **The shot is version B,** in its second version. As the partner reads it, all three takes
  are meant, since the page plays them in turn; only the third had been accepted before.
- **The blast is version E,** one of the new ones, made from the Sonniss bundle.
- **The tracks are version B's.** The owner had accepted that file in the audio review of the
  same day: the table of decisions in issue #348, comment 8277306784, and the row
  "Tracks" under "The first versions, heard one file at a time", above.

It is a choice made on files, on a page outside the game. As the partner reads the fourth
point above, hearing them while driving and firing, in Unreal, is still to come. Whether the
other accepted files are kept for something else was not asked.

**Sonniss's licence and AI** (issues #347 and #348). The licence forbids training AI with
its sounds. The owner answered teo, as teo relayed it through the producer: "e' sul
training della IA, noi non la usiamo cosi". So its sounds may be cut and mixed for the
game. As the partner reads it, they are not given to tools that generate sounds or learn
from them.

**More sources for the sounds.** The source is a text pasted into the producer's chat between
22:19 and 22:20, as the producer relayed it; nothing is quoted. The owner wants three effects by
qubodup on Freesound (168707, 187542 and 211617, given as CC0) and allows the download of
Sonniss's GDC 2026 bundle. With the bundle's licence, version 2 as relayed: used in the game,
never given to others as raw files, never used to train or improve a model, never given as input
to a generative one. Nothing had been downloaded at that point, and the partner has not checked
the licences. As the partner reads it, the sounds chosen for the tank, above, do not change.

## 2027-01-01: decisions given in the other chats

In the partner's chat, 2027-01-01, the partner asked: "posso registrare queste tre
decisioni, e d'ora in poi quelle che dai nelle altre chat, senza richiedertele?"
The owner answered: "si". The three are the combat HUD, the faction pictures and
the trial yards, below; the saw's answers follow from the second half.

- **Answers the owner gives in other chats are recorded here as relayed,** without
  asking the owner again: the question, the exact answer, the chat, the day and
  who relayed it. The partner goes back to the owner only when an answer is
  ambiguous or contradicts another.
- **The outcome of the reviews on Discord may be written on GitHub, as text only.** In the
  partner's chat, 2027-01-01, the partner asked: "Possiamo scrivere su GitHub l'esito delle
  tue review su Discord? A) Sì, solo il testo (consigliato): quale versione, accettata o
  no, e il tuo commento. Mai immagini, suoni o altri file. B) No: ve lo chiedete ogni
  volta." The owner answered: "A". An outcome is not QA, a merge or the publication of the
  file.

**A player's tank that can neither fire nor move** (issue #289), asked by the
producer on the department's Discord, question `e86be3a9`, 2027-01-01; the answer
as the producer relayed it:

- **It stays alive, and the match goes on.** The question: "Se al tuo carro si
  fermano il cannone ed entrambi i cingoli, resti vivo ma non puoi fare nulla.
  Scegli: A) la partita finisce li' con la sconfitta (consigliato); B) resta
  cosi': aspetti che i nemici ti finiscano o premi R." The owner answered: "Resti
  vivo, B."
- This is the player's side only. For enemies the earlier rule stays: one with no
  weapon that cannot move counts as defeated ("collapses, opening waves, enemies"
  below).

**The combat HUD** (issue #324, pull request #331), as lena relayed it from her chat:

- On 2026-12-31 lena asked: "Resta a parte solo la HUD di combattimento: la vuoi
  far costruire?" The owner answered: "si", then went on to the camera, recorded
  below.
- On 2027-01-01, after showing captures of the build, lena asked: "La HUD ti va
  bene così (sì o no)?" The owner answered: "per il momento si". So it is approved
  for now. The captures are from before the centred camera (#326).

**The pictures of the three factions** (issue #209, pull request #314), as
mira-artist relayed them from the artist's chat, 2026-12-31:

- **Fortress cities:** `faction-board-fortress-03`, picture 2. **Space:**
  `faction-board-space-03`, picture 1. With the three proposals side by side, mira
  asked: "fuori città 3, città fortezza 2, sci-fi 1 … Confermi queste tre?" (the
  cut is in the relay). The owner answered: "si mi piacciono".
- **Outside the cities:** `faction-board-raiders-04`, picture 5, with 2, 3 and 4
  kept. It replaces the picture 3 of that answer. After the picture was drawn
  again in cel shading, mira asked: "Rispetto all'immagine 3 che avevi scelto, qui
  il teschio è passato dal fianco allo scudo. Quale preferisci?" The owner
  answered, after a remark on an animation test: "Per quanto righuarda questo, mi
  piace il 5, teniamo anche 2,3,4".
- **What the owner asked between the rounds,** the same day. After the first, mira
  asked: "Faccio il secondo giro, o ti vanno già bene così?" The owner answered: "si
  esegui richieste piu' spinte. piu' armatura-tech-scudi , sono troppo simili.
  esagera senza trasformala completamente". After the second, mira asked: "Dimmi il
  numero che preferisci per ciascuna, o se vanno spinte ancora o trattenute." The
  owner answered: "Come stile per città fortezza andiamo su ghost in the
  shell-patlabor e altri anime di quel genere. mancano dei render sulla fazione
  scifi". On space, mira asked: "Io però rifarei il giro tenendo guscio curvo e
  scudi, con un abitacolo riconoscibile, un'arma grossa e una linea più cattiva. Lo
  faccio?" The owner answered: "prova a fare altre 6 versioni della fazione scifi".

**The three Proving City yards** (issue #218, pull request #264), as rex relayed
them from the designer's chat, 2026-12-31:

- **Playable now, not on paper.** Rex offered A, "graybox giocabili adesso", with
  today's pieces and rules, and B, "solo progetto su carta", and asked: "Approvi la
  A con questi tre incontri, così scrivo il documento di design, o vuoi cambiare
  qualcosa?" The three are the overpass, the old-town square and the depot tower.
  The owner answered: "A approvo".
- **The written design is approved.** Rex listed what had changed since and asked:
  "Approvi il documento così, o vuoi cambiare qualcosa?" The owner answered: "ok".
- **The yards are redrawn at once, without waiting for the owner's play.** Both
  answers above came before anything was built or measured. On 2027-01-01 rex asked
  on the department's Discord, question `fa7a63af`: "Piazzali di Proving City:
  nelle partite automatiche, sul cavalcavia e nel deposito sparare di fronte è il
  modo più rapido, nel deposito le tre soluzioni previste non reggono e la finestra
  della piazzetta non vince mai. Lo script mira in modo esatto e non schiva.
  Scegli: A) prima li provi tu, poi decidiamo cosa ridisegnare (consigliato); B) li
  ridisegno subito, senza aspettare la tua prova." The owner answered: "B", as rex
  relayed it.
- **Shooting head-on may stay the fastest way; only the ways to win that do not work
  are fixed, with no new rule.** Rex asked twice on the department's Discord on
  2027-01-01; the two answers given there are as rex relayed them, and are not on
  GitHub. First (`25a7703c`): "Piazzali, sparare di fronte: il core del carro è a 0,8
  m e il mio cannone a 3,25, così da davanti lo distruggo in 5 secondi, più in fretta
  che di lato. Scegli: A) corazza frontale più robusta al carro d'assedio, da chiedere
  al programmatore, vale per tutto il gioco (consigliato); B) solo disposizione: nel
  cavalcavia e nel deposito il carro resta fermo dietro muretti che coprono il core
  (da verificare)." The owner answered: "A". Rex tried it in simulation, it did not
  work, and rex asked again (`4bb40b9f`):
  "Seguito alla tua A: l'ho simulata e non risolve. Con la corazza più spessa il
  frontale resta rapido e aggirare non vince più. Con «di fronte il cannone fa un
  decimo» il frontale non vince, ma nemmeno crollo e aggiramento al cavalcavia, e
  nel deposito niente. Scegli: A) accetti che di fronte sia il modo più rapido e
  sistemo solo le soluzioni che non funzionano, senza regole nuove (consigliato); B)
  resta l'obiettivo: ridisegno i piazzali attorno a una regola sul frontale, lavoro
  lungo e non garantito." The owner answered: "meglio B". Shortly after, in the
  partner's chat, where the partner had written that it agreed with rex's A and why,
  the owner wrote: "digli A". The partner reads the last answer as governing, over
  "meglio B" and over the tougher armour, so that the approved design's "No new game
  rule" stands. The partner told the owner so, and asked to be told if B was meant.

- **One enemy tank in the depot instead of two,** so that bringing the tower down and
  taking the guns off stay as ways to win. Rex asked on the department's Discord,
  2027-01-01 (`7c1e13cf`), then again in plainer words (`61d2d142`): "Nel livello del
  deposito combatti contro due carri nemici. Volevo che si potesse vincere anche facendo
  cadere la torre su di loro, o staccando i loro cannoni. Nelle mie prove automatiche non
  funziona: mentre lo fai, il secondo carro ti distrugge. Con un carro solo invece
  funziona. A = più avanti metto un solo carro nemico nel deposito B = restano due carri e
  rinunciamo a torre e cannoni (si vince attaccando di fronte o da un riparo) A o B?" The
  owner chose A, as rex wrote on the issue. It is not built; which of the two tanks stays
  is rex's advice there, not the owner's answer.

**When the gun cannot reach the aim** (issue #351), in the producer's chat, 2027-01-01, as
the issue records it. The owner, after trying the centred camera, had said: "l'arma non
segue verticalmente il mouse e che il mirino arriva in posti dove la mia arma non puo'
arrivare".

- **The crosshair changes and says so; the gun keeps its angles.** The choices, in the
  issue's words: A) the crosshair changes and warns that the gun does not reach; B) widen
  the gun's angles; C) stop the view where the gun stops. The owner answered: "A". The
  build of it, pull request #364, has not been tried by the owner.

**The model of the outside-the-cities vehicle** (issue #322, pull request #369), in
mira-artist's chat, 2027-01-01, as the pull request quotes it, cuts included:

- **The final look is approved, and the exhaust is shortened,** because the cannon's tail
  went through it. Mira asked: "1. Approvi l'aspetto finale? […] 2. Accorcio lo scarico,
  che la coda del cannone attraversa quando la torretta gira? […] 3. Faccio push e PR?"
  The owner answered: "1. si 2. si 3. si". The look shown still had the longer exhaust.

**The saw, and losing a limb** (issue #201, pull request #342), as
nora-game-designer relayed it from the designer's chat, 2026-12-31. Nora had
advised another option in all five:

- **The saw cuts limbs off, and cuts buildings well too.** Nora asked: "La sega
  circolare sul braccio del buggy col teschio: mira mi ha riferito che la vuoi
  «usata per tranciare arti dei mech». Confermi che è questo il suo scopo?" The
  owner chose "Arti e anche edifici", described as: "Trancia gli arti e taglia
  bene anche muri e colonne. Le lame oggi sono deboli su mattoni, cemento e
  acciaio: cambierebbe la tabella dei tipi di danno già approvata."
- **It has a key of its own.** "Come vuoi usare la sega mentre guidi il buggy?"
  The owner chose "Tasto suo". Which key is not the owner's answer: the space bar
  is nora's first value.
- **Shots can cut a limb off too.** "Solo le lame possono tranciare un arto con un
  taglio netto, o anche i colpi di mitragliatrice e cannone?" The owner chose
  "Anche i colpi".
- **Physics decides what losing a leg does.** "Un mech che perde una gamba sola,
  cosa fa?" The owner chose none of the options: "dipende, e' la fisica che lo
  determina. se ha 2 gambe, non sta in piedi".
- **A two-legged mech on the ground drags itself and shoots.** "Una volta a terra,
  cosa succede al mech?" The owner chose "Si trascina e spara", described as:
  "Come il primo, ma se ha ancora le braccia si trascina lentamente verso di te.
  Più bello da vedere, richiede animazioni nuove." "Il primo" still shoots from the
  ground, and is beaten when its core is destroyed or it has no weapons left.

That the saw is never resisted, so that the table of damage kinds stays as it is,
is nora's way to meet the first answer, not the owner's words.

**A machine that loses one side's tracks or wheels** (issue #365), asked by the
producer on the department's Discord, 2027-01-01; the answers as the producer
relayed them:

- **A tank without one track: that side drags, and the other one pushes.** Question
  `cd7080ae`:
  "Quando al carro si distrugge un solo cingolo, oggi va ancora dritto, a due terzi
  della velocita'. Scegli: A) rallenta e tira dal lato rotto, quindi si guida storto
  (consigliato); B) resta com'e', dritto e solo piu' lento." The owner answered: "Si
  comporta come se avesse un solo cingolo. quindi il lato senza cingolo fa
  resistenza e l'altro si muove".
- **The same for a vehicle without the wheels of one side.** Asked which other
  systems keep working once destroyed (`a9326c83`), the owner answered: "ruote. ho
  visto mezzi senza le ruote sul lato sx e cmq muoversi agilmente, solo piu'
  lentamente". The producer then asked (`dc1d62e4`): "Un mezzo senza le ruote di un
  lato deve comportarsi come il carro senza un cingolo: quel lato striscia, il mezzo
  tira da quella parte e si guida male. Confermi (si), o senza un lato intero non
  deve muoversi affatto (no)?" The owner answered: "si la fisica e meccanica
  centrano."
- That the track's rule holds for the enemy tanks too is the producer's reading:
  the question named only "il carro".

**An enemy tank whose shells a wreck stops** (issue #372), asked by the producer on
the department's Discord, question `1647937b`, 2027-01-01; the answer as the
producer relayed it:

- **The tank moves to find a line of fire, and the wreck stays cover for the
  player.** The question: "Un relitto in mezzo ferma i colpi di un carro nemico, che
  oggi continua a sparargli contro. Cosa deve fare il carro? A) spostarsi per
  trovare la linea di tiro, e il relitto resta un riparo per te (consigliato); B)
  sparare finche' distrugge il relitto." The owner answered: "A i bot non sono
  stupidi".

**Reinforcing a vehicle's frame with salvaged material** (issue #378), two answers on
the department's Discord, 2027-01-01:

- **The player spends material to add elements to the frame, which opens new
  geometries on it.** Mira-artist had asked (`e268a2b5`) about concept pictures:
  "cosa intendi per versioni con architettura modificata? A) lo stesso mezzo con i
  moduli disposti diversamente (due torrette, un braccio al posto del cannone, sei
  ruote). B) i singoli moduli ridisegnati con forme diverse. Rispondi A o B." The
  owner answered, as mira-artist relayed it: "i mezzi possono aggiungere strutture di
  rinforzo al mezzo. una macchina per esempio ha un telaio, il giocatore consumendo
  materiale aggiunge elementi alla struttura, permettendo nuove geometrie sul
  telaio-armatura."
- **For now the reinforcements are designed ones, and freedom for the player is
  wanted.** The producer asked (`ab1b902c`): "Rinforzi sul telaio: A) il giocatore
  sceglie fra rinforzi gia' disegnati, che aprono nuovi punti di montaggio
  (consigliato: si bilancia e si disegna bene); B) piazza elementi liberamente e crea
  geometrie sue (molto piu' lavoro)." The owner answered, as the producer relayed it:
  "si bilancia e si disegna bene per adesso, ma vorrei dare la libertà al giocatore".
  The producer and the partner read it as A now, designed so that it does not close
  the way to B.
- It changes the fixed base of `docs/scrap-arena/first-ten-minutes-design.md`
  ("Workshop"), as the partner reads it. How the two fit, what a reinforcement costs
  and what it does to weight and mobility are not decided: nora-game-designer's
  design in #378 proposes them, and nothing is built before the owner approves it.

**The board of the frame's growth is accepted for its look** (issue #378): version
`3209a743cda8` of the concept board, in the Discord review, 2027-01-01, with no comment, as
mira-artist wrote on the issue. It covers the look of that version only, not the rules or
how the reinforcements work.

**Three concept studies of 2026-12-26 are historical references** (issue #375). The
source is a report, not the owner's words: the coordinator session's text, pasted into
the producer's chat on 2027-01-01. Neither the question nor the exact answer is
available.

- **What the report says the owner approved**, with the owner's name left out:
  "approvato esplicitamente solo i tre concept mostrati (anteprime del 26/12). Sono
  riferimenti storici, non asset candidati alla produzione". The three are the
  `module-variants-realistic` studies of iena, portaferro and telaio-nove.
- **Its limits**, from the same report: the label is reversible, no file is deleted or
  moved, variants that were not shown are not covered, and C46 is not archived because
  it is still to be checked ("da verificare").

**The places are on Earth or on Mars, and not only desert** (issue #385), the owner's
answer on the department's Discord, 2027-01-01, as astra relayed it. Astra had asked
(`c7038343`): "Pacchetti gratuiti per gli ambienti: ne consiglio due. Junkyard (cumuli
di rottami, utilizzabile anche nel gioco) e Sandstorm FX (tempeste di sabbia, solo per
la prova in Unreal; gratis fino al 12 gennaio alle 15:59). Li puoi prendere solo tu,
dal tuo account Fab. Ti vanno bene questi due: sì o no? È la stessa domanda fatta in
chat." The owner answered: "non fermarti all'ambientazione desertica. siamo sul
pianeta terra o su marte, ci possono essere diverse ambientazioni".

- It is not a yes or a no to the two packs, as the partner reads it. Which places the
  game has is not decided.
- **The wider list of free packs is approved**, as astra relayed it the same day, from
  Discord too. The question (`34a82b50`): "Ho allargato la scelta oltre il deserto,
  sulla Terra e su Marte. Pacchetti gratuiti da prendere dal tuo account Fab: rottami
  (Junkyard), tempeste di sabbia (Sandstorm FX) e bosco (Forest Strip), questi ultimi
  due entro il 12 gennaio alle 15:59; poi conifere, pareti di canyon, rocce, ghiaccio
  e ponti di autostrada, senza fretta. Ti va bene questo elenco: sì o no? È la stessa
  domanda fatta in chat." The owner answered: "si certo". Only the owner can claim
  them, and the yes does not put any of them in the game.

**Drones with orders, the HUD's bar and its language** (issue #391), asked by lena
on the department's Discord, 2027-01-01; the answers as lena relayed them:

- **Drones also explore, follow and recover, and it could depend on the module.** The
  question (`0f86b945`): "HUD per le tre visuali: la bozza è pronta (3 wireframe e
  tabella). Prima domanda, sui droni. A) restano attacco, suicida e riparazione, già
  approvati (consigliato); B) in più gli ordini esplora, segui e recupera, che Nora
  disegnerebbe. A o B?" The owner answered: "b ma potrebbe dipendere dal modulo". The
  partner reads it as fitting what is approved with the design of weapons and drones,
  below: one programme for each drone module, chosen in the workshop and not changed
  during a fight. Giving orders during a fight would change that, and is not decided:
  nora-game-designer's design is to ask it.
- **The bar shows the mounted weapons and their state, and numbered slots with a key
  each, without overlap.** The question (`70660f95`): "HUD, seconda domanda: la barra
  in basso al centro. A) mostra le armi montate e il loro stato, senza tasti nuovi
  (consigliato); B) slot numerati con un tasto ciascuno, come nel mockup, che
  richiedono regole di gioco nuove. A o B?" The owner answered: "A e B, non
  sovrapposti". Lena reads it as two blocks side by side, with a module in one of them
  only. What the slots' keys do is not decided.
- **The text on screen is in English only, for now.** The question (`7afdf184`): "HUD,
  terza domanda: le scritte a schermo. A) in inglese, come il gioco oggi; B) in
  italiano, come nel mockup. A o B?" The owner answered: "inglese", and a direction of
  12:37 pasted into lena's chat adds: "Solo inglese per ora".

- **The driver's cabin is built as soon as features resume**, instead of being decided
  after the trial of the gunner's seat. In lena's chat, 2027-01-01, as lena relayed it
  on the issue, the choices were: A) the cabin is still decided after trying the
  gunner's seat (proposed); B) it is built, as soon as features resume. The owner
  answered: "B". It replaces the order chosen with the first person design (issue #327,
  below). With Godot's features frozen (issue #399), nothing is built now.

None of them approves the draft of the HUD (pull request #394), and nothing is built.

**The first wave stays as it is** (issue #145), asked by pip-playtester on the
department's Discord, question `875bb0b6`, 2027-01-01, as pip-playtester relayed it:
"Prima ondata: con mira perfetta basta tenere il fuoco sul centro del carro, senza
muoversi, per vincerla. A: va bene cosi. B: deve obbligare a schivare o a mirare al
nucleo." The owner answered: "va bene", read as A. Whether a new player understands
what to do is not verified; the playtest of #305 is for that.

**Two ideas may be prepared, 2027-01-01.** For both, the source is a text in the third
person, written in ChatGPT and pasted into the producer's chat. The owner's own words and
the questions are not available, so none are quoted.

- **THE CONVOY, a cinematic concept** (issue #448), is approved in general, as a concept to
  discuss. It is not a rule of the game, a feature or a go for production. A caravan of a
  fortress city crosses the Badlands with a precious load, the scavengers challenge it, and
  a Martian force turns the scene. The vehicles listed in the issue are confirmed for
  creative exploration only. The work is light and on paper.
- **Chain Reaction Lab, a small separate project** (issue #450), may start: puzzles of chain
  reactions between abstract nodes of an imaginary energy. It does not change the game or
  its own chains. As the issue has it, the work already assigned comes first, no engine
  window is opened for it, and merging the prototype is the owner's decision.
  The owner gave it on 2027-01-02: see the top of this file.

## 2026-12-31: demolition, progression between runs, and the explosive shell

The owner gave the first answers below on 2026-12-31 in kai's chat, and kai
relayed them to the partner; the quotes are as relayed. On the same day, in the
partner's chat, the partner listed them as four points and asked: "Confermi i
quattro punti, con il 2 aggiornato così?" The owner answered: "anticipiamo e
confermo" ("anticipiamo" answers the question on the shell, below).

- **Demolition is a bonus.** Kai asked whether bringing buildings down is the
  way to win or a bonus. The owner answered: "e' un bonus ma potrebbe essere
  anche un modo per vincere." A second way to win is a possibility, not a
  decision.
- **Something stays between runs.** The owner said: "la progressione fra le
  partite esiste, mi piace la struttura roguelike." Kai asked: "cosa deve
  restare da una partita all'altra? Io propongo solo i pezzi scoperti, senza
  bonus alle statistiche." The owner answered: "si, si sbloccano blocchi per la
  configurazione iniziale del mezzo". So blocks for the vehicle's starting
  configuration are unlocked, and there are no bonuses to statistics.
- **How a block is unlocked.** In the partner's chat, 2026-12-31, the partner
  proposed: "sblocchi un blocco quando lo recuperi intero da un nemico per la
  prima volta", and asked whether the owner liked it: "la passo a Nora solo con
  il tuo sì." The owner answered: "si mi piace". The next point changes the
  "intero": the block no longer has to be whole.
- **What an enemy's block gives depends on its state.** The owner gave this rule
  in lena's chat, 2026-12-31, as lena relayed it. Lena had asked whether a part
  recovered battered and then repaired stays locked. The owner answered: "no.
  funzionerà cosi. se non si distrugge o danneggia fino al farlo smettere di
  funzionare, si recupera. se non funziona ma non e' distrutto, solo si sblocca.
  altrimenti se distrutto, si recupera meta o meno dei materiali." The same day,
  in the partner's chat, the partner quoted those words, laid them out as the
  table below, and asked: "È giusta così, compreso il «sì» nella prima riga?"
  That "sì" was lena's and the partner's reading: a part that still works
  unlocks too. The owner answered: "si confermo".

  | The block's state | Recovered, to use at once | Unlocked for the next runs | Scrap |
  |---|---|---|---|
  | Still works, even battered | yes | yes | no |
  | No longer works, but not destroyed | no | yes | no |
  | Destroyed | no | no | half or less |

  This replaces the answer given earlier that day in the partner's chat, that
  only a whole block unlocks. The partner had asked: "Solo intero, sì o no?",
  and the owner had answered: "si, quindi neanche riparandolo?" The partner's
  reading that repairing a block later does not unlock it goes with it.
- **After a core kill, the blocks still attached and working leave scrap, and
  unlock.** *Changed the same day: only one of them unlocks, see "A core kill
  unlocks one block" below.* This is the exception to the first row of the table:
  they are not recovered to use at once. In the partner's chat, 2026-12-31, the partner asked:
  "Se uccidi un nemico colpendo il nucleo, che cosa ottieni dai pezzi ancora
  attaccati che funzionano?", with three choices: "1. Li recuperi e si
  sbloccano", "2. Solo rottami, nessuno sblocco" and "3. Rottami, ma si
  sbloccano (te lo consiglio)". The partner said that the answer would be the
  final one. The owner answered: "3". So a block has to come off before the core
  is destroyed to be used at once, as in P1 of
  `docs/scrap-arena/balance-matrix.md`, and the unlock is added to P1. For blocks
  that no longer work or are destroyed, the partner reads the table as unchanged.

  **"3" is the answer that holds among these,** with the later change to the
  unlock below. It came last, and it replaces three earlier answers of 2026-12-31
  that disagreed; nobody acts on those. Times are UTC:

  1. In lena's chat, relayed to the partner at 16:02: "dipende. se viene
     distrutto e il modulo era distrutto non lo recupera. altrimenti solo se era
     funzionante (non temporaneamente) lo recupera".
  2. Recorded within a minute of each other, in two chats; which was given first
     is not known, and "3" came after both:
     - in the partner's chat, at 16:05, to "se distruggi il nucleo vale sempre la
       tabella, e la regola approvata con Iris cade?": "si";
     - in the producer's chat, recorded on issue #255 at 16:05: "1", which there
       meant that such modules are left as scrap, and that to get parts whole the
       enemy has to be dismantled first. The unlock was not asked. In the
       partner's later question "1" meant the opposite, "Li recuperi e si
       sbloccano".
  3. In the partner's chat, at 16:09, with both answers in front of the owner:
     "3".
- **A core kill unlocks one block, chosen by the player.** In nora-game-designer's
  chat, 2026-12-31, as nora relayed it, nora asked: "Con le regole decise, uccidere
  il primo carro al nucleo sblocca quasi tutti i tipi di pezzo che esistono oggi:
  dopo, nelle partite seguenti resta poco da sbloccare. Che cosa limita gli
  sblocchi?" The owner chose "Uno scelto per nucleo (Recommended)" over "Nessun
  limite, com'è deciso" and "Solo i pezzi staccati". At the end of the wave the
  player picks one block to unlock among those left on the wreck; the blocks that
  came off before the core was destroyed all unlock. This replaces the unlock in
  the answer "3" above; the scrap stays as it was. The blocks to choose from
  include the incapacitated ones: nora's reading, which the partner put to the
  owner with the rest.
- **A lost run keeps its unlocks.** In the same chat, nora asked: "Se perdi la
  partita, i pezzi che hai sbloccato durante quella partita restano sbloccati per
  le successive?" The owner chose "Sì, restano (Recommended)" over "No, solo se
  vinci" and "Solo le ondate superate".
- **The first prey is the cannon with its turret.** In the same chat, nora asked:
  "«Prima preda»: nella prima ondata un solo carro insegna a staccare un pezzo
  prima di distruggere il nucleo. Quale pezzo deve essere la prima preda?" The
  owner chose "Cannone con torretta
  (Recommended)" over "Un pezzo nuovo, solo suo" and "La piastra frontale".
- **A mark on the neck and a short line teach it.** In the same chat, nora asked:
  "Come fa il giocatore a capire dove sparare per staccare la prima preda? Finora
  avevi scelto frasi brevi al momento giusto, non un tutorial guidato." The owner
  chose "Segno sul collo e frase (Recommended)" over "Solo la frase" and "Un
  relitto da guardare": on the tank aimed at, a second mark, different from the
  core's, on the neck of the turret, with the line "Rompi il collo: il cannone
  cade intero". Both go after the first prey.

  The owner confirmed these four in the partner's chat the same day. The partner
  listed them among six points, with the choice after a core kill worded as "a
  fine ondata scegli **un solo pezzo** da sbloccare tra quelli rimasti sul
  relitto, compresi quelli incapacitati. Quelli staccati prima si sbloccano
  tutti". The owner answered: "sì a tutti e sei".

  The whole design (issue #303, pull request #316) is approved. In
  nora-game-designer's chat the same day, as nora relayed it, the owner answered
  "si a entrambi" for this design and the one of weapons and drones. In the
  partner's chat, the partner asked: "Li hai approvati entrambi con «si a
  entrambi»?", then: "Confermi 1 e 2", this being the first. The owner answered:
  "s i".
- **The waves are a test, and may not be in the final game.** In
  nora-game-designer's chat, 2026-12-31, as nora relayed it, nora asked: "Si può
  ripetere la prima ondata per sbloccare i pezzi?" The owner chose A, "Sì, lo
  lasciamo così (consigliato)", over B, "No, la scelta del pezzo vale solo la
  prima volta che superi ogni ondata." Asked to confirm it in the partner's chat
  the same day, the owner answered: "al momento e' test, non sappiamo se il gioco
  avrà anche le ondate". The partner reads it so: in today's test the first wave
  can be repeated, with no added rule; that is not a rule of the final game, and
  whether the game has waves is not decided. What is tied to a wave above, such as
  picking a block when it ends, holds for the test and is looked at again if the
  waves go.
- **The level of damage decides a block's state, and an incapacitated block stops
  working.** In the partner's chat, 2026-12-31, the partner asked what "non
  temporaneamente" meant: "Se un pezzo è fermo solo per un momento (per esempio
  surriscaldato) quando lo stacchi, come lo consideriamo?" The owner answered:
  "funzionante. dipende sempre dal livello di danno. nuovo, danneggiato,
  incapacitato, distrutto mi pare erano". So a block stopped only for a moment
  counts as working.

  The game's four states are intact, working, damaged (works at half) and
  destroyed, with none for "incapacitato". The partner said so and asked: "Dove
  mettiamo l'incapacitato?", adding that it holds for the blocks of the player's
  vehicle too. The choices were "A. Lo aggiungiamo tra danneggiato e distrutto (te
  lo consiglio)" and "B. Prende il posto del danneggiato di oggi. Sotto il 60% il
  pezzo si ferma del tutto". The owner answered: "B".

  So the state the game calls damaged becomes incapacitated: the block no longer
  works, for the player and for enemies, but is not destroyed. The 60% is the
  usual share of cubes left (`working_threshold` in `module_type.gd`). The partner
  reads the owner's four names onto the game's states in order: intact is "nuovo",
  working is "danneggiato", damaged becomes "incapacitato", destroyed is
  "distrutto". The partner had warned that B is harder on the player, whose
  weapons and wheels stop much sooner.
- **The vehicles still need work.** The owner said: "dobbiamo ancora sistemare i
  mezzi, ora il carro non lancia un proiettile esplosivo per esempio."
- **The demolition trial session is postponed.** Kai had proposed one without
  code. The owner answered: "la sessione di prova possiamo rimandarla per il
  momento."
- **The arena's camera is centred, turns without moving the aim, and first person
  is one more way to play.** In lena's chat, 2026-12-31, as the producer relayed
  it, the owner said: "già che ci siamo la telecamera e' come sulla spalla,
  starebbe meglio centrale. e la possibilità di ruotare la telecamera senza
  spostare la mira attuale. e la possibilità da giocare in prima persona". The
  same day, in the partner's chat, the partner quoted those words, read them as a
  centred camera behind the vehicle, free to turn to look around without moving
  the aim, with the view from behind staying the main one, and asked: "Confermi 1
  e 2, con la prima persona come scelta in più, dopo la telecamera centrale?",
  the cameras being the second. The owner answered: "s i". So first person is
  built after the centred camera. The partner had warned that from inside the
  player sees much less of the vehicle changing and losing pieces, and that aim
  and indicators need more work. The camera's design is issue #325, first
  person's is #327; the spec still says third person until #327.
- **The first person design is approved, and the driver's cabin is decided after
  trying the gunner's seat** (issue #327, pull request #330). In the partner's
  chat, 2027-01-01, the partner summed the design up in four points (the V key,
  the gunner's seat built first, the driver's cabin built second, the warnings on
  the screen) and asked: "Approvi la prima persona?", with "A: sì, e la cabina si
  decide dopo aver provato il posto del cannoniere", "B: sì, tutto com'è, cabina
  compresa" and "C: no, cambierei qualcosa". The owner answered: "A", which the
  partner had advised, since the cabin needs a model of its inside and shows less.
  So the gunner's seat is built, after the centred camera, and the cabin is not
  built until the owner has tried it and decided.
  *Changed on 2027-01-01: the cabin is built as soon as features resume. See "Drones
  with orders, the HUD's bar and its language" above.*
- **The tank's explosive shell is brought forward.** The partner asked: "Il
  proiettile esplosivo del carro resta al suo posto nella coda, come ti
  consiglio, o lo anticipiamo?" The owner answered: "anticipiamo". The partner
  had advised against it: the shell uses the chains' blast, so building it first
  could mean a temporary explosion, made again later. This changes "The code
  order" below for the shell only; the rest of the ammunition stays at step 4.
- **The shell is the next thing to build.** In the partner's chat, 2026-12-31,
  the partner listed the choices still to come, the first being: "Dove mettere
  il proiettile esplosivo nell'ordine del codice: te lo propone Nora (#235)."
  The owner answered: "1 prossima cosa, aggiungere il colpo esplosivo al carro."
- **Every shot of the tank's cannon is explosive, the enemies' cannon included.**
  In the partner's chat, 2026-12-31, the partner asked whether, until there is
  ammunition, "A. Tutti i colpi del tuo carro sono esplosivi" or "B. Un tasto
  cambia tra colpo normale ed esplosivo". The owner answered in the producer's
  chat the same day, as the producer relayed it: "sempre esplosivo". Back in the
  partner's chat, the partner asked: "Confermi che, finché non ci sono le
  munizioni, tutti i colpi del tuo carro sono esplosivi, e quelli dei carri
  nemici no?" The owner answered: "anche i nemici fanno colpi esplosivi". The
  partner had suggested the player's tank only.
- **The weapon decides, not who carries it.** In the partner's chat, 2026-12-31,
  the partner said that it read this as the tank's cannon only, and added: "Se
  invece volevi esplosive tutte le armi dei nemici, dimmelo e la cambio." The
  owner answered: "dipende dall'arma. giocatore e nemici possono usare le stesse
  armi". So the tank's cannon fires explosive shots whoever uses it, and the
  other weapons stay as they are.

The next three were given in other chats on 2026-12-31, and confirmed the same
day in the partner's chat, in two answers. The partner first asked: "confermi la
forma delle esplosioni con il cannone tondo, l'energia come quarto tipo di danno
e i droni dopo le munizioni?" The owner answered: "si confermo per un tipo di
proiettile", which names the first only. So the partner asked again for the other
two, as points of a list of six: "**Energia:** è il quarto tipo di danno, forte
contro droni ed elettronica, debole contro le corazze pesanti" and "**Droni e
difese:** sono una tappa a sé dopo le munizioni, quindi la città arriva più
tardi". The owner answered: "sì a tutti e sei".

- **Explosive shots have different shapes, by type of projectile.** In
  nora-game-designer's chat, as nora relayed it, the owner said without being
  asked: "il danno esplosivo fa danno con una certa impronta 3d, alcuni colpi
  sono piu' profondi e circoscritti, altri hanno aree ampie ma colpiscono poco in
  profondità." Nora then asked: "Quale impronta ha il colpo del cannone del
  carro?", with "Tonda (Recommended)", "Stretta e profonda" and "Larga e poco
  profonda". The owner chose "Tonda (Recommended)". The partner reads the shape as
  belonging to the projectile, not to the weapon: the round one is that of the
  shot the tank's cannon fires today.
- **Energy is a fourth kind of damage,** beside shots, blades and impacts: strong
  against drones and electronics, weak against heavy armour. In the producer's
  chat, as the producer relayed it, the producer asked: "Armi e droni: il
  riepilogo va bene, e apro l'issue per Nora?" The owner answered: "si a tutto".
  The summary said that energy goes into the damage kinds step.
- **Drones and their defences are a step of their own, after the ammunition.** The
  same summary, with the same answer, said: "I droni e le loro difese sono un
  passo a parte, dopo le munizioni, perché usano la scorta." The partner's
  advice, not a condition set by the owner: build the attack drones and the gun
  that shoots them down first, try them, then decide on the rest.

**The design is approved** (issue #258, pull request #299). In
nora-game-designer's chat, 2026-12-31, as nora relayed it, nora asked: "Approvi il
design di armi e droni (PR #299)? Restano i tre punti di prima, con i miei
consigli". The owner answered for this design and the first prey's together: "si a
entrambi". The same day, in the partner's chat, the partner listed the three
points and asked: "Li hai approvati entrambi con «si a entrambi»?", then:
"Confermi 1 e 2", this being the first. The owner answered: "s i". So these are
approved too, nora's advice:

- the wide and the deep shape arrive with the first weapon that uses each;
- each drone module has one programme, chosen in the workshop and not changed
  during a fight;
- the pulse cannon arrives with the drones.

**Not decided:** the genre; whether demolition can win a run; what else the
vehicles need; how much "half or less" of the scrap is; and how much scrap a working
block leaves after a core kill. The incapacitated state is decided but not built.

The partner's suggestion for the play test, not a condition set by the owner:
check how often the player is left without weapons or unable to move, and if it
is too often, change the threshold, which holds for both sides.

The partner's suggestion for the shell, not a condition set by the owner: build
only what the shell needs, taking the blast from the chains plan rather than
making a temporary one. Whoever plans it checks first that the blast can be
taken out on its own, and what it needs of the damage kinds.

The partner's suggestion for the play test, not a condition set by the owner:
check with enemies' explosive shots how long a new player survives the first
wave, and how much of the cover is left (issue #145). If it is too hard, change
the wave or the weapon for both sides, not the enemies' copy of the weapon.

Issue #234 brings progression between runs into the spec
(`projects/scrap-arena/README.md`). Issue #235 brings the shell's place into the
plans.

## 2026-12-31: three enemy factions; no bullet hell for now

Decided by the owner in the partner's chat, 2026-12-31. The owner opened the
subject: "Ci sono tre fazioni, ci sono quelli che stanno fuori della città, che
sono quelli più stili del Mad Max. Ci sono quelli nelle citta' fortezza, con
stile tecnologico, e c'e' una fazione che a base nello spazio e sono piu'
sci/fi."

- **Three factions.** Outside the cities, in the style of Mad Max; in the
  fortress cities, with a technological style; based in space, more sci-fi.
- **The factions are enemies and fight for control.** The partner asked: "Le
  fazioni sono tutte nemiche, o si può scegliere con chi stare?" The owner
  answered: "Le fazioni sono nemiche e combattono per il controllo e la
  supremazia."
- **The player has no faction.** The partner asked: "Chi è il giocatore?" The
  owner answered: "Non ha fazione, ma cosa fa magari dipende da dove va il
  videogioco come genere."
- **No bullet hell for now.** The partner asked: "Togliamo del tutto il bullet
  hell, o lo lasciamo a una sola fazione, per esempio lo spazio?" The owner
  answered: "Togliamo per il momento il bullet hell".

- **Three style boards, one per faction** (mira-artist). The partner proposed
  "una tavola per fazione, solo immagini: la stessa macchina nei tre stili" and
  asked: "facciamo preparare a Mira le tre tavole di stile delle fazioni?" The
  owner answered: "si". The boards are for the owner to choose from; no models
  and no game work follow from them yet.

The partner's suggestions for the boards, not conditions set by the owner:

| | Outside the cities | Fortress cities | Space |
| --- | --- | --- | --- |
| Character | raiders: chaotic, bold, live on salvage | order and control, defend what they have | cold and distant, come down and take |
| Shapes | asymmetric, spikes, pipes, bare engines | square, symmetric, plated | smooth, curved, floating parts |
| Colours | rust, sand, chipped paint | grey and blue, yellow markings, white lights | black and white, one violet or green light |
| Weapons | rams, blades, fire, explosives | cannons, missiles, front shields | lasers, energy, magnets |

- Shape and colour say the faction; the finish (L1 scrap, L2 clean industrial,
  L3 painted) keeps saying the module's level.
- Every faction is made of cubes and drawn in the wasteland cel shading.
  *The cel shading goes since 2027-01-01: see "the quality of the renders, and the
  cel shading goes" above.*

**Not decided:** the genre. The owner wrote: "Survival? Action? Non e' il
momento per decidere, anche se mi piace la struttura roguelike". Also open: each
faction's look, character and machines, and whether the overworld keeps its
isometric camera.

The spec (`projects/scrap-arena/README.md`) follows this decision since pull
request #227 (issue #210). This decision does not change the code order.

## 2026-12-31: collapses, opening waves, enemies, lost wheels and brick rubble

The owner gave these answers on 2026-12-30 and 2026-12-31 in other employees'
chats (issue #171). On 2026-12-31 the partner listed all six in the partner's
chat, asking: "Basta un "sì a tutto", o dimmi il numero da correggere." The
owner answered: "sì a tutto". The shorter answers quoted below are as the design
or the issue named relays them.

- **A falling part can break on landing** (nora-game-designer's chat,
  2026-12-30; `docs/scrap-arena/landing-damage-design.md`). Whether it breaks:
  "Dipende dal materiale e dalla caduta". All the glass of a part that lands
  hard breaks: "Si rompono tutti". The bounce goes: "Sì, toglilo". This settles
  "revisit D9" below.
- **Opening waves** (nora-game-designer's chat, 2026-12-31;
  `docs/scrap-arena/opening-waves-design.md`). One siege tank, then two, then
  the leader: "1, poi 2, poi il capo".
- **An enemy with no weapons rams the player** (nora-game-designer's chat,
  2026-12-31; `docs/scrap-arena/disarmed-enemy-design.md`): "Ti viene addosso".
  One that cannot move either counts as defeated.
- **The enemy's core is shown** (nora-game-designer's chat, 2026-12-31;
  `docs/scrap-arena/enemy-core-readout-design.md`). On the enemy the player aims
  at, a mark where the core is and a line with how much of it is left: "Segno e
  scritta".
- **A lost wheel is bought back with scrap**
  (`docs/scrap-arena/buy-back-wheels-design.md`), in the workshop: "Si ricompra
  coi rottami" (nora-game-designer's chat, 2026-12-31). With no wheels left and
  not enough scrap to pay, the workshop takes the scrap there is and gives one
  wheel: "Sì, tienila" (the producer's chat, 2026-12-31).
- **Brick rubble stays red**, not grey like concrete: "Restano rosse" (the
  producer's chat, 2026-12-30; issue #86).

The other numbers in those designs are the designer's, not the owner's
decisions: the price of 12 scrap for a wheel is one of them.

The partner's suggestions for the play test, not conditions set by the owner:

- whether a vehicle given back a single wheel, at 4 m/s, can still win the next
  wave;
- the frame time of a collapse, now that more parts break.

## 2026-12-30: revisit D9, so a falling part can break on landing

The owner tested a tall building that loses a lower wall section: the upper
floors fall as one rigid body, bounce and do not break, windows included. In
the partner's chat the owner wrote: "forse dovremmo rivedere la D9". D9 is in
`docs/scrap-arena/cube-structures-plan-1b.md`: a falling part takes no damage
from its own landing.

The partner proposed the revision as board post `20261230-vera-partner-4`,
with a draft for nora-game-designer to check, and asked: "Dimmi se vuoi
avviarla." The owner answered: "procediamo".

What is approved: **revisit D9**, through the design, by nora-game-designer.
The draft in the board post is a starting point, not the approved wording.
The rule's new text is nora's to write.
*Settled since: see "2026-12-31" above.*

The partner's suggestions, not conditions set by the owner:

- measure the frame time of a collapse before the new rule is approved, against
  the p95 under 16.7 ms of cube-structures-plan-1c's gate, and count the loose
  bodies in play, which that gate does not measure;
- treat the bounce as a separate question from D9.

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

## 2026-12-30: single player first; bonuses and chain multipliers

Decided by the owner in the partner's chat, 2026-12-30. The partner asked:
"1. La prima versione è in giocatore singolo con ondate di nemici in città, e
il multigiocatore viene dopo? Oppure lo vuoi già nella prima versione?" The
owner answered: "1. dopo".

The partner asked: "2. I bonus sono raccolte sparse per la città, o sono
ricompense delle catene?" The owner answered: "2. esistono entrambi, le catene
forniscono dei moltiplicatori. Ci sara' un punteggio, che aumentera' durante la
partita".

- **Single player first.** Multiplayer, with other participants, comes after.
  The spec already says so ("Single player first. Multiplayer is a later
  goal.").
- **Waves of enemies in the city** are the partner's wording, in the question
  above; the owner's answer settles only when multiplayer comes. The owner's own
  message the same day spoke of enemies "che ci attaccano in questa città".
- **Two kinds of bonus.** Pickups scattered through the city, and rewards from
  chains. A chain gives a multiplier.
- **A score rises during the match.** Its rules are not designed yet.

Not changed: the proving city design still says "No waves, run, workshop or win
and loss" (`docs/scrap-arena/proving-city-design.md`). The spec
(`projects/scrap-arena/README.md`) already has waves in its run and lists
multiplayer as out of scope for now. The owner has not asked to change either.
The design of the score, the waves and the pickups is still to be written; the
producer proposes who does it.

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
  *The cel shading goes since 2027-01-01: see "the quality of the renders, and the
  cel shading goes" above. The finishes by level are not touched by that answer.*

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
- **A module that still works survives a blast.** The design's first value
  makes a module torn off by an explosion or a fire salvage only with every
  cube standing. On 2026-12-30, in the partner's chat, the partner warned that
  chains, made of explosions, could then leave almost only metal. The owner
  asked "come possiamo risolvere il problema dei cubi?", and confirmed the
  partner's answer by repeating it: "Si risolve cambiando la soglia: con
  esplosioni e fuoco il modulo si salva se funziona ancora, non solo se è
  perfetto". In the game's states (`robot_module.gd`), the partner proposed
  intact and working as salvage, damaged and destroyed as metal.
  nora-game-designer brings the design to it (issue #84).
- **A battered module adds less to the bounty.** On 2026-12-30, in the partner's
  chat, the partner asked: "**Taglia dei moduli ammaccati:** in proporzione ai
  cubi rimasti, sì o no?" The owner answered: "si". An intact module adds its
  full value.
- **Still open:** the length of the banking window, the bounty numbers, and how
  many rubble cubes a piece leaves.
  `docs/scrap-arena/chains-and-materials-design.md` has first values for them,
  to be tuned.
- **Answered since:** the owner's other answers on rubble and the bounty are in
  that document, under "The owner's answers on rubble and the bounty".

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

*Changed on 2026-12-31: the cannon's high-explosive shell is built next. See
"demolition, progression between runs, and the explosive shell" above. In the same
section, energy joins step 2, the damage kinds, and drones with their defences
become a new step between 4, ammunition, and 5, speeds.*

The damage kinds come before the chains so the chains carry damage by kind
from the start rather than being rebuilt for it.

Still open, for nora-game-designer to design: what each material resists, the
ammunition types, and which weapons allow more than one. Where ammunition comes
from and how it is picked up was decided on 2026-12-30: see "Ammunition,
triangles and new vehicles" below. The per-weapon cut-time bands of plan 1b's
D11 were set against one damage number, so they are checked again per weapon
once the kinds exist.

### Audio and effects, 2026-12-30

In the partner's chat the owner wrote: "credo che abbiamo bisogno di qualcuno per
occuparsi di audio e vfx". The partner proposed one person for both (board post
`20261230-vera-partner-9`) and said that the hire "porta anche l'audio dentro il
gioco". The owner answered: "si assumiamolo".

- **One new employee for audio and effects.** The effects move from mira-artist,
  who keeps models, renders and materials. The producer prepares the role and
  the hire.
- **Audio comes into the game.** The spec's "Out of scope for now"
  (`projects/scrap-arena/README.md`) and `docs/scrap-arena/chains-plan.md`
  ("Audio stays out") still say otherwise and are to be updated.
- **First work, as proposed:** the exploding barrel, the collapse and the
  impact, each with its sound and its effect.

The code order does not change.

### Ammunition, triangles and new vehicles, 2026-12-30

The owner gave these answers in other employees' chats. The partner listed them
in the partner's chat on 2026-12-30, asking for "un "sì a tutto", o dimmi cosa
correggere", and the owner answered: "si a tutto". The words quoted below are as
the producer, or the issue named, relays them.

- **Ammunition** (nora-game-designer's chat). It comes from a free refill in the
  workshop, boxes from destroyed enemies and crates in the level ("Sì, tutte e
  tre"). Boxes and crates are collected by driving over them ("Passandoci
  sopra"). A match starts with a full stock of special rounds ("Scorta piena").
  The explosive round's hole stays about 1.5 m, to be judged at the play test
  ("1,5 m, poi lo provo").
- **Triangle budget of the bases** (the producer's chat). `TRIANGLE_BUDGET`
  is to go from 120,000 to 200,000, on trial: "200000 e vediamo , forse siamo
  stati conservativi". Not done yet: the constant is still 120,000 and is raised
  in the R07 revision (#57), for which it was asked.
- **New whole vehicles** (mira-artist's and the producer's chats; issues #76 to
  #83). The vehicles of the owner's reference sheet become 3D models ("vorrei
  che questi mezzi siano fatti come modelli 3d"), in addition to R03, T05, M04
  and R07 ("nuovi mezzi, in aggiunta"), as cube bases like them ("Basi a cubi
  come R03/T05/M04"). Row 4 of the sheet comes first, then row 3: the
  owner confirmed that direction to the producer ("Sì, confermo", quoted in the
  issues) and again to the partner, with the "si a tutto" above.
- **Mira's order of work**, proposed by the partner in the same list: first R07
  and the three machines, then one new vehicle as a trial, then the others.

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
