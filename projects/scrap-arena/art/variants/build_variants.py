"""Assemble and render batch A of the R03, T05 and M04 variants (#111), as
docs/scrap-arena/machine-variants.md defines them.

  blender -b --factory-startup -P art/variants/build_variants.py -- <out folder>
      [--only=R03-A1,...] [--check] [--larger]

Each variant is the saved base .blend with module rigs from
art/studies/module-catalog/ appended and seated on the base's ports. A module
is mated by its input frame (point, axis out of the host, front) to its host's
output, 0.04 m apart, the A00 coupling drawn between them. Joint limits are the
rigs' own animated poses. For each variant the script renders the front, side
and three-quarter views at L2 and the three-quarter at the joints' limit (the
first variant of a machine also at L1 and L3), and writes the parts that
interpenetrate to <out>/checks.json: at neutral, at the limit and, for a
rotary table turning about the vertical (top, ring, or under the chest), at
every 30 degrees of yaw. --check
skips the renders. --larger draws the modules scaled by LARGER, per machine, as
a comparison for the owner: it breaks the 0.5 m port's size, so it is not a
buildable variant. Coordinates below are Godot's: y up, -z forward.
"""

import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ART = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ART / "shared"))
import cel_preview  # noqa: E402
from base_pipeline import place_point, read_build, run_main  # noqa: E402
from modelling import b, bm_box, bm_tube  # noqa: E402

CATALOG = ART / "studies" / "module-catalog"
FWD, UP, DOWN = (0.0, 0.0, -1.0), (0.0, 1.0, 0.0), (0.0, -1.0, 0.0)
GAP = 0.04
SEAT_REACH = 0.3
LARGER = {"R03": 1.5, "T05": 2.0, "M04": 1.5}
SCALE = {}  # LARGER with --larger, else empty: every module at its own size

C01 = "vehicle-assembly-blockouts/models/C01.blend"
C50 = "gimbal-blockout/models/C50.blend"
REVIEW = "weapon-test-kit/review-pass/Weapon_Model_Review.blend"
KIT = "weapon-test-kit/models/Weapon_Test_Kit.blend"
V04, V05 = "V04 Recoil Battery · W09 · proxy", "V05 Breacher · W37 · proxy"
V06, BENCH = "V06 Watcher · W17 · proxy", "Weapon review fit bench"

# file, scene (None: the first), roots kept, subtrees cut, input (empty or
# point, axis out of the host, front), outputs {name: (empty, axis)}, limit frame.
MODULES = {
    "J08": (C01, None, ["J08_fixed", "J08_yaw"], ["J16_fixed", "J16_pitch"], ((0, 0.23, 0), UP, FWD),
            {"out": ("yaw_to_elbow_out", UP)}, 1),
    "J16": (C01, None, ["J16_fixed", "J16_pitch"], ["W01_visual_pod"], ((0, 0.55, 0), UP, FWD),
            {"out": ("elbow_to_W01_out", FWD)}, 61),
    "J09": (REVIEW, V06, ["J09 proposed rear plinth"], ["W17_Missile_Pod"], ((0.62, 0.74, 0.50), UP, FWD),
            {"out": ("Watcher_W17_A00_output", FWD)}, 28),
    "J23+J03": (REVIEW, V04, ["fixed_guide", "moving_carriage"], ["W09_Impact_Cannon"], ("bottom:fixed_guide", UP, FWD),
                {"out": ("J03_output", FWD)}, 31),
    "J03": (REVIEW, V04, ["J03_bracket"], ["W09_Impact_Cannon"], ((0, 1.33, -0.16), UP, FWD),
            {"out": ("J03_output", FWD)}, 1),
    "J15": (REVIEW, V05, ["J15 door hinge"], ["W37_Door_Shield"], ((0.80, 1.21, -0.47), FWD, UP),
            {"out": ("Breacher_W37_A00_output", FWD)}, 25),
    "U10+J29+U30": (C50, None, ["C50_fixed", "J29_yaw"], [], ((0, 0.23, 0), UP, FWD), {}, 61),
    "W01": (KIT, None, ["W01"], [], ("root", FWD, UP), {}, 1),
    "W04": (KIT, None, ["W04"], [], ("root", FWD, UP), {}, 1),
    "W05": (KIT, None, ["W05"], [], ("root", FWD, UP), {}, 1),
    "W32": (KIT, None, ["W32"], [], ("root", FWD, UP), {}, 1),
    "W09": (REVIEW, BENCH, ["W09_Impact_Cannon"], [], ("root", FWD, UP), {}, 1),
    "W17": (REVIEW, BENCH, ["W17_Missile_Pod"], [], ("root", FWD, UP), {}, 1),
    "W37": (REVIEW, BENCH, ["W37_Door_Shield"], [], ("root", FWD, UP), {}, 1),
}

