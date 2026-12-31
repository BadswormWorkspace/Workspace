# Concept trailer: sound and edit (#274)

The 30-second concept trailer of
[`docs/scrap-arena/trailer-30s-storyboard.md`](../../../docs/scrap-arena/trailer-30s-storyboard.md).
Concept only, not gameplay; nothing is published without the owner's approval.
Videos and sound stay out of Git, in the asset store under
`workspace/2026-12-25_scrap-arena/trailer/`.

## Make it

From the repository root, with Python (numpy, scipy, Pillow) and ffmpeg:

```
python projects/scrap-arena/trailer/build_sound.py workspace/2026-12-25_scrap-arena/trailer/sound
python projects/scrap-arena/trailer/assemble.py --clips <mira's worktree>/jobs/night --sound workspace/2026-12-25_scrap-arena/trailer/sound --out workspace/2026-12-25_scrap-arena/trailer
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
each. The end card is set over the last 1.5 s in Impact and Bahnschrift, fonts
of Windows, rendered into the video.

## Not checked

Nobody has listened to it: the script and ffmpeg check length, level, peaks and
that the silences are silent. How it sounds is for the owner.
