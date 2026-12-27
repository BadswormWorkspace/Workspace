# Debug hangar stage 1 evidence: the base lock and the sandbox catalogue

Date: 2026-12-27. Machine: Windows 11 Pro. Engine: Godot 4.8.stable.official.6b1d9928d,
headless. Source revision: `e2aa4a7` plus the changes of this stage, committed
as the commit that holds this file.

Commands run from `projects/scrap-arena/game/`, with `godot` standing for
`Godot_v4.8-stable_win64_console.exe`. Nothing in this task is visible in the
game, so there are no captures. Every result is an agent check; none is the
owner's acceptance.

## What the stage adds

Task 1 of `docs/scrap-arena/debug-hangar-plan.md`:

- `ModuleType.base_part` (`@export`, default `false`), set to `true` in the
  `.tres` of `core`, `wheel`, `vehicle_chassis`, `vehicle_cabin`, `hull`,
  `track` and `engine_deck`.
- `DesignRules.check_place(design, entry, lock_base := false)` and
  `DesignRules.check_remove(design, index, lock_base := false)`: with
  `lock_base`, a `base_part` type is refused with `"it is part of the base"`,
  right after the unknown-type check; without it nothing changes. The reason
  is the constant `DesignRules.BASE_REFUSAL`.
- `check_remove` gained the unknown-type check `check_place` already had: a
  design entry of an unknown type is refused as `"unknown module"`. Before, the
  null type reached `is_core()` and raised an error.
- `DebugHangarCatalog.entries()` (`scripts/debug_hangar/debug_hangar_catalog.gd`):
  one `{"type", "level", "count": 1}` per type that is neither a base part nor
  a core and per level 1 to `RobotModule.MAX_LEVEL`, sorted by display name,
  then level (then by id, for two types of one display name).

## Step 2: the test written first fails

The test is `tests/test_debug_hangar_rules.gd`. Before any implementation:

```
godot --headless --path . -s res://tests/test_debug_hangar_rules.gd
```

```
SCRIPT ERROR: Parse Error: Too many arguments for "check_place()" call. Expected at most 2 but received 3.
   at: GDScript::reload (res://tests/test_debug_hangar_rules.gd:55)
SCRIPT ERROR: Parse Error: Too many arguments for "check_place()" call. Expected at most 2 but received 3.
   at: GDScript::reload (res://tests/test_debug_hangar_rules.gd:60)
SCRIPT ERROR: Parse Error: Too many arguments for "check_place()" call. Expected at most 2 but received 3.
   at: GDScript::reload (res://tests/test_debug_hangar_rules.gd:66)
SCRIPT ERROR: Parse Error: Too many arguments for "check_place()" call. Expected at most 2 but received 3.
   at: GDScript::reload (res://tests/test_debug_hangar_rules.gd:68)
SCRIPT ERROR: Parse Error: Too many arguments for "check_remove()" call. Expected at most 2 but received 3.
   at: GDScript::reload (res://tests/test_debug_hangar_rules.gd:84)
SCRIPT ERROR: Parse Error: Too many arguments for "check_remove()" call. Expected at most 2 but received 3.
   at: GDScript::reload (res://tests/test_debug_hangar_rules.gd:92)
SCRIPT ERROR: Parse Error: Identifier "DebugHangarCatalog" not declared in the current scope.
   at: GDScript::reload (res://tests/test_debug_hangar_rules.gd:100)
SCRIPT ERROR: Parse Error: Cannot infer the type of "entries" variable because the value doesn't have a set type.
   at: GDScript::reload (res://tests/test_debug_hangar_rules.gd:100)
ERROR: Failed to load script "res://tests/test_debug_hangar_rules.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

Exit code 1. Expected: the script does not load, because the `lock_base`
parameter and `DebugHangarCatalog` do not exist yet. (The first attempt also
failed on a mistake of the test's own, `BASE_TYPES.map(String)`, which was
fixed before this run; the parser stops at its first batch of errors, so
`ModuleType.base_part` is not among those reported.)

## Step 4: the new test passes

```
godot --headless --path . -s res://tests/test_debug_hangar_rules.gd
```

```
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