# Module materials to the cel palette's slots; "Review " and ".001" are cut off.
SLOTS = {"payload": "paint", "blue": "paint", "door": "paint", "door_blue": "paint", "outer": "paint",
         "moving": "panel", "sand": "panel", "slate": "panel", "fixed": "track", "fixture": "track",
         "frame": "track", "inner": "track", "inset": "track", "recess": "track", "tread": "rubber",
         "rubber": "rubber", "socket": "steel", "coupler": "steel", "steel": "steel", "gunmetal": "steel",
         "machined": "steel", "amber": "accent", "oxide": "accent", "glass": "glass", "optic": "glass"}

# Each variant: {port: chain}. A chain is a list of (module, option); option
# "keep" mounts the module unturned by its host (no square socket faces the
# right way: a limit, recorded in NOTES).
VARIANTS = {
    "R03-A1": {"top": ["J08", "J16", "W01"]},
    "R03-A2": {"top": ["J09", "W17"]},
    "R03-A3": {"front": ["J16*", "W32"]},
    "R03-A4": {"top": ["J08", "J16", "W05"]},
    "R03-A5": {"top": ["J23+J03", "W09"]},
    "T05-A1": {"ring": ["J08", "J23+J03", "W09"]},
    "T05-A2": {"ring": ["J08", "J16", "W05"], "deck_front": ["J09", "W01"]},
    "T05-A3": {"ring": ["J08", "J16", "W17"], "deck_rear": ["J09", "W17"]},
    "T05-A4": {"ring": ["J08", "J16", "W04"]},
    "M04-A1": {"shoulder_left": ["J08", "W17*"], "shoulder_right": ["J08", "W17*"]},
    "M04-A2": {"chest": ["J03^", "J08", "J16", "W01"]},
    "M04-A3": {"shoulder_right": ["J08", "J16", "W32"], "shoulder_left": ["J08", "J15*", "W37"]},
    "M04-A4": {"top": ["J08", "J16", "W05"]},
    "M04-A5": {"top": ["J08", "J23+J03", "W09"]},
    "M04-A6": {"top": ["U10+J29+U30"], "hip_left": ["J08", "W01*"], "hip_right": ["J08", "W01*"]},
}
BASES = {"R03": "r03", "T05": "t05", "M04": "m04"}
FINISHES = {
    "l1": ({"paint": (0.45, 0.26, 0.15), "panel": (0.52, 0.47, 0.38), "steel": (0.32, 0.30, 0.29),
            "accent": (0.66, 0.45, 0.14), "marking": (0.76, 0.72, 0.62)}, 1.5),
    "l2": ({"paint": (0.55, 0.16, 0.10), "panel": (0.78, 0.64, 0.38), "steel": (0.34, 0.34, 0.35),
            "accent": (0.95, 0.72, 0.08), "marking": (0.90, 0.88, 0.80)}, 1.0),
    "l3": ({"paint": (0.38, 0.52, 0.22), "panel": (0.50, 0.62, 0.28), "steel": (0.40, 0.41, 0.40),
            "accent": (0.95, 0.68, 0.12), "marking": (0.94, 0.92, 0.82)}, 0.3),
}


