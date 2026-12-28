"""R03's wheels under the game's wheel motion, against the keep-clear volumes
and the fixed parts (scratch, adapted from R07's check).

WheelMotion (game/scripts/robots/wheel_motion.gd) moves each wheel's view, every
part of its type, by T(0, rise, 0) * steer * roll: steer turns it about the
vertical axis through the wheel's footprint centre (the centre of its cubes),
only for the wheels ahead of the centre of mass; rise is up to +-TRAVEL. The
chassis, helm and engine parts stay still.

Prints, for each wheel type:
  1. the moving wheel's vertices outside its own keep-clear volumes at its
     placement: the left wheel at steer -34..+34 in 17 steps (front only) and
     rise -0.15..+0.15 in 7 steps, the right wheel at steer {-34, 0, +34} and
     rise {-0.15, 0, +0.15};
  2. every fixed part of the other types with points inside the wheel's
     keep-clear volumes, its surface sampled every SAMPLE m, at both
     placements, with how far in its deepest point lies;
  3. for every fixed linkage end (the outer cap of each arm, tie rod, rear
     link, drive shaft and boot) its gap to the moving wheel parts, limit
     GAP_LIMIT;
  4. the fixed parts whose surface crosses a moving wheel part's surface, by
     pose;
  5. the least clearance from the moving tyre to each fixed part within
     0.25 m, and the fixed parts whose surface crosses the moving tyre.

blender -b --factory-startup -P linkage_motion_r03.py -- <layout> <blend>
"""

import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

args = sys.argv[sys.argv.index("--") + 1:]
layout_path, blend_path = Path(args[0]), Path(args[1])
sys.path.insert(0, str(layout_path.resolve().parents[1] / "shared"))
from base_pipeline import CELL, copy_matrix, part_objects, place_cell, unplace_point  # noqa: E402

FIXED_TYPES = ("r03_chassis", "r03_helm", "r03_engine")
WHEEL_TYPES = ("r03_wheel_front", "r03_wheel_rear")
LINKAGE = {"r03_chassis": ("front_arms", "front_tie_rods"),
           "r03_helm": (),
           "r03_engine": ("rear_links", "drive_shafts", "shaft_boots")}
TYRE_PARTS = ("tyre",)
MAX_STEER, TRAVEL, GAP_LIMIT, SAMPLE = 34.0, 0.15, 0.03, 0.012
FINE_STEER = [-MAX_STEER + 2 * MAX_STEER * i / 16 for i in range(17)]
FINE_RISE = [-TRAVEL + 2 * TRAVEL * i / 6 for i in range(7)]

layout = json.loads(layout_path.read_text(encoding="utf-8"))
bpy.ops.wm.open_mainfile(filepath=str(blend_path))
types, design = layout["types"], layout["design"]
depsgraph = bpy.context.evaluated_depsgraph_get()


def godot(v):
    return Vector((v.x, v.z, -v.y))


def mesh_of(obj, matrix):
    evaluated = obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh()
    world = matrix @ obj.matrix_world
    verts = [godot(world @ v.co) for v in mesh.vertices]
    mesh.calc_loop_triangles()
    tris = [tuple(t.vertices) for t in mesh.loop_triangles]
    faces = [tuple(p.vertices) for p in mesh.polygons]
    evaluated.to_mesh_clear()
    return verts, faces, tris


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


def volumes_of(type_id):
    out = []
    for volume in types[type_id]["keep_clear"]:
        out.append((volume["id"], Vector(volume["center"]), Vector(volume["axis"]).normalized(), volume["radius"],
                    volume["half_length"]))
    return out


def depth_in(volumes, point):
    """How far inside the deepest volume a module-space point lies (> 0 inside),
    and that volume's id."""
    best, best_id = -9.0, None
    for vid, c, axis, radius, half in volumes:
        d = point - c
        along = d.dot(axis)
        radial = (d - axis * along).length
        depth = min(half - abs(along), radius - radial)
        if depth > best:
            best, best_id = depth, vid
    return best, best_id


def pose_matrix(centre, steer_deg, rise):
    turn = Matrix.Rotation(math.radians(steer_deg), 4, "Y")
    steer = Matrix.Translation(centre) @ turn @ Matrix.Translation(-centre)
    return Matrix.Translation((0.0, rise, 0.0)) @ steer


# Centre of mass along z, equal cube masses, and the steering wheels.
all_cells = []
for placement in design:
    if placement["type"] != "core":
        all_cells += [place_cell(placement, c) for c in types[placement["type"]]["cubes"]]
mass_z = sum((c[2] + 0.5) * CELL for c in all_cells) / len(all_cells)
print(f"centre of mass z, equal cube masses: {mass_z:+.3f} m over {len(all_cells)} cubes")

