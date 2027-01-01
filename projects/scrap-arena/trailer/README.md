# Concept trailer: sound and edit (#274)

The 30-second concept trailer of
[`docs/scrap-arena/trailer-30s-storyboard.md`](../../../docs/scrap-arena/trailer-30s-storyboard.md).
Concept only, not gameplay; nothing is published without the owner's approval.
Videos and sound stay out of Git, in the asset store under
`workspace/2026-12-25_scrap-arena/trailer/`.

## Make it

From the repository root, with Python (numpy, scipy, Pillow) and ffmpeg:

```
npm run assets -- restore
python projects/scrap-arena/trailer/build_sound.py workspace/2026-12-25_scrap-arena/trailer/sound
python projects/scrap-arena/trailer/assemble.py --clips <worktree that ran the video jobs>/jobs/night --sound workspace/2026-12-25_scrap-arena/trailer/sound --out workspace/2026-12-25_scrap-arena/trailer
```

The clips are read from `trailer-s1/assets/` to `trailer-s6/assets/` (#273).
While one is missing, its shot is a slate and the video is called `animatic`,
not `draft`.

## Sound

- All of it is computed by `build_sound.py` from sines and seeded noise, with
  the impact recipes of `audio/build_impacts.py`: no recording, library or
  third-party material, and no generation service.
- `CUES` in the script holds each effect with its second, gain and place left to
  right. The seconds follow the storyboard; they are moved onto the frames of
  the action once the clips exist.
- The music is a low note and a drum composed in the same script. It is in the
  `mix`, not in the `no-music` master.
- Silences: before the blade's cut in shot 2, and before the last hit in shot 6.

## Picture

The clips are cropped to 1252×704, scaled to 1280×720 and cut to 120 frames
each. The end card is set over the last 1.5 s, on the hit and without a fade:
cream `#e7d6b8` on the left, dark side of shot 6, with no box and no glow, as
`docs/scrap-arena/trailer-direction.md` (#279) asks.

## Typeface

| | |
|---|---|
| Face | Anton Regular, plain, heavy and condensed |
| Licence | SIL Open Font License 1.1 |
| Source | <https://github.com/google/fonts/tree/cee74d7ca45d66d5c1878c828645c862f2788d2d/ofl/anton> |
| Files | `workspace/2026-12-25_scrap-arena/trailer/fonts/Anton-Regular.ttf`, from the asset store (`assets.manifest` holds its SHA-256); the licence is [`Anton-OFL.txt`](Anton-OFL.txt) |

## Not checked

Nobody has listened to it: the script and ffmpeg check length, level, peaks and
that the silences are silent. How it sounds is for the owner.