def plain(name):
    return name.split(".")[0]


def basis(axis, front):
    a, f = Vector(b(*axis)).normalized(), Vector(b(*front)).normalized()
    return Matrix((a, f, a.cross(f))).transposed()


def load(code, posed):
    """A module's meshes as [(object, world matrix)] with its input frame and
    outputs, at its limit frame when posed."""
    file, scene_name, roots, cuts, (at, axis, front), outputs, limit = MODULES[code]
    path = CATALOG / file
    with bpy.data.libraries.load(str(path)) as (source, target):
        target.scenes = [scene_name or source.scenes[0]]
    scene, = target.scenes
    home = bpy.context.window.scene
    bpy.context.window.scene = scene

    def find(prefix):
        found = [o for o in scene.objects if plain(o.name) == prefix] or \
                [o for o in scene.objects if o.name.startswith(prefix) and o.type == "EMPTY" and o.parent is None
                 and "test_stand" not in o.name]
        if not found:
            raise ValueError(f"{code}: no object {prefix} in {path.name}: {[o.name for o in scene.objects][:40]}")
        return found[0]

    def state(frame):
        scene.frame_set(frame)
        bpy.context.view_layer.update()

    state(1)
    neutral = {name: find(empty).matrix_world.copy() for name, (empty, _axis) in outputs.items()}
    top = [find(r) for r in roots]
    cut = set()
    for o in scene.objects:
        if plain(o.name) in cuts or any(o.name.startswith(c) for c in cuts if c[0] == "W"):
            cut.update([o, *o.children_recursive])
    meshes = [o for r in top for o in [r, *r.children_recursive] if o.type == "MESH" and o not in cut
              and not o.hide_render]
    if posed:
        state(limit)
    placed = [(o, o.matrix_world.copy()) for o in meshes]
    if at == "root":
        point = top[0].matrix_world.translation.copy()
    elif isinstance(at, str):
        parts = [o for o in [find(at.split(":")[1]), *find(at.split(":")[1]).children_recursive] if o.type == "MESH"]
        corners = [o.matrix_world @ Vector(c) for o in parts for c in o.bound_box]
        lo = Vector(min(c[i] for c in corners) for i in range(3))
        hi = Vector(max(c[i] for c in corners) for i in range(3))
        point = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    else:
        point = Vector(b(*at))
    out = {}
    for name, (empty, out_axis) in outputs.items():
        now = find(empty).matrix_world.copy()
        turn = now.to_3x3().normalized() @ neutral[name].to_3x3().normalized().inverted()
        out[name] = (now.translation.copy(), turn @ Vector(b(*out_axis)), turn @ Vector(b(*UP)))
    bpy.context.window.scene = home
    return placed, point, (axis, front), out


def add_coupling(scene, point, axis, objects, k):
    bm = bm_tube(bmesh.new(), (0, 0, 0), (0, GAP * k, 0), 0.085 * k, segments=8)
    mesh = bpy.data.meshes.new("A00")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("A00_coupling", mesh)
    obj["slot"] = "steel"
    scene.collection.objects.link(obj)
    obj.matrix_world = Matrix.Translation(point) @ Vector((0, 0, 1)).rotation_difference(axis).to_matrix().to_4x4()
    objects.append(obj)