# The fixed parts and their linkage ends.
fixed, ends, hidden = [], [], 0
for type_id in FIXED_TYPES:
    for obj in part_objects(type_id):
        verts, faces, tris = mesh_of(obj, Matrix.Identity(4))
        part = obj.name.split(".", 1)[1]
        fixed.append((type_id, part, verts, faces, tris, BVHTree.FromPolygons(verts, faces)))
        if part not in LINKAGE[type_id]:
            continue
        groups = islands(verts, faces)
        trees = [BVHTree.FromPolygons(verts, island) for island in groups]
        for n, island in enumerate(groups):
            centres = [sum((verts[i] for i in f), Vector()) / len(f) for f in island]
            k = max(range(len(island)), key=lambda j: abs(centres[j].x))
            if abs(centres[k].x) < 0.45:
                continue
            if any(inside(tree, centres[k]) for m, tree in enumerate(trees) if m != n):
                hidden += 1
                continue
            ends.append((type_id, part, centres[k], [verts[i] for i in island[k]]))
print(f"linkage ends: {len(ends)} (tube ends hidden in a housing, left out: {hidden})")


def surface_samples(verts, tris, keep):
    """Points over a part's triangles every SAMPLE m, for triangles keep() accepts."""
    points = []
    for tri in tris:
        a, b, c = (verts[i] for i in tri)
        if not keep(a, b, c):
            continue
        n = max(1, math.ceil(max((a - b).length, (b - c).length, (c - a).length) / SAMPLE))
        for i in range(n + 1):
            for j in range(n + 1 - i):
                points.append(a + (b - a) * (i / n) + (c - a) * (j / n))
    return points


