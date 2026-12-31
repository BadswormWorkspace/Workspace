# Asset store

Models, sounds and art are not kept on GitHub (#230). They live in a folder on
the PC, outside Git, and a script copies them into the same paths of a
checkout (#231). This file states no totals; the commands that count are given.

## Use

```
npm run assets -- restore      # after a pull, or in a new worktree
npm run assets -- add <path>   # a new or changed asset: keep it, and record it
npm run assets -- verify       # the store holds what this checkout needs
```

The store is `badsworm-assets` beside the main checkout, the same for every
worktree. `BADSWORM_ASSETS` names another folder. The script needs Node and
Git, no package.

## What is in it

- `files/<repository path>`: the latest content saved for each path.
- `versions/<hash>`: every content ever saved. Branches hold different
  contents of the same path, and each checkout gets its own.
- `assets.manifest`, in Git: the path, size and SHA-256 of each asset the
  checkout needs. It holds no asset content. A change to an asset is a change
  to this file.

`restore` never loses a local file. One whose content the store already holds
is replaced, and it says so. One the store does not hold is kept, reported, and
the command exits with 1; `restore --force` saves it first, then replaces it.

A manifest can come with any branch, so `restore` writes asset files only,
never under Git's own folder, and nothing at all when a link lies on one of the
paths.

`add` without a path records every asset of the checkout that the rules
remove. A folder given to `add` or `save` yields only those; a file named is
taken whatever its class. `--from <dir>` reads from another checkout. To drop an
asset from a checkout, delete its line from the manifest; the store keeps it.

## Removing assets from Git

Nothing is removed before #231 is merged. Then, for each area:

1. `npm run assets -- save --refs` keeps every content of every branch.
2. `npm run assets -- add` in the branch, then `npm run assets -- verify`.
3. `git rm --cached <paths>` removes them from Git; the files stay on disk
   there. Commit with `assets.manifest`.
4. Every other worktree that receives the commit has the files deleted from
   disk, and takes them back with `npm run assets -- restore`.

A branch not merged yet that carries assets is rebuilt without them: `add` the
files first, then rewrite the branch with the manifest in their place.

**Before removing art a Workspace card shows:** `npm run test:template`, which
the CI runs, fails on a card image or report link that is not in the checkout,
and GitHub has no store. The cards that show such files, or the check, change
in the same pull request.

**What the checks do without the assets.** The cards are unchanged, so they show
their pictures in a restored checkout. In one that was not restored, such as
CI's, `test:template` accepts a card image or report link that
`assets.manifest` lists, and `test:preview` leaves out the card steps that show
such a file and prints how many. Neither check therefore proves in CI that
those steps render; run `test:preview` in a restored checkout for that.

## Godot's `.import` files

They stay in Git. They hold the import settings and each resource's UID, and no
asset content. Tried with Godot 4.8 `--headless --import`: with the sources
missing, it reports errors and leaves every tracked `.import` file as it was;
after `restore`, the import has no error or warning and changes none of them.
An editor session with the sources missing has not been tried: restore before
opening a checkout.

## Ignore rules

The root `.gitignore` names what the rules remove, so a restored file is not
added again. It does not untrack anything. `scripts/asset-store/rules.mjs` is
the list of classes, and the tests check that the two agree.

## Inventory

`inventory.tsv` classes every asset file of `main`, the game's branch and every
branch merged in neither. Regenerate and count:

```
npm run assets -- inventory docs/asset-store/inventory.tsv
awk -F'\t' 'NR>1 { n[$1" "$2]++ } END { for (k in n) print n[k], k }' docs/asset-store/inventory.tsv
```

`versions` is how many different contents the branches have; `on` names the
base that has the path, or else the branches.

Outside the inventory, because Git does not track them, and saved by hand:

- `game/data/audio/library/`, from the audio specialist's worktree, recorded in
  the manifest.
- The faction boards of #209, the reference pictures in
  `projects/scrap-arena/import/` and the untracked silhouettes and sketches
  among the captures, from the artist's worktree, in the store only.

Not saved: night-shift outputs under `jobs/`, the audio candidates, and other
untracked drafts in the worktrees. They exist only there.

## For the owner

Classed `unclear` in the inventory, nothing done until decided:

| Files | Why it is not clear |
|---|---|
| `workspace/2026-09-15_*` (only on `main`) | The template's sample cards. The template check requires them when the samples are present. |
| `.agents/skills/img2threejs/assets`, and its copy under `.claude` | Images of a third-party skill. |
| `desktop/service/test/fixtures/cards` | Two pieces of art used by a program test. |
| `projects/scrap-arena/research/213-benchmark` | A research picture, not a capture of this game. |

Classed `remove` on this reading of the rule, to overturn if wrong: the model
renders kept among the captures, `m2-bases-*` with its fit-point overlays
included; the rendered sheets under `evidence/` (`variants*`, `rubble`); the
card's media, references, candidates and gallery copies (#190).

Classed `keep`: fonts, icons and program pictures; game captures and clips.

Still to decide:

- **Backup.** The store is the only copy outside Git's history, on one disk,
  and new assets will be in no history at all. An external disk or a second
  machine, copied after `add`, costs no new service.
- **The laptop.** It needs a copy of the store folder, over the network or a
  drive, then `restore`. Nothing does this by itself.
- **History.** Old versions stay downloadable from GitHub, as decided in #230.
