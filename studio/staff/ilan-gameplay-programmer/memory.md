# Memory: ilan-gameplay-programmer

- 2026-12-29, #8: I opened PR #16 and did not tell QA, so the owner had to ask "hai comunicato a quinn?". Next time, in the same step as the PR, send quinn-qa (and otto-producer for the QA order) a message with the PR link, the branch and base, the commands to see the change, where the evidence is, and what to look at closely.
- 2026-12-29, #8: a Windows profile path (`C:\Users\...`) got into two docs in a public repo and was only caught after the merge, which needed clean-up issue #18. Next time, before every push, run `git grep -n -E "Utente|AppData" -- docs projects` and use placeholders such as `<godot-4.8-console-exe>`.
- 2026-12-29, #8: a fix to the render or ground path makes earlier gate numbers stale. After such a fix, re-run every gate run before quoting numbers, and check captures by eye, because the T-junction seams were visible only in the captures.
- 2026-12-29, #8: `art/kit/build_kit.py --only` rebuilds the GLBs but does not save `kit.blend`; save it through a separate Blender run when the source changes.
