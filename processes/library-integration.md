# Library integration

Use this loop when a game needs a third-party library: physics, navigation,
animation, effects, noise, terrain or mesh processing. The agent writes the
integration code; the person decides the plan and accepts the result. Integrate
one subsystem at a time. Several libraries in one request make the context large
and the integration vague.

## 1. Check what the engine already provides

Engines include many of these systems. Read the current engine documentation
before adding a library for physics, navigation or animation. Replace a built-in
system only with a stated reason, such as a missing feature or a measured limit.

Choose the integration route from the engine and the library's own install guide:

| Engine | Common routes | Check first |
|---|---|---|
| Godot 4 | Addon in `addons/`; GDExtension for native code; engine module | A module requires compiling the engine. Confirm the Godot 4.x version the library was tested with. |
| Unity | Package; native plugin called from C# | Target platforms and CPU architectures of the native binaries. |
| Unreal | Plugin; third-party module in the project's source | Supported engine version and how the module is built. |
| Own engine | Source or static library linked through CMake or a Makefile | Compiler, language standard and build files actually shipped. |

When the engine is not chosen yet, record the candidate libraries and their
routes for each engine under consideration. Do not integrate anything until the
engine is chosen.

## 2. Pin and check the source

- Record the repository, release tag and exact commit. A shallow clone of the
  default branch is not reproducible.
- Read the `LICENSE` file itself. A repository page can show an unclassified
  license (`NOASSERTION`) for a standard license text. Note the SPDX identifier
  and any attribution duty before commercial use.
- Note the latest release and recent activity. A long silence is a risk to
  record, not an automatic rejection.
- Read the build files and any install or post-install scripts before running
  them. They execute on this computer.

## 3. Write the integration brief

Give the agent exactly the contract it needs. Keep the brief in the game's
project folder next to its evidence.

```markdown
## Integration brief: <library>
- Source: <repository> @ <release tag> (commit <sha>); license read in LICENSE: <SPDX>
- Engine route: <addon | GDExtension | module | native plugin | linked library>
- Contract: <path to header or API document> — paste the signatures used
- Build: <Makefile target | CMake>, compiler <version>, flags <...>
- Scope: one subsystem; the agent may edit only <integration folder>;
  library sources stay read-only in <third-party folder>
- Acceptance:
  Given <test asset or scene> on <machine and build configuration>
  When <call or action with parameters>
  Then <measurable result with tolerance>, exit code 0
- Failure case: <invalid input or missing file> produces <expected error>
- Evidence: <script> and its raw output, saved next to this brief
- Human check: <what to play or inspect> and the pass rule
```

Acceptance numbers need a machine and a scene. "Physics within 4 ms" cannot be
checked without both.

## 4. Plan, then integrate

1. Ask the agent for an integration plan first: where the library connects to
   the game, which files change and how the result will be measured.
2. Review the plan. Change scope here, before code exists.
3. The agent writes the integration behind a small adapter, so game code calls
   the adapter rather than the library. Updating or replacing the library then
   touches one place.
4. The agent builds and runs the acceptance script, then reports the raw output.

Keep the normal permission flow for building and running new code. Bypass is a
deliberate choice for a specific chat, not a default for unfamiliar build steps.
Keep credentials out of build scripts and logs.

## 5. Verify and record

- Run the acceptance check and the failure case. Save the commands and raw output.
  A summary without output is not evidence.
- Keep three things distinct: the agent's checks passed, the behavior works in
  the game, and the person accepted it.
- For visible changes, use `gameplay-visual-review` to capture evidence from the
  actual engine. Related production skills: `game-animation-integration`,
  `game-level-design`, `game-vfx-workflow` and `game-audio-workflow`.
- Update the game's Workspace card with the pinned version, the evidence and
  the next step.

## Background

This loop adapts the pattern in
[Building AAA-Style Games with Claude Code: 10 Repos Tested](https://thakicloud.com/tech-blog/en/tutorials/claude-code-aaa-game-repos/):
give the agent the API contract, the build rules and numeric acceptance criteria.
That article reports one library build (meshoptimizer). It does not show that
combining its listed libraries produces a complete game, so verify each
integration on its own.
