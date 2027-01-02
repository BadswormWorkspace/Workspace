# Scrap Arena: where the assets come from, their licence and their backup

Issue [#433](https://github.com/BadswormWorkspace/Workspace/issues/433), 2027-01-01, by mira-artist. Reading only: no asset was
added to the repository, downloaded, rendered or changed. Not legal advice. The
rights on the studio's art were updated on 2027-01-02.

It covers `assets.manifest` on `concept/scrap-arena`, the asset files still in
Git ([inventory](../asset-store/inventory.tsv)), and what is in neither. The
machines of the garage storyboard are in
[garage-art-inventory.md](garage-art-inventory.md).

- **Licence "none recorded"** means that no file of the repository states one for
  these assets. It does not mean that their use is forbidden, or that it is free.
- **The root `LICENSE`** is MIT, and `THIRD_PARTY_NOTICES.md` applies it to "the
  application and original workflow documentation". It does not name the game's
  models, pictures or sounds.
- **"All rights reserved"** is the line that
  [PR #467](https://github.com/BadswormWorkspace/Workspace/pull/467) added to
  `THIRD_PARTY_NOTICES.md`: Scrap Arena's original art (models, renders, concept
  pictures and game captures under `projects/scrap-arena/` and
  `workspace/2026-12-25_scrap-arena/`, files kept outside Git included) is not
  covered by the MIT license. Third-party material there keeps its own licence.
- **Backup** is the external disk copy of the asset store. Checked on 2027-01-01:
  each file of the manifest was read from that disk and its SHA-256 compared,
  with none missing or different; each file of the store is there with the same
  size. The copy is made by hand, so what is added later needs a new copy.

## Assets listed in `assets.manifest`

Every line of the manifest falls in one row. Paths without a first folder are
under `projects/scrap-arena/`; `card/` is `workspace/2026-12-25_scrap-arena/`.

| Assets | Origin | Licence recorded | Backup |
| --- | --- | --- | --- |
| Model sources, `art/<machine>/*.blend` and `art/kit/` | Built in Blender by our `build_*.py` beside each, in Git. The art scripts load no outside picture | All rights reserved | Yes |
| Game models, `game/data/models/` | Exported from those sources | All rights reserved | Yes |
| Catalog blockouts: `.blend`, `.glb` under `art/studies/module-catalog/*/`, `card/carriage-bench/`, `card/suspension-bench/`, `card/media/module-review/` | Built by our scripts in the catalog folders | All rights reserved | Yes |
| Pictures of the blockouts, same folders | Rendered from them | All rights reserved | Yes |
| `evidence/variants*/`, `evidence/rubble/` | Rendered by our scripts from the models | All rights reserved | Yes |
| `card/captures/` listed in the manifest | Blender renders of the models and studies | All rights reserved | Yes |
| `art/studies/vehicle-loadouts/v01-v06-*.png`, `card/media/vehicle-loadouts/` | Generated with the built-in ImageGen; prompts in Git beside them | None recorded: not established (below) | Yes |
| `art/studies/vehicle-loadouts/evidence/` | Screenshots of the review page | None recorded: not established (below) | Yes |
| Other concept sheets: `art/studies/*.png`, `chassis-candidates/`, `module-catalog/*.png` and `review/`, `card/media/module-review/combinations*`, `corrections*` | Generated pictures. **Generator not recorded** | None recorded: not established (below) | Yes |
| `card/references/` (look and style) | Made for the look of the game. **Origin not recorded** | None recorded: not established (below) | Yes |
| `evidence/faction-boards/` | Local ComfyUI, `flux1-schnell-fp8` (`evidence/faction-style-boards.md`) | Model named; none recorded: not established (below) | Yes |
| `game/data/audio/impact/`, `library/fuse_1` to `fuse_3` | Synthesised by our scripts | The repository's own (`audio/README.md`) | Yes |
| `game/data/audio/cannon/` | Cut from videos of U.S. service members (DVIDS, Wikimedia Commons), low end synthesised on some takes | Public domain, recorded with the links (`audio/README.md`) | Yes |
| The other `game/data/audio/library/` | Cut from commercial sound packs the owner has (`audio/library_sounds.json`) | **Partial:** use in a game on the owner's statement; **publishing the files is not allowed**. Terms of the owner's copies not seen; for some packs none found | Yes |
| `card/trailer/fonts/Anton-Regular.ttf` | The Anton Project Authors | SIL OFL 1.1 (`projects/scrap-arena/trailer/Anton-OFL.txt`) | Yes |
| `workspace/2026-12-25_ninjutsu-game-ee349b0e/candidates/*.svg` | Symbol drawings of that card. **Tool not recorded** | None recorded | Yes |

**"Not established"**: the notices reserve the studio's original art in the two
folders, concept pictures included. For these rows this page cannot say that
the pictures are covered by it: the generator or the origin is not recorded, or
the terms of the generator or of its model are not in the repository and were
not read.

Two model sheets say what they started from: the skull buggy and the fang truck
from a generated sketch of a night job whose folder is not in the repository
(`evidence/skull-buggy-model.md`, `evidence/fang-truck-model.md`); the manta from
the space faction board. The M31 design names an illustration that inspired it,
neither copied nor committed ([mech-m31-design.md](mech-m31-design.md)).

## Assets not listed in this manifest

| Assets | Origin | Licence recorded | Backup |
| --- | --- | --- | --- |
| Fonts of the Workspace program, `public/fonts/` | Inter and Fraunces | SIL OFL, beside them | Git |
| Program images and icons, `docs/assets/`, `docs/images/`, `public/assets/`, `src-tauri/icons/` | The Workspace program and its template | Root `LICENSE`; the notices add terms for the creator's photograph | Git |
| Game captures still in Git | Screenshots of our game | All rights reserved | Git |
| Classed `unclear` in the [asset store notes](../asset-store/README.md): template sample cards, images of the `img2threejs` skill, test fixtures, one research picture | Template, third party, template, research | `img2threejs` Apache-2.0 and the fixtures in the notices; none for the rest. The skill's images include sponsor logos | Git |
| `projects/scrap-arena/import/` | **Other people's pictures**, kept as references, never committed | **Unknown** | Yes, in the store |
| Silhouettes and sketches of the buggy among the captures | Drafts of the artist. **Tool not recorded** | None recorded: not established (below) | Yes, in the store |
| Assets of branches not merged (raider models, tank audio and its source) | Their pull requests | See each | Yes, in the store |
| The ignored `jobs/` folders of astra, mira-artist, silas and teo-audio-vfx, among them astra's trailer models and the buggy accepted for the trailer | Local work | None recorded | **Yes, as of 2027-01-01:** copied once to the external disk, and every file's SHA-256 compared after the copy |
| teo-audio-vfx's audio `candidates/` | Audio auditions | See `audio/README.md` | **No** |

The `jobs/` folders were copied whole: their files are not listed here, and their
origin and licence were not looked at one by one. What is made in them after that
day has no copy until another one is made.

## Gaps, by weight

1. **Library sounds.** They rest on the owner's statement. No proof of purchase
   and no terms of the owner's copies. They stay out of Git and, in a build, only
   inside the game's package (`audio/README.md`).
2. **Work outside the two folders of the notices** has no licence stated: the
   `jobs/` folder at the root of a member's worktree
   (`.claude/worktrees/<member>/jobs/`, ignored by Git) and the symbol drawings
   of the ninjutsu card
   (`workspace/2026-12-25_ninjutsu-game-ee349b0e/candidates/`, kept outside Git
   and listed in the manifest).
3. **Generated pictures** mostly do not say which generator made them, and none
   has its generator's terms read. Faction boards and loadout boards do name the
   tool.
4. **Third-party pictures** in the store and its backup: keep them as private
   references, out of Git, of builds and of anything published.
5. **Work that exists on one disk**: the audio candidates, other untracked drafts,
   and what is added to `jobs/` after the copy.

## The owner's decision on the studio's art, as reported

2027-01-01. The owner's answer reached the chats as a pasted text that quotes it;
it is recorded, marked as relayed, in `projects/scrap-arena/direction.md` by
[PR #442](https://github.com/BadswormWorkspace/Workspace/pull/442).

The studio's own original art keeps **all rights reserved**: it is not under MIT.
Third-party material keeps its own licence, and no right already granted is
changed; the sounds that `audio/README.md` records under the root `LICENSE` stay
so.

The line is in `THIRD_PARTY_NOTICES.md` since
[PR #467](https://github.com/BadswormWorkspace/Workspace/pull/467).
