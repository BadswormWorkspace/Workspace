# Scrap Arena: 30-second concept trailer

Asked by the owner in the producer's chat on 2026-12-31. Coordination #271.

**This is a concept trailer, not gameplay.** It must not be presented as
gameplay or promise features the owner has not approved. The drones anticipate
the design of #258. Nothing is published, and nothing merged for it, without the
owner's approval.

## Who does what

| Issue | Owner | Work |
|---|---|---|
| #272 | astra | Visual direction, keyframe review, prompts |
| #273 | mira-artist | Keyframes and the six Wan clips |
| #274 | teo-audio-vfx | Original sound and the edit |
| #275 | quinn-qa | QA of the draft |

nora-game-designer and rex are asked only whether gameplay and settings stay
coherent with the game.

## References

The boards of the owner's art-bible package of 2026-12-31, approved as an
artistic direction, not as final models: the owner's words in astra's chat of
that day are quoted in a comment on #276. They are private: kept on the owner's
PC, never committed. The clips are original work: no franchise, film, vehicle,
symbol or soundtrack is copied.

| Board | Shots |
|---|---|
| `Scrap-Arena-02-Terre-di-Mezzo.png` | 1, 2 |
| `Scrap-Arena-03-Marziani.png` | 3, 4 |
| `Scrap-Arena-01-Citta-Fortezza.png` | 5, 6 |
| `Scrap-Arena-Tre-Locomozioni-v2.png`, `Scrap-Arena-Comparativa-Famiglie.jpg.png` | the vehicles in all shots |

### Look

The clips follow the approved boards, as the owner's request says. The game's
look stays the «wasteland» cel shading that the owner chose on 2026-12-26: see
"The look stays cel shaded" in the entry "2026-12-29: three machines with
modules" of `projects/scrap-arena/direction.md`. The boards are more detailed
illustrations, so how strongly the trailer is cel shaded is open for the owner.
«Every faction is made of cubes», in the same document, is the partner's
suggestion, not a condition set by the owner. The Martians and their outpost
come from the owner's art-bible brief and are not yet in `direction.md`:
concept, not canon. None of the three settings is a place in the game yet.

## Sequence

30.0 s, three settings of 10 s, six shots of 5 s. No gore and no people hit.

| Shot | Time | Setting | Action | Camera | Sound |
|---|---|---|---|---|---|
| 1 | 00–05 | Badlands: wild land, not necessarily desert | The Salvagers' buggy with the circular blade, raw recovered metal, drives in through ruins and dust. An ivory four-limbed biomimetic Martian machine on the horizon. | Low, moving | Engine, gravel, a distant mechanical step |
| 2 | 05–10 | Badlands | Buggy and Martian machine cross. The blade severs a limb: sparks and fragments. The limb, a module, lies on the ground in plain view; the machine loses balance; the buggy drives off. It shows modularity and salvage, and changes nothing about locomotion in combat. | Dynamic, readable at the moment of contact | A short silence, the cut, metal falling, engine away |
| 3 | 10–15 | Martian outpost on Earth | Wide shot: an ivory, insect-like base with energy towers, a ground bastion nearby. A Martian column advances; futuristic drones at work; luminous energy. No real technology or tactics. | Wide, slow advance | Energy hum, drones, a column's rhythm |
| 4 | 15–20 | Martian outpost | The bastion crumbles; a piece falls on a neighbouring structure, which gives way: a chain in several visible steps (a pillar is a weapon). Stylised debris and fire; machines and drones cross the scene. Not one generic explosion. | Follows the chain | One impact per step, each distinct |
| 5 | 20–25 | Fortress city | Futuristic buildings, signs, barriers, the garrison's squat modular industrial mechs in the city's palette. Rough Salvagers push in and are driven back; support drones as a concept anticipation. | Street level, moving | Ballistic fire, drones, barriers |
| 6 | 25–30 | Fortress city | The garrison comes out of the smoke: close-up of its modular attachments, a heroic silhouette; the outside forces fall back. In the last 1.5 s the SCRAP ARENA logo and the payoff. | Close-up, then hold | Silence, a single hit, the card |

End card, laid over in the edit, never generated inside a frame:

- **SCRAP ARENA**
- **DISTRUGGI. RECUPERA. RICOSTRUISCI.**
- A small «Concept trailer, not gameplay» line *(the producer's proposal, so
  that the clip cannot pass as gameplay; the owner may remove it)*.

No approved logo file was found in the repository: the card is set in type
until the owner approves a logo.

## Picture

| | Value | Basis |
|---|---|---|
| Delivery | 1280×720, 16:9, 24 fps, 720 frames | 30.0 s |
| Clip as generated | Wan 2.2 TI2V-5B, image to video, 1280×704, 121 frames | the model's template default |
| Clip in the edit | crop to 1252×704, scale to 1280×720, keep 120 frames | 5.000 s each |
| Continuity | each setting's two keyframes come from the same base; seed recorded per take | the night runner does not carry a clip's last frame to the next job |

## Jobs

In mira-artist's worktree, `jobs/night/trailer-s1` to `jobs/night/trailer-s6`,
one per shot, queued oldest first in shot order. Each folder holds the workflow,
the request and, once run, the receipt `job.json`. The workflow is
`studio/workflows/wan22-ti2v-5b-text-to-video.json` with a `LoadImage` node
linked to `start_image`.

The night queue runs from 02:00 to 07:00 only. Nothing is generated by day, no
model is installed or replaced, and no paid provider is used.

## Delivery

- The draft MP4 and a master without music, in the asset store under
  `workspace/2026-12-25_scrap-arena/trailer/` (`npm run assets -- add <path>`).
- Sound is original: engines, sparks, crushing, drones, dynamics and strategic
  silence. Music only if composed here; the master without music is kept either
  way.

## QA checklist

- [ ] 30.0 s, 720 frames, 1280×720, 24 fps, the same for every clip.
- [ ] The setting and the machines stay recognisable across the two shots of a setting.
- [ ] The severed limb reads as a module and stays on the ground.
- [ ] The chain collapse reads as several steps.
- [ ] Drones are visible in shots 3 and 5.
- [ ] No gore, no people hit, no recognisable franchise element, no text generated inside a frame.
- [ ] Audio: no clipping, the silences heard, the master without music present.
- [ ] The draft is presented as a concept.
