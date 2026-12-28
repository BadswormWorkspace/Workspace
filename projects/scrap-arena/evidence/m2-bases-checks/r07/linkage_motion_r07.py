"""R07's suspension linkage under the game's wheel motion (adapted from R03's check).

WheelMotion (game/scripts/robots/wheel_motion.gd) moves each wheel's view, every
r07_wheel part, by T(0, rise, 0) * steer * roll: steer turns it about the
vertical axis through the wheel's footprint centre (the centre of its cubes),
only for the wheels ahead of the centre of mass; rise is up to +-TRAVEL. The
chassis, cab and bed parts stay still. For every wheel placement (the right ones
turned copies) and every pose in steer {-34, 0, +34} (front only) x rise
{-0.15, 0, +0.15}, this prints:

  - for every fixed linkage end (the outer cap of each wishbone tube, tie rod,
    rear link, drive shaft and boot near a wheel), its gap to the moving wheel
    parts: 0 inside a closed moving part, else the distance to the nearest;
  - whether any fixed linkage part enters the moving tyre (tyre and tread), and
    the least distance between them;
  - every fixed part of the chassis or engine, linkage or not, whose surface
    crosses a moving wheel part's surface, with the parts named;
  - the moving wheel's vertices outside the base's keep-clear volumes (the
    wheel's own at its placement and the chassis's steering volumes).

blender -b --factory-startup -P linkage_motion.py -- <layout> <blend>
"""

import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

args = sys.argv[sys.argv.index("--") + 1:]
layout_path, blend_path = Path(args[0]), Path(args[1])
sys.path.insert(0, str(layout_path.resolve().parents[1] / "shared"))
from base_pipeline import CELL, copy_matrix, inside_keep_clear, part_objects, place_cell, unplace_point  # noqa: E402

LINKAGE = {"r07_chassis": ("front_arms", "steering", "middle_links", "middle_drive_shafts", "middle_shaft_boots",
                           "rear_links", "rear_drive_shafts", "rear_shaft_boots"),
           "r07_cab": (), "r07_bed": ()}
TYRE_PARTS = ("tyre", "tread")
MAX_STEER, TRAVEL, GAP_LIMIT = 34.0, 0.15, 0.03

layout = json.loads(layout_path.read_text(encoding="utf-8"))
bpy.ops.wm.open_mainfile(filepath=str(blend_path))
types, design = layout["types"], layout["design"]
depsgraph = bpy.context.evaluated_depsgraph_get()


def godot(v):
    return Vector((v.x, v.z, -v.y))


def mesh_of(obj, matrix):
    """The part's vertices in Godot space and its faces."""
    evaluated = obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh()
    world = matrix @ obj.matrix_world
    verts = [godot(world @ v.co) for v in mesh.vertices]
    faces = [tuple(p.vertices) for p in mesh.polygons]
    evaluated.to_mesh_clear()
    return verts, faces