PASS  exactly the core, wheel, chassis, cabin, hull, track and engine deck are base parts (wrong: [], missing: [])
PASS  the turret gun mounts back on the turret with the lock on and off
PASS  a wheel that would fit is refused with the lock on ('it is part of the base') and accepted without it ('')
PASS  a vehicle_chassis that would fit is refused with the lock on ('it is part of the base') and accepted without it ('')
PASS  the core is refused as part of the base with the lock on
ERROR: Unknown module type 'no_such_module'
   at: push_error (core/variant/variant_utility.cpp:1024)
   GDScript backtrace (most recent call first):
       [0] get_type (res://scripts/robots/module_catalog.gd:17)
       [1] check_place (res://scripts/workshop/design_rules.gd:63)
       [2] _check_placing (res://tests/test_debug_hangar_rules.gd:70)
       [3] _run (res://tests/test_debug_hangar_rules.gd:30)
PASS  an unknown module is refused as unknown, before the lock
PASS  each base module of the vehicle is refused with the lock on (not refused: [])
PASS  without the lock no module is refused as part of the base (refused: [])
PASS  the turret gun comes off with the lock on
ERROR: Unknown module type 'no_such_module'
   at: push_error (core/variant/variant_utility.cpp:1024)
   GDScript backtrace (most recent call first):
       [0] get_type (res://scripts/robots/module_catalog.gd:17)
       [1] check_remove (res://scripts/workshop/design_rules.gd:88)
       [2] _check_removing (res://tests/test_debug_hangar_rules.gd:98)
       [3] _run (res://tests/test_debug_hangar_rules.gd:31)
PASS  an unknown module is refused as unknown, before the lock
PASS  the catalogue holds no base part and no core (found: [])
PASS  each entry is {type: StringName, level: int, count: 1}, as Inventory.entries() gives
PASS  each type and level comes once (twice: [])
PASS  the turret gun comes at levels 1, 2 and 3 (found: [1, 2, 3])
PASS  one entry per level for each type that is neither a base part nor a core (21)
PASS  the entries are sorted by display name, then level
debug hangar rules: PASS
```

Exit code 0. The two `ERROR: Unknown module type 'no_such_module'` lines
printed between the checks come from `ModuleCatalog.get_type`, which reports an
unknown id; the checks that provoke them pass.

## Step 4: every test in `tests/`

Each `tests/test_*.gd`, run alone with
`godot --headless --path . -s res://tests/<file>.gd`, in order, from a script
that records the exit code and counts the `PASS` and `FAIL` lines. The results
of the second full run, on the committed state:

| Test | Exit code | PASS lines | FAIL lines |
|---|---|---|---|
| `test_debug_hangar_rules.gd` | 0 | 16 | 0 |
| `test_m2_stage1.gd` | 0 | 22 | 0 |
| `test_m2_stage2.gd` | 0 | 24 | 0 |
| `test_m2_stage3.gd` | 0 | 19 | 0 |
| `test_m2_stage3b.gd` | 0 | 20 | 0 |
| `test_m2_stage3c.gd` | 0 | 31 | 0 |
| `test_m2_stage4.gd` | 0 | 24 | 0 |
| `test_m2_stage4b.gd` | 0 | 19 | 0 |
| `test_m2_stage5.gd` | 0 | 18 | 0 |
| `test_m2_stage6.gd` | 0 | 16 | 0 |
| `test_mount_bench.gd` | 0 | 16 | 0 |
| `test_stage1.gd` | 0 | 10 | 0 |
| `test_stage2.gd` | 0 | 26 | 0 |
| `test_stage2b.gd` | 0 | 16 | 0 |
| `test_stage2c.gd` | 0 | 26 | 0 |
| `test_stage2d.gd` | 0 | 13 | 0 |
| `test_stage3.gd` | 0 | 19 | 0 |
| `test_stage4.gd` | 0 | 31 | 0 |
| `test_stage5.gd` | 0 | 47 | 0 |
| `test_stage6.gd` | 0 | 29 | 0 |

`tests/check_physics_engine.gd` is not a test (it is not named `test_*.gd`) and
was not run.

### A failure in the first full run

In the first full run, `test_m2_stage3c.gd` exited 139 (signal 11) with two
failed checks, after 10 passed:

```
FAIL  key 3 does nothing in the district: the same run goes on with the tank
FAIL  key 4 does nothing in the district: the same run goes on with the tank
CrashHandlerException: Program crashed with signal 11
GDScript backtrace (most recent call first):
    [0] _check_the_district_keys (res://tests/test_m2_stage3c.gd:127)
    [1] _press_key (res://tests/test_m2_stage3c.gd:303)
    [2] _press_action (res://tests/test_m2_stage3c.gd:318)
    [3] _physics_frames (res://tests/test_m2_stage3c.gd:348)
```

Every other test passed in that run. Run alone three times straight after, on
the same state, `test_m2_stage3c.gd` exited 0 with no `FAIL` line each time,
and it passed in the second full run above. It was not reproduced, and the
change touches no code the check uses (a key press restarting the district); it
looks like a timing flake of that test, which waits on restarts across physics
frames. It was not run against the revision before the change, so that is a
judgement, not a measurement.
