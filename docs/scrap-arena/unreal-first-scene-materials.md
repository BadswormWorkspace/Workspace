# Scrap Arena in Unreal: the two machines' materials, and an uncovered cube

**Proposed,** by mira-artist, 2027-01-02, for [#485](https://github.com/BadswormWorkspace/Workspace/issues/485).
It details the materials of the first scene
([#487](https://github.com/BadswormWorkspace/Workspace/pull/487)). Nothing was opened in Unreal, run or
rendered to write it; it starts nothing and changes no game file. A video game only.

## In short

- **Today's models, files untouched.** The materials are made in Unreal and given by the name in the file.
  On the enemy's tank the module decides too: its turret is red, the rest ochre.
- **First try: one colour, one roughness and one metal value for each name.** No images, no chips.
- **An uncovered cube shows dark broken iron,** the same on both machines. Pale fractures come second.

## The materials

Colours are sRGB, as in the [Art Bible](art-bible.md#colour). Metal and roughness come from its
[Surfaces](art-bible.md#surfaces), which are proposed values too. `cut` has no row there: its colour, metal
and roughness are the file's, read in the material `cut` of the model files (for example
`tank/turret_ring.glb`, in the asset store). Where the table takes a colour from the file, the file stores it as linear
values and the hex here is its sRGB form.

| Name in the file | Player's vehicle | Enemy's tank | Metal | Roughness |
|---|---|---|---|---|
| `paint` | `#a8abad` | `#cf9432`; on the turret `#a8402b` | no | .55 |
| `panel` | `#777a7c` | `#a8402b` | no | .55 |
| `steel` | `#4a4d50` | `#554f4b` | half | .46 |
| `accent` | `#c6c9ca` | `#7d8a86` | no | .55 |
| `marking` | `#8f9294` | none in its files | no | .60 |
| `lamp` | `#f2f4f5`, shining | none in its files | no | .10 |
| `track` | the file's `#2b2b2e` | the same | half | .50 |
| `rubber` | the file's `#171717` | the same | no | .82 |
| `glass` | the file's `#193845` | the same | no | .08 |
| `cut` | `#29211c` | the same | .2 | .85 |

- **The heavy cannon keeps the enemy's colours on the player's vehicle,** ochre with red sleeves: "a
  recovered module keeps the colours of its faction" ([Art Bible](art-bible.md#the-players-greys),
  approved).
- **The tank has no `marking` and no `lamp`.** Nothing on it takes a chalk or a warm white, and the page
  of the scene says the same.
- **The enemy's colours are mira's proposal,** the Art Bible's Scavengers, not an approved choice.
- **The lamp shines weakly.** The owner's render preset has no strong glow.

## An uncovered cube

The files already carry the inner faces, as `cut`: nothing has to be modelled. They are **flat sections**
of what the cube's side cuts through, not a torn edge. So the broken look comes from the material, and the
torn shapes come from the pieces that fly off.

1. **First try:** flat dark iron, `#29211c`, as the file says. It is enough to judge whether a hole reads.
2. **Then, if it looks painted on:** pale fractures of bare metal, `#8f9294`, roughness .45, metal half.
   Irregular patches with a hard edge, at least 5 cm, on a quarter of the face at most.

**One material for every faction** (Art Bible: the cut face is common to all). No glow and no hot metal.
Rust, frame and primer by faction, which the Art Bible's [Damage](art-bible.md#damage) proposes, are left
for later.

By the clean colours alone, before any light, the contrast of `cut` against what is round the hole:

| Round the hole | Player's greys | Enemy's colours |
|---|---|---|
| `paint` | 6.8 to 1 | 6.0 to 1 |
| `panel` | 3.7 to 1 | 2.6 to 1 |
| `steel` | 1.9 to 1 | 2.0 to 1 |

Against `track` and `rubber` it is about 1.1 to 1: **a hole in a wheel or a track does not read by colour.**

**The turret ring is where it matters and reads worst:** leaving the `cut` faces aside, almost all of the
surface of its pieces in the file is `steel`, and it is what the player shoots at. Judge the ring first. If the hole does not read there, the
pale fractures of step 2 go in from the start.

## Without texture coordinates

The files have positions and normals only.

- **No painted wear and no edge chips** in this scene.
- **If gloss or dust varies,** compute it from the place in the machine. From the place in the piece it would
  repeat from cube to cube, since each piece is drawn round its own centre; from the place in the world it
  would slide as the vehicle drives. The cube's place is in the piece's name. This was never tried:
  dante and silas judge it.

## The restyle the owner chose

After the page of the scene, on 2027-01-01 in mira's chat, the owner chose variant A of the
[restyle review](certified-machines-restyle.md), for both machines. **This scene does not show
it.** On the vehicle A gives darker greys to parts such as the hood and the rear box, and in the files those
share `paint` with the rest and are cut by cube. The tank here wears the enemy's colours. Applying A means
building the models again, which ends their passports.

The owner's words, relayed by mira-artist (the chat is not in the repository). On 2027-01-01 at 23:19
(UTC+1) they answered «1.A 2.si 3.A» to these three questions, asked at 23:17:

1. «#461: per veicolo e carro scegli A o B? Astra e io consigliamo A.»
2. «#77: la sagoma ti va bene, così la taglio in cubi? Sì o no.»
3. «#77, colori: A (ocra e rosso degli Scavenger) o B (giallo e blu, come nella issue)? Io andrei su A.»

## Seen since, in dante's try

The heavy cannon and a wheel came into Unreal on 2027-01-02 with their materials' names
([#492](https://github.com/BadswormWorkspace/Workspace/pull/492), not merged), so colours can be given by
name. In that step only the cannon was seen in the game: where a cube came off, the dark `cut` face shows
inside the barrel. The result posted on #492 also says the scene is very bright and the lighter paints
look almost white. Light and materials were not part of that step, but **the player's light grey is to be judged in the
scene's light,** not from its value.

Later on 2027-01-02 both machines were seen whole in the game, in dante's try of
[#496](https://github.com/BadswormWorkspace/Workspace/pull/496) (not merged; the captures are not in the
repository):
where cubes are gone, the inside reads dark and empty, the turret ring included.

## When it is right

- From the player's camera the vehicle, the tank and a recovered part are told apart, as the page of the
  scene asks.
- A person can point at where the tank lost a cube, the turret and its ring included.

## Not known

- How any of these colours look in Unreal's light. In the estimate of the Art Bible the player's grey comes
  close to ochre in realistic light.
- Whether 5 cm fractures flicker at the scene's camera distance.