def assemble(scene, layout, variant, posed=False, yaw=0.0):
    """Appends the variant's chains to the open base scene; returns
    {chain port: [objects]} and {port: port point}."""
    machine = variant.split("-")[0]
    built, seats = {}, {}
    k = SCALE.get(machine, 1.0)
    grow = Matrix.Scale(k, 4)
    for port_id, chain in VARIANTS[variant].items():
        port, placement = next((p, q) for t, e in layout["types"].items() for p in e["ports"] if p["id"] == port_id
                               for q in layout["design"] if q["type"] == t)
        point = Vector(b(*place_point(placement, port["p"])))
        normal = Vector(b(*place_point(placement, port["n"]))) - Vector(b(*place_point(placement, (0, 0, 0))))
        axis, front = normal.normalized(), Vector(b(*(UP if abs(port["n"][2]) > 0.5 else FWD)))
        seats[port_id] = point.copy()
        objects = built[port_id] = []
        swing = None  # the yaw added past a rotary table that turns about the vertical
        for index, name in enumerate(chain):
            code = name.rstrip("*^")
            keep, hung = name.endswith("*"), name.endswith("^")
            placed, anchor, (s_axis, s_front), outputs = load(code, posed)
            if code.startswith("W") or code == "J15":
                t_axis, t_front = (Vector(b(*FWD)), Vector(b(*UP))) if keep or code.startswith("W") else (axis, front)
            else:
                t_axis = axis
                # The host's front, or forward or up where that lies along the axis.
                for wanted in (front, Vector(b(*FWD)), Vector(b(*UP))):
                    t_front = wanted - axis * wanted.dot(axis)
                    if t_front.length > 0.1:
                        break
                t_front.normalize()
                if hung:
                    t_front = Vector(b(*DOWN))
            if keep and code != "J15":
                t_axis, t_front = Vector(b(*FWD)), Vector(b(*UP))
            target_frame = Matrix((t_axis, t_front, t_axis.cross(t_front))).transposed()
            turn = (target_frame @ basis(s_axis, s_front).transposed()).to_4x4()
            seat = point + axis * GAP * k
            if keep:
                # Seated by its flank: moved out so that its own box clears the host.
                corners = [turn @ grow @ Matrix.Translation(-anchor) @ m @ Vector(c) for o, m in placed
                           for c in o.bound_box]
                reach = -min(c.dot(axis) for c in corners)
                seat = point + axis * (GAP * k + max(reach, 0.0))
            move = Matrix.Translation(seat) @ turn @ grow @ Matrix.Translation(-anchor)
            add_coupling(scene, point, axis, objects, k)
            for source, matrix in placed:
                data = source.data.copy()
                data.transform(grow)
                twin = bpy.data.objects.new(f"{code}.{source.name}", data)
                for modifier in source.modifiers:
                    copy = twin.modifiers.new(modifier.name, modifier.type)
                    for prop in modifier.bl_rna.properties:
                        if not prop.is_readonly:
                            setattr(copy, prop.identifier, getattr(modifier, prop.identifier))
                    if copy.type == "BEVEL":
                        copy.width *= k
                slot = source.data.materials[0].name if source.data.materials and source.data.materials[0] else ""
                twin["slot"] = SLOTS.get(plain(slot.replace("Review ", "")), "panel")
                if swing is not None:
                    move_now = swing @ move
                else:
                    move_now = move
                scene.collection.objects.link(twin)
                twin.matrix_world = move_now @ matrix @ grow.inverted()
                objects.append(twin)
            if outputs:
                out_point, out_axis, out_up = outputs["out"]
                point = move @ out_point
                axis = (turn.to_3x3() @ out_axis).normalized()
                front = (turn.to_3x3() @ out_up).normalized()
                if code == "J08" and yaw and abs(axis.z) > 0.9:
                    swing = (Matrix.Translation(point) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
                             @ Matrix.Translation(-point))
    bpy.context.view_layer.update()
    return built, seats


def tree(objects):
    graph = bpy.context.evaluated_depsgraph_get()
    found = []
    for obj in objects:
        evaluated = obj.evaluated_get(graph)
        mesh = evaluated.to_mesh()
        verts = [obj.matrix_world @ v.co for v in mesh.vertices]
        faces = [tuple(p.vertices) for p in mesh.polygons]
        evaluated.to_mesh_clear()
        if faces:
            found.append((obj.name, verts, faces, BVHTree.FromPolygons(verts, faces)))
    return found