def islands(verts, faces):
    parent = list(range(len(verts)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for f in faces:
        for a, c in zip(f, f[1:]):
            ra, rc = find(a), find(c)
            if ra != rc:
                parent[ra] = rc
    groups = {}
    for f in faces:
        groups.setdefault(find(f[0]), []).append(f)
    return list(groups.values())


def inside(tree, point):
    """Ray parity along three directions, majority."""
    votes = 0
    for direction in (Vector((0.31, 0.83, 0.47)), Vector((-0.7, 0.2, 0.69)), Vector((0.1, -0.6, 0.79))):
        direction.normalize()
        origin, hits = point.copy(), 0
        for _ in range(64):
            hit = tree.ray_cast(origin, direction)
            if hit[0] is None:
                break
            hits += 1
            origin = hit[0] + direction * 1e-5
        votes += hits % 2
    return votes >= 2


# The wheels' placements, their footprint centres and whether they steer.
wheel_type = "r07_wheel"
wheel_origin = types[wheel_type]["origin"]
all_cells = []
for placement in design:
    if placement["type"] != "core":
        all_cells += [place_cell(placement, c) for c in types[placement["type"]]["cubes"]]
mass_z = sum((c[2] + 0.5) * CELL for c in all_cells) / len(all_cells)
core_cells = [place_cell(p, c) for p in design if p["type"] == "core" for c in [(x, y, z) for x in (0, 1) for y in (0, 1) for z in (0, 1)]]
with_core = sum((c[2] + 0.5) * CELL for c in all_cells + core_cells) / len(all_cells + core_cells)
print(f"centre of mass z, equal cube masses: {mass_z:+.3f} m without the core ({len(all_cells)} cubes), "
      f"{with_core:+.3f} m with it ({len(all_cells) + len(core_cells)} cubes)")
wheels = []
for placement in design:
    if placement["type"] != wheel_type:
        continue
    cells = [place_cell(placement, c) for c in types[wheel_type]["cubes"]]
    centre = Vector([sum((c[i] + 0.5) * CELL for c in cells) / len(cells) for i in range(3)])
    wheels.append((placement, centre, centre.z < mass_z))

# The fixed parts (chassis and engine, one placement each) and their linkage ends.
fixed = []
ends = []
hidden = 0
for type_id in ("r07_chassis", "r07_cab", "r07_bed"):
    for obj in part_objects(type_id):
        verts, faces = mesh_of(obj, Matrix.Identity(4))
        part = obj.name.split(".", 1)[1]
        fixed.append((type_id, part, verts, faces))
        if part not in LINKAGE[type_id]:
            continue
        groups = islands(verts, faces)
        trees = [BVHTree.FromPolygons(verts, island) for island in groups]
        for n, island in enumerate(groups):
            centres = [sum((verts[i] for i in f), Vector()) / len(f) for f in island]
            k = max(range(len(island)), key=lambda j: abs(centres[j].x))
            if abs(centres[k].x) < 0.45:
                continue
            # An end hidden inside another island of the part (a tube's end in
            # its ball joint's housing) is not an end anyone sees.
            if any(inside(tree, centres[k]) for m, tree in enumerate(trees) if m != n):
                hidden += 1
                continue
            ends.append((type_id, part, centres[k], [verts[i] for i in island[k]]))


def pose_matrix(centre, steer_deg, rise):
    """WheelMotion's T(rise) * steer about the footprint centre, in Godot space."""
    turn = Matrix.Rotation(math.radians(steer_deg), 4, "Y")
    steer = Matrix.Translation(centre) @ turn @ Matrix.Translation(-centre)
    return Matrix.Translation((0.0, rise, 0.0)) @ steer


wheel_objects = part_objects(wheel_type)
chassis_shift = Vector(types["r07_chassis"]["origin"]) * CELL
steer_volumes = types["r07_chassis"]["keep_clear"]
outside_volumes = []
worst_gap, worst_gap_at = -1.0, None
worst_rim, worst_rim_at = -1.0, None
least_tyre, least_tyre_at = 9.0, None
entered, crossings = [], set()
print("end gaps (m), per wheel and pose:")
for placement, centre, steers in wheels:
    place = copy_matrix(wheel_origin, placement)
    side = "left" if centre.x < 0 else "right"
    near = [e for e in ends if (e[2].x < 0) == (centre.x < 0) and abs(e[2].z - centre.z) < 0.5]
    end = {True: "front", False: "middle" if centre.z < 1.5 else "rear"}[steers]
    steers_list = (-MAX_STEER, 0.0, MAX_STEER) if steers else (0.0,)
    for steer_deg in steers_list:
        for rise in (-TRAVEL, 0.0, TRAVEL):
            motion = pose_matrix(centre, steer_deg, rise)
            moving = []
            for obj in wheel_objects:
                verts, faces = mesh_of(obj, place)
                verts = [motion @ v for v in verts]
                moving.append((obj.name.split(".", 1)[1], verts, faces, BVHTree.FromPolygons(verts, faces)))
            gaps = []

            def gap_of(point):
                gap = 9.0
                for name, verts, faces, tree in moving:
                    if inside(tree, point):
                        return 0.0
                    nearest = tree.find_nearest(point)
                    if nearest[0] is not None:
                        gap = min(gap, nearest[3])
                return gap
            for type_id, part, point, rim in near:
                gap = gap_of(point)
                gaps.append(gap)
                rim_gap = max(gap_of(q) for q in rim)
                if rim_gap > worst_rim:
                    worst_rim, worst_rim_at = rim_gap, (f"{end} {side}", steer_deg, rise, part)
                if gap > worst_gap:
                    worst_gap, worst_gap_at = gap, (f"{end} {side}", steer_deg, rise, part,
                                                    tuple(round(c, 3) for c in point))
            print(f"  {end} {side} steer {steer_deg:+.0f} rise {rise:+.2f}: "
                  + " ".join(f"{p}@({q.y:.2f},{q.z - centre.z:+.2f}) {g:.3f}" for (t, p, q, _r), g in zip(near, gaps)))
            # The tyre against the fixed linkage parts near this wheel.
            tyre = [(v, f) for name, v, f, _ in moving if name in TYRE_PARTS]
            tyre_verts, tyre_faces = [], []
            for v, f in tyre:
                base = len(tyre_verts)
                tyre_verts += v
                tyre_faces += [tuple(i + base for i in face) for face in f]
            tyre_tree = BVHTree.FromPolygons(tyre_verts, tyre_faces)
            for type_id, part, verts, faces in fixed:
                if part not in LINKAGE[type_id]:
                    continue
                local = [v for v in verts if (v.x < 0) == (centre.x < 0) and abs(v.z - centre.z) < 0.8]
                if not local:
                    continue
                tree = BVHTree.FromPolygons(verts, faces)
                if tree.overlap(tyre_tree) or any(inside(tyre_tree, v) for v in local[::7]):
                    entered.append((f"{end} {side}", steer_deg, rise, part))
                d = min(tyre_tree.find_nearest(v)[3] for v in local)
                d = min(d, min(tree.find_nearest(v)[3] for v in tyre_verts[::3]))
                if d < least_tyre:
                    least_tyre, least_tyre_at = d, (f"{end} {side}", steer_deg, rise, part)
            # The moving wheel inside the keep-clear volumes.
            for name, verts, faces, tree in moving:
                for v in verts:
                    own = any(inside_keep_clear(vol, unplace_point(placement, v)) for vol in types[wheel_type]["keep_clear"])
                    steer = any(inside_keep_clear(vol, v - chassis_shift) for vol in steer_volumes)
                    if not (own or steer):
                        outside_volumes.append((f"{end} {side}", steer_deg, rise, name, tuple(round(c, 3) for c in v)))
            # Any fixed part's surface crossing a moving part's surface.
            for type_id, part, verts, faces in fixed:
                if not any((v.x < 0) == (centre.x < 0) and abs(v.z - centre.z) < 0.9 for v in verts):
                    continue
                tree = BVHTree.FromPolygons(verts, faces)
                for name, mverts, mfaces, mtree in moving:
                    if tree.overlap(mtree):
                        crossings.add((part, name, f"{end} {side}", steer_deg, rise))

print(f"linkage ends checked: {len(ends)} (tube ends hidden in a housing, left out: {hidden}); worst gap {worst_gap:.3f} m at {worst_gap_at} (limit {GAP_LIMIT})")
print(f"worst rim gap (the farthest point of an end's cap from the moving parts): {worst_rim:.3f} m at {worst_rim_at}")
print(f"fixed linkage entering the tyre: {entered if entered else 'none'}")
print(f"least distance between fixed linkage and the tyre: {least_tyre:.3f} m at {least_tyre_at}")
by_pair = {}
for part, name, wheel, steer_deg, rise in sorted(crossings):
    by_pair.setdefault((part, name), []).append(f"{wheel} {steer_deg:+.0f}/{rise:+.2f}")
print("fixed parts crossing moving wheel parts (fixed part x wheel part: poses):")
for (part, name), poses in sorted(by_pair.items()):
    print(f"  {part} x {name}: {len(poses)} poses, e.g. {poses[:3]}")
if not by_pair:
    print("  none")
print(f"moving wheel vertices outside the keep-clear volumes: {len(outside_volumes)}"
      + (f", e.g. {outside_volumes[:3]}" if outside_volumes else ""))
# The moving tyre against every fixed part of the chassis, cab and bed: the
# least distance over steer {-34, -17, 0, +17, +34} (front only) x rise
# {-0.15, 0, +0.15}, and whether the part enters the tyre.
print("least clearance from the moving tyre to each fixed part within 0.25 m (part: metres, pose):")
fixed_trees = [(t, p, v, f, BVHTree.FromPolygons(v, f)) for t, p, v, f in fixed]
tyre_entered = []
for placement, centre, steers in wheels:
    place = copy_matrix(wheel_origin, placement)
    side = "left" if centre.x < 0 else "right"
    end = {True: "front", False: "middle" if centre.z < 1.5 else "rear"}[steers]
    base_verts, base_faces = [], []
    for obj in wheel_objects:
        if obj.name.split(".", 1)[1] not in TYRE_PARTS:
            continue
        verts, faces = mesh_of(obj, place)
        offset = len(base_verts)
        base_verts += verts
        base_faces += [tuple(i + offset for i in face) for face in faces]
    def box_gap(v):
        lo = Vector([min(q[i] for q in v) for i in range(3)])
        hi = Vector([max(q[i] for q in v) for i in range(3)])
        return Vector([max(lo[i] - centre[i], 0.0, centre[i] - hi[i]) for i in range(3)]).length
    nearby = [(t, p, v, f, tree) for t, p, v, f, tree in fixed_trees if box_gap(v) < 1.2]
    least = {}
    for steer_deg in ((-34.0, -17.0, 0.0, 17.0, 34.0) if steers else (0.0,)):
        for rise in (-TRAVEL, 0.0, TRAVEL):
            motion = pose_matrix(centre, steer_deg, rise)
            tverts = [motion @ v for v in base_verts]
            ttree = BVHTree.FromPolygons(tverts, base_faces)
            for t, p, v, f, tree in nearby:
                if tree.overlap(ttree):
                    tyre_entered.append((f"{end} {side}", steer_deg, rise, p))
                    d = 0.0
                else:
                    near_verts = [q for q in v if (q - centre).length < 1.6]
                    d = min(tree.find_nearest(q)[3] for q in tverts)
                    if near_verts:
                        d = min(d, min(ttree.find_nearest(q)[3] for q in near_verts))
                if d < least.get(p, (9.0,))[0]:
                    least[p] = (d, steer_deg, rise)
    close = sorted((d, p, s_, r_) for p, (d, s_, r_) in least.items() if d < 0.25)
    print(f"  {end} {side}: " + ", ".join(f"{p} {d:.3f} ({s_:+.0f}/{r_:+.2f})" for d, p, s_, r_ in close))
print(f"fixed parts whose surface crosses the moving tyre: {sorted(set(tyre_entered)) if tyre_entered else 'none'}")
ok = worst_gap <= GAP_LIMIT and not entered and not outside_volumes
print("linkage motion:", "PASS" if ok else "FAIL")
