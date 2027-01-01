# Third-party notices

The application and original workflow documentation use the root MIT license.
Third-party components retain their own licenses.

- `img2threejs` is bundled under Apache-2.0. Its license and notices are retained
  in `.agents/skills/img2threejs`. Source: https://github.com/img2threejs/img2threejs.
- JavaScript and Rust dependencies are recorded in their lockfiles. Their
  respective license files remain in the packaged dependency distributions.
- Tenmark's hand tracker (`projects/tenmark/tracker/`) installs MediaPipe
  (Apache-2.0), OpenCV (`opencv-contrib-python`: OpenCV under Apache-2.0, with
  FFmpeg under LGPL-2.1 in the wheel), NumPy (BSD-3-Clause) and their pinned
  dependencies into a local virtual environment from `requirements.txt`. Its
  fetch script downloads the MediaPipe Hand Landmarker model (Apache-2.0). None
  of these files is committed. Licences read:
  `projects/tenmark/integration-brief.md`.
- Codex, Claude Code, Kimi, Blender, Higgsfield, fal.ai and the referenced MCP
  servers are separate products. This template does not grant access to their
  accounts, models or services. Provider names and logos identify integrations.
- The template's sample cards were removed from this Workspace. Two AI-generated
  concept images from its former Mr. Mak 64 sample remain as test fixtures in
  `desktop/service/test/fixtures/cards/`. The template's creator shared them as a
  learning example; they may be copied and adapted with the template. The sample
  made no exclusivity claim.
- The Mr. Mak photograph is supplied by the repository creator for this project.
  It may remain in forks and copies of the template.
- Scrap Arena's original art (models, renders, concept pictures and game
  captures under `projects/scrap-arena/` and `workspace/2026-12-25_scrap-arena/`,
  including files kept outside Git) is all rights reserved and is not covered by
  the MIT license. Third-party material there keeps its own license, the
  synthesised sounds stay as `projects/scrap-arena/audio/README.md` records
  them, and no right already granted is withdrawn.

This is an independent community project, not an official product of the
listed providers.