def interpenetrations(base, built, seats, reach):
    """{port: sorted "module x part" for each part of the base, or of another
    chain, that a chain's surface crosses}, leaving out crossings within
    SEAT_REACH of the chain's own port, where it is mounted."""
    others = tree(base)
    chains = {port: tree(objects) for port, objects in built.items()}
    result = {}
    for port, parts in chains.items():
        rest = others + [p for other, q in chains.items() if other != port for p in q]
        crossed = {}
        for name, _verts, _faces, mine in parts:
            if name.startswith("A00"):
                continue
            for other, verts, faces, theirs in rest:
                if other.startswith("A00") or plain(other) in crossed:
                    continue
                if any((verts[n] - seats[port]).length > reach
                       for _a, face in mine.overlap(theirs) for n in faces[face]):
                    crossed[plain(other)] = plain(name)
        result[port] = sorted(f"{module} x {other}" for other, module in crossed.items())
    return result


def scale_bar(scene, objects):
    """A 1 m bar on the ground before the machine, in two halves of 0.5 m."""
    lo, hi = cel_preview.bounds(objects)
    x, y = lo.x - 0.8, hi.y - 1.0
    for k, slot in enumerate(("marking", "track")):
        bm = bm_box((-0.06, 0.0, 0.0), (0.06, 0.06, 0.5))
        mesh = bpy.data.meshes.new(f"scale_{k}")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"scale_{k}", mesh)
        obj["slot"] = slot
        scene.collection.objects.link(obj)
        obj.location = (x, y + 0.5 * k, 0.0)
        objects.append(obj)


def paint(finish):
    colours, share = FINISHES[finish]
    cel_preview.PALETTE.update(colours)
    cel_preview.WEAR.clear()
    cel_preview.WEAR.update({slot: (min(1.0, r * share), min(1.0, c * share)) for slot, (r, c) in WEAR.items()})


WEAR = dict(cel_preview.WEAR)
BASE_OBJECTS = cel_preview.base_objects


def blend_of(variant):
    name = BASES[variant.split("-")[0]]
    return ART / name / f"{name}.blend"


def check(variant):
    record = {}
    poses = [("neutral", False, 0.0), ("limit", True, 0.0)]
    if any("J08" in chain and port in ("top", "ring", "chest") for port, chain in VARIANTS[variant].items()):
        poses += [(f"yaw {a}", False, float(a)) for a in range(30, 360, 30)]
    for label, posed, yaw in poses:
        bpy.ops.wm.open_mainfile(filepath=str(blend_of(variant)))
        build = read_build()
        scene = bpy.context.scene
        base = BASE_OBJECTS(scene, build)
        built, seats = assemble(scene, build["layout"], variant, posed, yaw)
        record[label] = interpenetrations(base, built, seats, SEAT_REACH * SCALE.get(variant.split("-")[0], 1.0))
    return record


def render(variant, out):
    first = variant.endswith("-A1")
    jobs = [("l2", False, ("front", "side", "three_quarter"), "")]
    jobs.append(("l2", True, ("three_quarter",), "-limit"))
    if first:
        jobs += [("l1", False, ("three_quarter",), ""), ("l3", False, ("three_quarter",), "")]
    for finish, posed, views, suffix in jobs:
        def with_modules(scene, build, posed=posed):
            objects = BASE_OBJECTS(scene, build)
            built, _seats = assemble(scene, build["layout"], variant, posed)
            objects += [o for chain in built.values() for o in chain]
            scale_bar(scene, objects)
            return objects

        cel_preview.base_objects = with_modules
        paint(finish)
        cel_preview.render_views(blend_of(variant), out, f"{variant}-{finish}{suffix}", views=views)
    cel_preview.base_objects = BASE_OBJECTS


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out = Path(args[0]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    if "--larger" in args:
        SCALE.update(LARGER)
    only = next((a.split("=")[1].split(",") for a in args if a.startswith("--only=")), list(VARIANTS))
    path = out / "checks.json"
    checks = json.loads(path.read_text()) if path.exists() else {}
    for variant in only:
        checks[variant] = check(variant)
        print(f"CHECK {variant} {json.dumps(checks[variant]['neutral'])}")
        path.write_text(json.dumps(checks, indent=1) + "\n")
        if "--check" not in args:
            render(variant, out)


run_main(main)
