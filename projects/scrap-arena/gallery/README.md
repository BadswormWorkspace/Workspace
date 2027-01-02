# Asset gallery

A page in the Scrap Arena card, `workspace/2026-12-25_scrap-arena/gallery/index.html`,
that shows the images, videos, sounds and 3D models of the project with what the
owner has decided about them, and a page for each vehicle with the stages of its
design. A stage with no file is shown as missing.

## Building it

No model, sound or art file is on GitHub (#230), so each checkout builds its
own gallery. From the repository root, the first time and after an asset was
added, changed or removed:

```sh
npm run assets -- restore
node projects/scrap-arena/gallery/build.mjs
```

It needs only Node and Git. It lists the media Git tracks and those
`assets.manifest` names ([asset store](../../../docs/asset-store/README.md)),
writes `list.js` and copies into the card the files that live elsewhere,
because Workspace lets a page read its own card's folder only. Git ignores the
list and the copies: there is nothing to commit, and they take space in the
checkout only. A new asset is listed once it is recorded with
`npm run assets -- add <path>`, or with `git add` for a game capture. If a file
is not on this computer the script stops and names it. `--check` changes nothing
and fails if the list or a copy is out of date.

Until it is built, the page says so and gives the two commands.

The sounds whose files may not be published or given to others are never listed
nor copied: `audio/library/`, wherever it is, and `audio/tank/e/`. `PRIVATE` in
`build.mjs` names them, and a test fails when the manifest gets a sound from a
folder that is neither private nor known to be free.

What it says about each asset comes from [gallery.json](gallery.json):

- `rules`: the first one that matches a file gives its subject, its status, a
  note and the record of the decision. `approved`, `waiting` and `old` are the
  statuses. A file that no rule matches is listed as waiting for the owner, and
  the script names it.
  A rule with `skip` leaves its files out and says why: among them `art/studies`,
  but for the sheets the vehicles' pages show as sketches.
- `soundFrom`: where the sound of each video that has any comes from, file by
  file, with the note that shows it. A video with an audio track that is not
  named here is left out, and the script names it: the library sounds must not
  reach the page inside a capture. Name only a video none of them is heard in.
- `vehicles`: each vehicle's page, in order.
- `planned`: vehicles the owner has asked for and nobody has modelled.

When the owner decides about an asset, change its rule. Two names are found by
themselves: `<name>-before-<view>` and `<name>-after-<view>` images become one
asset side by side, and `captures/turntable-<vehicle id>.mp4` in the card is
the vehicle's turntable. A vehicle's sound needs a rule with its `vehicle`.

## The owner's reference images

They are third-party pictures and never go into Git. To see them in the gallery
on your computer, put a `references.json` next to them that names each
vehicle's file, `{ "<vehicle id>": "<file name>" }`, and run:

```sh
node projects/scrap-arena/gallery/build.mjs --references projects/scrap-arena/import
```

Git ignores that folder and `gallery/local/` in the card, where the copies go.

## Changing the page

The page and its 3D view are in `viewer/`. After a change, with the
repository's packages installed:

```sh
node projects/scrap-arena/gallery/publish_viewer.mjs
```

A vehicle is put together in the page as the game does it: from its layout and
the models of its modules, with the colours of its build script's `FINISHES`.

Tests: `node --test projects/scrap-arena/gallery/test/build.test.mjs`