ok = True
for wheel_type in WHEEL_TYPES:
    print(f"\n=== {wheel_type} ===")
    origin = types[wheel_type]["origin"]
    volumes = volumes_of(wheel_type)
    wheel_objects = part_objects(wheel_type)
    for placement in [p for p in design if p["type"] == wheel_type]:
        cells = [place_cell(placement, c) for c in types[wheel_type]["cubes"]]
        centre = Vector([sum((c[i] + 0.5) * CELL for c in cells) / len(cells) for i in range(3)])
        steers = centre.z < mass_z
        side = "left" if centre.x < 0 else "right"
        label = f"{wheel_type} {side}"
        fine = side == "left"
        steer_list = (FINE_STEER if fine else (-MAX_STEER, 0.0, MAX_STEER)) if steers else (0.0,)
        rise_list = FINE_RISE if fine else (-TRAVEL, 0.0, TRAVEL)
        place = copy_matrix(origin, placement)
        base = []
        for obj in wheel_objects:
            verts, faces, tris = mesh_of(obj, place)
            base.append((obj.name.split(".", 1)[1], verts, faces))
        print(f"{label}: footprint centre {tuple(round(c, 3) for c in centre)}, steers: {steers}, "
              f"poses {len(steer_list)} x {len(rise_list)}")

        # 1. The moving wheel inside its own keep-clear volumes.
        outside, worst = 0, (-9.0, None)
        for steer_deg in steer_list:
            for rise in rise_list:
                motion = pose_matrix(centre, steer_deg, rise)
                for name, verts, faces in base:
                    for v in verts:
                        depth, vid = depth_in(volumes, unplace_point(placement, motion @ v))
                        if depth < 0:
                            outside += 1
                            if -depth > worst[0]:
                                worst = (-depth, (steer_deg, rise, name, tuple(round(c, 3) for c in motion @ v)))
        print(f"  1. moving wheel vertices outside its keep-clear volumes: {outside}"
              + (f", farthest {worst[0]:.4f} m out at {worst[1]}" if outside else ""))
        ok = ok and outside == 0

        # 2. Fixed parts of the other types inside the wheel's keep-clear volumes.
        lo = Vector((min(c[0] for c in cells), min(c[1] for c in cells), min(c[2] for c in cells))) * CELL
        hi = (Vector((max(c[0] for c in cells), max(c[1] for c in cells), max(c[2] for c in cells))) + Vector(
            (1, 1, 1))) * CELL
        lo -= Vector((0.6, 0.6, 0.6))
        hi += Vector((0.6, 0.6, 0.6))

        def near(a, b, c):
            return all(min(a[i], b[i], c[i]) <= hi[i] and max(a[i], b[i], c[i]) >= lo[i] for i in range(3))
        def box_near(verts):
            return all(min(v[i] for v in verts) <= hi[i] and max(v[i] for v in verts) >= lo[i] for i in range(3))
        nearby = [f for f in fixed if box_near(f[2])]
        found = {}
        for type_id, part, verts, faces, tris, tree in nearby:
            for q in surface_samples(verts, tris, near):
                depth, vid = depth_in(volumes, unplace_point(placement, q))
                if depth > 0:
                    item = found.setdefault((type_id, part), [0, 0.0, None, None])
                    item[0] += 1
                    if depth > item[1]:
                        item[1], item[2], item[3] = depth, vid, tuple(round(c, 3) for c in q)
        print("  2. fixed parts with surface points inside the keep-clear volumes (part: points, deepest):")
        for (type_id, part), (count, depth, vid, q) in sorted(found.items()):
            link = "linkage" if part in LINKAGE[type_id] else "NOT LINKAGE"
            print(f"     {type_id}.{part} [{link}]: {count} points, deepest {depth:.4f} m in {vid} at {q}")
        if not found:
            print("     none")
        ok = ok and all(part in LINKAGE[t] for t, part in found)

        # 3. and 4. Linkage end gaps and surface crossings, by pose.
        near_ends = [e for e in ends if (e[2].x < 0) == (centre.x < 0) and abs(e[2].z - centre.z) < 0.5]
        worst_gap, worst_gap_at, worst_rim, worst_rim_at = -1.0, None, -1.0, None
        crossings = {}
        for steer_deg in steer_list:
            for rise in rise_list:
                motion = pose_matrix(centre, steer_deg, rise)
                moving = []
                for name, verts, faces in base:
                    mv = [motion @ v for v in verts]
                    moving.append((name, mv, faces, BVHTree.FromPolygons(mv, faces)))

                def gap_of(point):
                    gap = 9.0
                    for name, mv, faces, tree in moving:
                        if inside(tree, point):
                            return 0.0
                        nearest = tree.find_nearest(point)
                        if nearest[0] is not None:
                            gap = min(gap, nearest[3])
                    return gap
                for type_id, part, point, rim in near_ends:
                    gap = gap_of(point)
                    if gap > worst_gap:
                        worst_gap, worst_gap_at = gap, (steer_deg, rise, part, tuple(round(c, 3) for c in point))
                    rim_gap = max(gap_of(q) for q in rim)
                    if rim_gap > worst_rim:
                        worst_rim, worst_rim_at = rim_gap, (steer_deg, rise, part)
                for type_id, part, verts, faces, tris, tree in nearby:
                    for name, mv, mfaces, mtree in moving:
                        if tree.overlap(mtree):
                            crossings.setdefault((part, name), []).append(f"{steer_deg:+.1f}/{rise:+.3f}")
        print(f"  3. linkage ends near the wheel: {len(near_ends)}; worst gap {worst_gap:.4f} m at {worst_gap_at} "
              f"(limit {GAP_LIMIT}); worst rim gap {worst_rim:.4f} m at {worst_rim_at}")
        ok = ok and worst_gap <= GAP_LIMIT
        print("  4. fixed parts crossing moving wheel parts (fixed part x wheel part: poses):")
        for (part, name), poses in sorted(crossings.items()):
            print(f"     {part} x {name}: {len(poses)} poses, e.g. {poses[:3]}")
        if not crossings:
            print("     none")

        # 5. The moving tyre against every fixed part.
        tyre_verts, tyre_faces = [], []
        for name, verts, faces in base:
            if name in TYRE_PARTS:
                offset = len(tyre_verts)
                tyre_verts += verts
                tyre_faces += [tuple(i + offset for i in f) for f in faces]
        least, entered = {}, set()
        for steer_deg in steer_list:
            for rise in rise_list:
                motion = pose_matrix(centre, steer_deg, rise)
                tv = [motion @ v for v in tyre_verts]
                ttree = BVHTree.FromPolygons(tv, tyre_faces)
                for type_id, part, verts, faces, tris, tree in nearby:
                    if tree.overlap(ttree):
                        entered.add((part, f"{steer_deg:+.1f}/{rise:+.3f}"))
                        d = 0.0
                    else:
                        d = min(tree.find_nearest(q)[3] for q in tv[::2])
                        close = [q for q in verts if (q - centre).length < 1.2]
                        if close:
                            d = min(d, min(ttree.find_nearest(q)[3] for q in close))
                    if d < least.get(part, (9.0,))[0]:
                        least[part] = (d, steer_deg, rise)
        close = sorted((d, p, s_, r_) for p, (d, s_, r_) in least.items() if d < 0.25)
        print("  5. least clearance from the moving tyre, parts within 0.25 m: "
              + ", ".join(f"{p} {d:.3f} ({s_:+.1f}/{r_:+.3f})" for d, p, s_, r_ in close))
        print(f"     fixed parts whose surface crosses the moving tyre: {sorted(entered) if entered else 'none'}")
        ok = ok and not entered

print("\nlinkage motion r03:", "PASS" if ok else "FAIL")
