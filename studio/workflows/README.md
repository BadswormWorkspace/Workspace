# Night-shift workflows

Tested ComfyUI workflows in API format, one per local model. To queue a job,
copy one into `jobs/night/<id>/workflow.json` of your worktree, change only the
inputs listed below, then write `request.json` as `studio/night-shift.md` shows.
Each workflow was accepted by ComfyUI's own check on this PC; a file whose
nodes you rewire is no longer a tested workflow.

| File | Model (`request.json` `model`) | Makes | Change |
| --- | --- | --- | --- |
| `flux-schnell-text-to-image.json` | `flux1-schnell` | one 1024×1024 PNG | node `2` `text` (the prompt), node `5` `seed`, node `4` `width`/`height`/`batch_size`, node `7` `filename_prefix` |
| `trellis2-image-to-3d.json` | `trellis2` | a textured GLB from one image | node `122` `image`, node `900` `filename_prefix`; seeds in nodes `3`, `18`, `23`, `12` |
| `wan22-ti2v-5b-text-to-video.json` | `wan2.2-ti2v-5b` | an MP4 at 24 fps | node `6` `text` (the prompt), node `7` the negative prompt, node `55` `width`/`height`/`length` (frames), node `3` `seed`, node `58` `filename_prefix` |

## Inputs and limits

- **FLUX.1 schnell** needs 4 steps and `cfg` 1; more steps do not help it. The
  first job of a night spends most of its time loading the model.
- **TRELLIS.2** reads its image from ComfyUI's input folder, which the night
  shift does not upload to. By day, copy the image into the `studio` folder of
  ComfyUI's input folder (on this PC `E:\ComfyUI_windows_portable\ComfyUI\input\studio\`)
  and set node `122` to `studio/<file>.png`. Use one object, whole, on a plain
  background; the workflow removes the background itself. Textures are baked at
  2048 px (the source template used 4096, too heavy for 12 GB). Built from the
  Comfy-Org template `3d_pixal3d_trellis2_image_to_model` with the TRELLIS.2
  branch chosen and the Pixal3D branch and previews removed.
- **Wan 2.2 TI2V-5B** makes text-to-video as given. For image-to-video, add a
  `LoadImage` node (image in ComfyUI's input folder, as for TRELLIS.2) and link
  it to node `55` `start_image`. The template default is 121 frames (5 s) at
  1280×704; start shorter (49 frames, 2 s) until a night run shows how long it
  takes on 12 GB. Built from the Comfy-Org template `video_wan2_2_5B_ti2v`.

Outputs are saved by ComfyUI under the `filename_prefix` and downloaded by the
night shift into the job's `assets/` folder.
